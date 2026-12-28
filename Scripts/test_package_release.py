# Software: ouds-ios-devtools
# SPDX-License-Identifier: MIT
# SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
# ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

"""Unit tests for packaging metadata and release gates, independent of Xcode."""
import hashlib
from pathlib import Path
import plistlib
import tempfile
import unittest
from unittest.mock import patch

from package_release import (
    VERSION, artifact_name, lint_resources, notarize, signing_settings,
    verify_app, verify_architectures, verify_universal, write_checksum,
)


class PackagingTests(unittest.TestCase):
    def test_lipo_expects_binary_before_architecture_arguments(self):
        with tempfile.TemporaryDirectory() as temporary:
            binary = Path(temporary) / "ouds-lint"
            binary.touch()
            with patch("package_release.run") as run:
                verify_architectures(binary, "arm64")
                run.assert_called_once_with("lipo", binary, "-verify_arch", "arm64")
                run.reset_mock()
                verify_universal(binary)
                run.assert_called_once_with("lipo", binary, "-verify_arch", "arm64", "x86_64")

    def test_artifact_names_distinguish_release_from_validation(self):
        for tool, name, suffix in (("lint", "OUDSLint", "zip"),
                                   ("assist", "OUDSAssist", "dmg"),
                                   ("inspector", "OUDSInspector", "dmg")):
            self.assertEqual(artifact_name(tool, False), f"{name}-{VERSION}.{suffix}")
            self.assertEqual(artifact_name(tool, True), f"{name}-{VERSION}-unsigned.{suffix}")

    def test_release_requires_explicit_developer_id_and_notary_profile(self):
        self.assertIsNone(signing_settings("assist", True, {}))
        with self.assertRaisesRegex(ValueError, "OUDS_SIGNING_IDENTITY"):
            signing_settings("lint", False, {})
        settings = {"OUDS_SIGNING_IDENTITY": "Developer ID Application: Example",
                    "OUDS_NOTARY_PROFILE": "example"}
        self.assertEqual(signing_settings("lint", False, settings), settings)
        with self.assertRaisesRegex(ValueError, "OUDS_DEVELOPMENT_TEAM"):
            signing_settings("inspector", False, settings)
        with self.assertRaisesRegex(ValueError, "Developer ID Application"):
            signing_settings("lint", False, {**settings, "OUDS_SIGNING_IDENTITY": "-"})

    def test_notarization_must_be_accepted_before_stapling(self):
        settings = {"OUDS_NOTARY_PROFILE": "test"}
        with patch("package_release.run", return_value='{"status":"Invalid","id":"123"}') as run:
            with self.assertRaisesRegex(ValueError, "Notarization not accepted"):
                notarize(Path("test.dmg"), settings, staple=True)
            self.assertEqual(run.call_count, 1)
        with patch("package_release.run", side_effect=['{"status":"Accepted"}', None, None]) as run:
            notarize(Path("test.dmg"), settings, staple=True)
            self.assertEqual(run.call_args_list[1].args[:3], ("xcrun", "stapler", "staple"))
            self.assertEqual(run.call_args_list[2].args[:3], ("xcrun", "stapler", "validate"))

    def test_cli_must_ship_both_resource_bundles(self):
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)
            core = directory / "OUDSDevTools_OUDSDevToolsCore.bundle"
            cli = directory / "OUDSDevTools_OUDSLintCLI.bundle"
            core.mkdir()
            cli.mkdir()
            (core / "registry-4.0.0.json").write_text("{}", encoding="utf-8")
            (core / "Diagnostics.xcstrings").write_text("{}", encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "Localizable.xcstrings"):
                lint_resources(directory)
            (cli / "Localizable.xcstrings").write_text("{}", encoding="utf-8")
            self.assertEqual(lint_resources(directory), [core, cli])

    def test_assist_requires_embedded_extension_and_inspector_must_not_have_one(self):
        with tempfile.TemporaryDirectory() as temporary:
            app = Path(temporary) / "OUDSAssist.app"
            info = {"CFBundleShortVersionString": VERSION,
                    "CFBundleVersion": "1", "CFBundleExecutable": "OUDSAssist"}
            (app / "Contents").mkdir(parents=True)
            with (app / "Contents/Info.plist").open("wb") as stream:
                plistlib.dump(info, stream)
            with patch("package_release.verify_universal"), patch("package_release.verify_macho_tree"):
                with self.assertRaisesRegex(ValueError, "own editor extension"):
                    verify_app("assist", app)
                extension = app / "Contents/PlugIns/OUDSEditorExtension.appex"
                (extension / "Contents").mkdir(parents=True)
                with (extension / "Contents/Info.plist").open("wb") as stream:
                    plistlib.dump({**info, "CFBundleExecutable": "OUDSEditorExtension",
                                   "NSExtension": {"NSExtensionPointIdentifier":
                                                  "com.apple.dt.Xcode.extension.source-editor"}}, stream)
                verify_app("assist", app)
                with self.assertRaisesRegex(ValueError, "Inspector must not contain"):
                    verify_app("inspector", app)

    def test_checksum_matches_artifact_bytes(self):
        with tempfile.TemporaryDirectory() as temporary:
            artifact = Path(temporary) / "OUDSLint-4.0.0.zip"
            artifact.write_bytes(b"packaged data")
            checksum = write_checksum(artifact)
            self.assertEqual(checksum.read_text(encoding="utf-8"),
                             f"{hashlib.sha256(b'packaged data').hexdigest()}  {artifact.name}\n")


if __name__ == "__main__":
    unittest.main()

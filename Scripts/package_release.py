# Software: ouds-ios-devtools
# SPDX-License-Identifier: MIT
# SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
# ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

"""Build independent universal macOS distribution artifacts.

Release mode requires a Developer ID signing identity and an existing
notarytool keychain profile. Validation mode never publishes or notarizes.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import plistlib
import shlex
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
VERSION = "4.0.0"
ARCHITECTURES = ("arm64", "x86_64")
TOOLS = {
    "lint": ("OUDSLint", "zip"),
    "assist": ("OUDSAssist", "dmg"),
    "inspector": ("OUDSInspector", "dmg"),
}
APP_DIRECTORIES = {"assist": "Apps/EditorExtension", "inspector": "Apps/Inspector"}
# Mach-O and universal Mach-O magic numbers, including byte-swapped variants.
MACHO_MAGIC = {bytes.fromhex(value) for value in (
    "feedface", "cefaedfe", "feedfacf", "cffaedfe", "cafebabe", "bebafeca",
    "cafebabf", "bfbafeca"
)}


def run(*arguments, capture=False, cwd=ROOT, env=None):
    command = [str(argument) for argument in arguments]
    print("+ " + shlex.join(command), flush=True)
    result = subprocess.run(command, cwd=cwd, env=env, text=True,
                            capture_output=capture, check=True)
    return result.stdout.strip() if capture else None


def require(condition, message):
    if not condition:
        raise ValueError(message)


def artifact_name(tool, unsigned):
    name, suffix = TOOLS[tool]
    return f"{name}-{VERSION}{'-unsigned' if unsigned else ''}.{suffix}"


def signing_settings(tool, unsigned, environment):
    if unsigned:
        return None
    required = ["OUDS_SIGNING_IDENTITY", "OUDS_NOTARY_PROFILE"]
    if tool != "lint":
        required.append("OUDS_DEVELOPMENT_TEAM")
    missing = [key for key in required if not environment.get(key, "").strip()]
    require(not missing, "Missing distribution settings: " + ", ".join(missing))
    identity = environment["OUDS_SIGNING_IDENTITY"]
    require(identity.startswith("Developer ID Application:"),
            "OUDS_SIGNING_IDENTITY must be the full Developer ID Application certificate name.")
    return {key: environment[key].strip() for key in required}


def verify_architectures(binary, *architectures):
    require(binary.is_file(), f"Missing executable: {binary}")
    # -verify_arch consumes the remaining arguments as architecture names.
    run("lipo", binary, "-verify_arch", *architectures)


def verify_universal(binary):
    verify_architectures(binary, *ARCHITECTURES)


def verify_macho_tree(root):
    """Check all bundled Mach-O files, not only the main app executable."""
    for file in sorted(root.rglob("*")):
        if file.is_symlink() or not file.is_file():
            continue
        with file.open("rb") as stream:
            magic = stream.read(4)
        if magic in MACHO_MAGIC and "Mach-O" in run("file", "-b", file, capture=True):
            verify_universal(file)


def bundle_info(bundle):
    with (bundle / "Contents" / "Info.plist").open("rb") as stream:
        return plistlib.load(stream)


def verify_app(tool, app):
    require(app.is_dir(), f"Missing app: {app}")
    info = bundle_info(app)
    require(info.get("CFBundleShortVersionString") == VERSION, f"Unexpected app version: {app}")
    verify_universal(app / "Contents" / "MacOS" / info["CFBundleExecutable"])
    extensions = list(app.rglob("*.appex"))
    if tool == "assist":
        extension = app / "Contents/PlugIns/OUDSEditorExtension.appex"
        require(extensions == [extension], "Assist must contain its own editor extension.")
        child = bundle_info(extension)
        for key in ("CFBundleShortVersionString", "CFBundleVersion"):
            require(child.get(key) == info.get(key), f"Assist host and extension disagree on {key}.")
        require(child["NSExtension"]["NSExtensionPointIdentifier"] == "com.apple.dt.Xcode.extension.source-editor",
                "Incorrect Assist extension point.")
        verify_universal(extension / "Contents/MacOS" / child["CFBundleExecutable"])
    else:
        require(not extensions, "Inspector must not contain an editor extension.")
    verify_macho_tree(app)


def licenses(destination):
    shutil.copy2(ROOT / "LICENSE", destination / "LICENSE")
    shutil.copytree(ROOT / "Licenses", destination / "Licenses")


def lint_resources(binary_directory):
    bundles = []
    for target, expected in (
        ("OUDSDevToolsCore", ("registry-4.0.0.json", "Diagnostics.xcstrings")),
        ("OUDSLintCLI", ("Localizable.xcstrings",)),
    ):
        matches = list(binary_directory.glob(f"*_{target}.bundle"))
        require(len(matches) == 1, f"Expected exactly one resource bundle for {target}.")
        for filename in expected:
            require(any(path.is_file() for path in matches[0].rglob(filename)),
                    f"Missing {filename} from {matches[0]}")
        bundles.append(matches[0])
    return bundles


def sign_binary(binary, settings):
    run("codesign", "--force", "--options", "runtime", "--timestamp",
        "--sign", settings["OUDS_SIGNING_IDENTITY"], binary)
    run("codesign", "--verify", "--strict", binary)


def notarize(artifact, settings, staple):
    output = run("xcrun", "notarytool", "submit", artifact, "--wait",
                 "--keychain-profile", settings["OUDS_NOTARY_PROFILE"],
                 "--output-format", "json", capture=True)
    result = json.loads(output)
    print(json.dumps(result, indent=2))
    require(result.get("status") == "Accepted",
            f"Notarization not accepted: {result.get('id', 'unknown submission')}")
    if staple:
        run("xcrun", "stapler", "staple", artifact)
        run("xcrun", "stapler", "validate", artifact)


def package_lint(work, artifact, settings, jobs):
    # Build both slices independently and merge the executable. SwiftPM owns
    # the architecture-specific output paths; don't assume a directory layout.
    slices = []
    resources = None
    for architecture in ARCHITECTURES:
        build = ["swift", "build", "--configuration", "release", "--arch", architecture,
                 "--scratch-path", str(work / f"swift-build-{architecture}"), "--jobs", str(jobs)]
        run(*build, "--product", "ouds-lint")
        binary_directory = Path(run(*build, "--show-bin-path", capture=True))
        binary = binary_directory / "ouds-lint"
        verify_architectures(binary, architecture)
        slices.append(binary)
        current_resources = lint_resources(binary_directory)
        if resources is None:
            resources = current_resources
        else:
            require([item.name for item in resources] == [item.name for item in current_resources],
                    "SwiftPM resource bundles differ between architectures.")

    stage = work / f"OUDSLint-{VERSION}"
    stage.mkdir()
    executable = stage / "ouds-lint"
    run("lipo", "-create", *slices, "-output", executable)
    executable.chmod(0o755)
    verify_universal(executable)
    for bundle in resources:
        run("ditto", bundle, stage / bundle.name)
    licenses(stage)
    verify_macho_tree(stage)
    if settings:
        sign_binary(executable, settings)
    else:
        # Ad-hoc signing only enables local execution of the merged Mach-O.
        # This archive is not a Developer ID-signed distribution.
        run("codesign", "--force", "--sign", "-", executable)

    run("ditto", "-c", "-k", "--sequesterRsrc", "--keepParent", stage, artifact)
    extracted = work / "zip-smoke"
    run("ditto", "-x", "-k", artifact, extracted)
    packaged = extracted / stage.name
    lint_resources(packaged)
    executable = packaged / "ouds-lint"
    verify_universal(executable)
    run("codesign", "--verify", "--strict", executable)
    help_text = run(executable, "--help", cwd=packaged,
                    env={**os.environ, "LC_ALL": "fr_FR.UTF-8"}, capture=True)
    require("Utilisation :" in help_text, "The packaged CLI cannot read its French strings.")
    report = json.loads(run(executable, "scan", ROOT / "Tests/Fixtures/AppleProject",
                            "--format", "json", cwd=packaged, capture=True))
    rules = {finding["rule"] for finding in report["findings"]}
    require(report["versionStatus"] == "compatible" and
            {"native_button", "hardcoded_spacing", "hardcoded_color", "hardcoded_opacity"} <= rules and
            all(finding["severity"] == "warning" for finding in report["findings"]),
            "The packaged CLI did not produce the expected advisory report.")
    if settings:
        # ZIP containers and standalone executables cannot be stapled directly.
        # The accepted notarization ticket is available online to Gatekeeper.
        notarize(artifact, settings, staple=False)


def build_app(tool, work, settings, jobs):
    name, _ = TOOLS[tool]
    directory = ROOT / APP_DIRECTORIES[tool]
    derived = work / "DerivedData"
    run("xcodegen", "generate", "--spec", directory / "project.yml")
    command = ["xcodebuild", "-project", directory / f"{name}.xcodeproj",
               "-scheme", name, "-configuration", "Release", "-destination", "generic/platform=macOS",
               "-derivedDataPath", derived, "-jobs", jobs, "ARCHS=arm64 x86_64",
               "ONLY_ACTIVE_ARCH=NO", f"MARKETING_VERSION={VERSION}", "ENABLE_HARDENED_RUNTIME=YES"]
    if settings is None:
        run(*command, "CODE_SIGNING_ALLOWED=NO", "build")
        return derived / "Build/Products/Release" / f"{name}.app"

    archive = work / f"{name}.xcarchive"
    run(*command, "-archivePath", archive,
        f"DEVELOPMENT_TEAM={settings['OUDS_DEVELOPMENT_TEAM']}",
        "CODE_SIGN_STYLE=Manual", f"CODE_SIGN_IDENTITY={settings['OUDS_SIGNING_IDENTITY']}", "archive")
    export_options = work / "ExportOptions.plist"
    with export_options.open("wb") as stream:
        plistlib.dump({"method": "developer-id", "destination": "export", "signingStyle": "manual",
                       "signingCertificate": settings["OUDS_SIGNING_IDENTITY"],
                       "teamID": settings["OUDS_DEVELOPMENT_TEAM"]}, stream)
    exported = work / "Export"
    run("xcodebuild", "-exportArchive", "-archivePath", archive,
        "-exportPath", exported, "-exportOptionsPlist", export_options)
    app = exported / f"{name}.app"
    run("codesign", "--verify", "--deep", "--strict", app)
    return app


def package_app(tool, work, artifact, settings, jobs):
    name, _ = TOOLS[tool]
    app = build_app(tool, work, settings, jobs)
    verify_app(tool, app)
    stage = work / "dmg-staging"
    stage.mkdir()
    run("ditto", app, stage / app.name)
    (stage / "Applications").symlink_to("/Applications", target_is_directory=True)
    licenses(stage)
    run("hdiutil", "create", "-volname", name.replace("OUDS", "OUDS "),
        "-srcfolder", stage, "-format", "UDZO", artifact)
    run("hdiutil", "verify", artifact)
    if settings:
        run("codesign", "--timestamp", "--sign", settings["OUDS_SIGNING_IDENTITY"], artifact)
        notarize(artifact, settings, staple=True)
        run("codesign", "--verify", "--strict", artifact)
    # Verify the actual packaged app on a read-only mount, not the build tree.
    mount = work / "dmg-mount"
    mount.mkdir()
    run("hdiutil", "attach", artifact, "-readonly", "-nobrowse", "-mountpoint", mount)
    try:
        verify_app(tool, mount / app.name)
        require((mount / "Applications").is_symlink(), "Missing Applications shortcut.")
        if settings:
            run("codesign", "--verify", "--deep", "--strict", mount / app.name)
    finally:
        run("hdiutil", "detach", mount)


def write_checksum(artifact):
    digest = hashlib.sha256()
    with artifact.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    checksum = artifact.with_name(artifact.name + ".sha256")
    checksum.write_text(f"{digest.hexdigest()}  {artifact.name}\n", encoding="utf-8")
    return checksum


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tool", choices=TOOLS)
    parser.add_argument("--unsigned", action="store_true", help="Build a validation-only artifact, never a release.")
    parser.add_argument("--jobs", type=int, default=2)
    args = parser.parse_args()
    require(args.jobs > 0, "jobs must be positive")
    require(sys.platform == "darwin", "Packaging requires macOS and Xcode.")
    settings = signing_settings(args.tool, args.unsigned, os.environ)
    work_root = ROOT / ".build" / "packaging"
    work_root.mkdir(parents=True, exist_ok=True)
    output = ROOT / "dist" / ("unsigned" if args.unsigned else "")
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=f"{args.tool}-", dir=work_root) as directory:
        work = Path(directory)
        artifact = work / artifact_name(args.tool, args.unsigned)
        if args.tool == "lint":
            package_lint(work, artifact, settings, args.jobs)
        else:
            package_app(args.tool, work, artifact, settings, args.jobs)
        checksum = write_checksum(artifact)
        for file in (artifact, checksum):
            os.replace(file, output / file.name)
        print(f"Created {output / artifact.name}")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        if isinstance(error, subprocess.CalledProcessError):
            if error.stdout:
                print(error.stdout, file=sys.stderr)
            if error.stderr:
                print(error.stderr, file=sys.stderr)
        print(f"Packaging failed: {error}", file=sys.stderr)
        sys.exit(1)

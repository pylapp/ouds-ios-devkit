# Software: ouds-ios-devtools
# SPDX-License-Identifier: MIT
# SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
# ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

"""Small generator checks, independent of the Swift toolchain."""
import json
from pathlib import Path
import tempfile
import unittest

from generate_registry import inventory


class RegistryTests(unittest.TestCase):
    def test_inventory(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            def write(path, text):
                target = root / "OUDS/Core" / path
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_text(text, encoding="utf-8")
            write("ThemesContract/Sources/OUDSTheme/OUDSTheme.swift",
                  "    public let spaces: AllSpaceSemanticTokensProvider")
            write("Components/Sources/Actions/Button/OUDSButton.swift",
                  "public struct OUDSButton: View { }\n")
            write("Components/Sources/Actions/Button/Internal/OUDSInternal.swift",
                  "public struct OUDSInternal: View { }\n")
            write("Themes/Orange/Sources/OrangeTheme.swift", "open class OrangeTheme: OUDSTheme { }")
            write("Tokens/RawTokens/Sources/Declarations/ColorRawTokens.swift",
                  "@frozen public enum ColorRawTokens { }")
            write("Tokens/SemanticTokens/Sources/Values/SpaceSemanticTokens.swift",
                  "public protocol SpaceSemanticTokens {\n    var fixedMedium: SpaceSemanticToken { get }\n}")
            catalog = inventory(root, "1.2.3", "a" * 40)
            self.assertEqual([x["name"] for x in catalog["components"]], ["OUDSButton"])
            self.assertEqual(catalog["themes"][0]["name"], "OrangeTheme")
            self.assertEqual(catalog["rawTokenTypes"], ["ColorRawTokens"])
            self.assertEqual(catalog["tokens"][0]["name"], "fixedMedium")
            self.assertEqual(catalog["tokens"][0]["category"], "spaces")
            self.assertEqual(json.loads(json.dumps(catalog)), catalog)

    def test_rejects_missing_contract(self):
        with tempfile.TemporaryDirectory() as directory:
            with self.assertRaises(ValueError):
                inventory(Path(directory), "1.0.0", "b" * 40)


if __name__ == "__main__":
    unittest.main()

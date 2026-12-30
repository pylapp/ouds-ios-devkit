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
from swiftui_extensions import extension_members
from resolve_token_values import raw_constants, raw_inventory, resolve_theme, theme_getters, token_values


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
            self.assertEqual(catalog["schemaVersion"], 4)
            self.assertEqual(catalog["extensionMembers"], [])
            self.assertEqual([x["name"] for x in catalog["components"]], ["OUDSButton"])
            self.assertEqual(catalog["themes"][0]["name"], "OrangeTheme")
            self.assertEqual(catalog["rawTokenTypes"], ["ColorRawTokens"])
            self.assertEqual(catalog["tokens"][0]["name"], "fixedMedium")
            self.assertEqual(catalog["tokens"][0]["category"], "spaces")
            self.assertEqual(json.loads(json.dumps(catalog)), catalog)

    def test_extension_inventory_keeps_public_overloads_and_types(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            path = root / "OUDS/Core/Components/Sources/Extensions.swift"
            path.parent.mkdir(parents=True)
            path.write_text("""
extension View {
    // public func fake() -> some View { self }
    /* nested /* comment */
    public func alsoFake() -> some View { self }
    */
    func internalOnly() -> some View { self }
    private func hidden() -> some View { self }
    public func background(_ color: MultipleColorSemanticToken) -> some View { self }
    @available(iOS 15, *)
    public func background(
        _ color: MultipleColorSemanticToken, in shape: some Shape,
        fillStyle: FillStyle = FillStyle()) -> some View
    {
        let example = "public func falsePositive() {"
        return self
    }
    public static func helper() -> Bool { true }
}
public extension SwiftUI.Shape {
    func fill(_ color: MultipleColorSemanticToken, style: FillStyle = FillStyle()) -> some View { self }
    private func hidden() -> some View { self }
    func withClosure(@Builder content: () -> [Item] = { [] }) -> some View { self }
}
private extension View {
    func privateExtension() -> some View { self }
}
extension Unrelated {
    public func notSwiftUI() {}
}
extension Color {
    public init?(hexadecimalCode: String) { return nil }
    public var rgba: RGBA? { nil }
}
""", encoding="utf-8")
            private = path.parent / "Internal" / "Hidden.swift"
            private.parent.mkdir()
            private.write_text("extension View {\n public func misleading() {}\n}", encoding="utf-8")
            catalog = extension_members(root)
            self.assertEqual(len(catalog), 7)
            self.assertEqual(catalog, extension_members(root))
            names = [entry["name"] for entry in catalog]
            self.assertEqual(names.count("background"), 2)
            background = next(x for x in catalog if x["name"] == "background" and len(x["parameters"]) == 3)
            self.assertEqual(background["extendedType"], "View")
            self.assertEqual(background["tokenTypes"], ["MultipleColorSemanticToken"])
            self.assertEqual(background["parameters"], [
                {"label": "_", "type": "MultipleColorSemanticToken", "hasDefault": False},
                {"label": "in", "type": "some Shape", "hasDefault": False},
                {"label": "fillStyle", "type": "FillStyle", "hasDefault": True}])
            self.assertEqual(background["sourcePath"], path.relative_to(root).as_posix())
            self.assertTrue(next(x for x in catalog if x["name"] == "helper")["isStatic"])
            self.assertEqual(next(x for x in catalog if x["name"] == "init")["kind"], "initializer")
            self.assertEqual(next(x for x in catalog if x["name"] == "rgba")["kind"], "property")
            closure = next(x for x in catalog if x["name"] == "withClosure")
            self.assertEqual(closure["parameters"], [{"label": "content", "type": "() -> [Item]", "hasDefault": True}])
            self.assertIn("= { [] }", closure["signature"])

    def test_resolves_actual_getters_and_variants_not_comments(self):
        with tempfile.TemporaryDirectory() as directory:
            core = Path(directory)
            def write(path, text):
                target = core / path
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_text(text, encoding="utf-8")
                return target
            raw_path = write("Tokens/RawTokens/Sources/Values/DimensionRawTokens+Values.swift",
                             "extension DimensionRawTokens {\n"
                             "    public static let base: Double = 4\n"
                             "    public static let _100: DimensionRawToken = base * 2 // wrong: 99\n"
                             "    public static let _200: DimensionRawToken = 16\n"
                             "    public static let unsupported: DimensionRawToken = 4 / 2\n"
                             "}\n")
            prefix = "Themes/Orange/Sources/Values/SemanticTokens"
            write(f"{prefix}/OrangeTheme+DimensionSemanticTokens.swift",
                  "@objc public final var _small: DimensionSemanticToken { DimensionRawTokens._100 }\n")
            write(f"{prefix}/OrangeTheme+SpaceSemanticTokens.swift",
                  "@objc open var fixedSmall: SpaceSemanticToken { dimensions._small }\n"
                  "@objc open var scaledSmallMobile: SpaceSemanticToken { fixedSmall }\n"
                  "@objc open var scaledSmallTablet: SpaceSemanticToken { DimensionRawTokens._200 }\n"
                  "@objc open var incorrect: SpaceSemanticToken { DimensionRawTokens.unsupported }\n")
            write(f"{prefix}/OrangeTheme+SpaceMultipleSemanticTokens.swift",
                  "@objc open var scaledSmall: MultipleSpaceSemanticToken { "
                  "MultipleSpaceSemanticToken(compact: scaledSmallMobile, regular: scaledSmallTablet) }\n")
            raw = raw_constants([raw_path])
            getters = theme_getters(core / prefix, "Orange")
            resolved = resolve_theme(getters, raw)
            self.assertEqual(resolved["spaces.fixedSmall"], {"default": 8})
            self.assertEqual(resolved["spaces.scaledSmall"], {"compact": 8, "regular": 16})
            self.assertNotIn("spaces.incorrect", resolved)
            catalog = token_values(core, [{"category": "spaces", "name": "scaledSmall",
                                           "type": "MultipleSpaceSemanticToken"}],
                                   ["OrangeTheme", "WhiteLabelTheme"])
            self.assertEqual(catalog["referenceThemes"], ["OrangeTheme"])
            self.assertEqual(catalog["numeric"]["spaces.scaledSmall"]["OrangeTheme"],
                             {"compact": 8, "regular": 16})

    def test_color_pairs_and_unresolved_references(self):
        getters = {
            "colors.brandLight": "BrandColorRawTokens.light",
            "colors.brandDark": "BrandColorRawTokens.dark",
            "colors.brand": "MultipleColorSemanticToken(light: brandLight, dark: brandDark)",
            "colors.bad": "MultipleColorSemanticToken(light: brandLight, dark: missing)",
            "colors.cycle": "cycle",
        }
        raw = {"BrandColorRawTokens.light": "#FF7900FF", "BrandColorRawTokens.dark": "#FF7900FF"}
        resolved = resolve_theme(getters, raw)
        self.assertEqual(resolved["colors.brand"], {"light": "#FF7900FF", "dark": "#FF7900FF"})
        self.assertNotIn("colors.bad", resolved)
        self.assertNotIn("colors.cycle", resolved)

    def test_raw_inventory_and_composite_values(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            base = root / "DimensionRawTokens+Values.swift"
            base.write_text("extension DimensionRawTokens {\n"
                            "    public static let base: Double = 4\n"
                            "    public static let _100: DimensionRawToken = base * 2\n"
                            "}\n", encoding="utf-8")
            grid = root / "GridRawTokens+Values.swift"
            grid.write_text("extension GridRawTokens {\n"
                            "    public static let gap: GridRawToken = DimensionRawTokens.base * 3\n"
                            "}\n", encoding="utf-8")
            inventory = raw_inventory(root, [base, grid])
            self.assertEqual(len(inventory), 3)
            self.assertEqual(inventory[-1]["value"], "12.0")
        getters = {
            "elevations.xRaised": "0",
            "elevations.yRaised": "1",
            "elevations.blurRaised": "2",
            "elevations.colorRaisedLight": '"#0000003D"',
            "elevations.colorRaisedDark": '"#00000052"',
            "elevations.raised": "MultipleElevationCompositeRawToken(light: "
            "ElevationCompositeRawToken(x: xRaised, y: yRaised, blur: blurRaised, color: colorRaisedLight), "
            "dark: ElevationCompositeRawToken(x: xRaised, y: yRaised, blur: blurRaised, color: colorRaisedDark))",
            "fonts.size": "14",
            "fonts.lineHeight": "20",
            "fonts.weight": "400",
            "fonts.letterSpacing": "-0.2",
            "fonts.body": "MCT(CT(size: size, lineHeight: lineHeight, weight: weight, letterSpacing: letterSpacing))",
        }
        result = resolve_theme(getters, {})
        self.assertEqual(result["elevations.raised"]["light"], {
            "x": "0.0", "y": "1.0", "blur": "2.0", "color": "#0000003D"})
        self.assertEqual(result["fonts.body"]["default"]["letterSpacing"], "-0.2")

    def test_rejects_missing_contract(self):
        with tempfile.TemporaryDirectory() as directory:
            with self.assertRaises(ValueError):
                inventory(Path(directory), "1.0.0", "b" * 40)


if __name__ == "__main__":
    unittest.main()

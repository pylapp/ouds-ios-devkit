// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation
import XCTest
@testable import OUDSDevToolsCore

final class AnalyzerTests: XCTestCase {
    func testBundledRegistryContainsVerifiedReleaseSymbols() throws {
        let registry = try Registry.bundled()
        XCTAssertEqual(registry.oudsVersion, "4.0.0")
        XCTAssertTrue(registry.hasComponent("OUDSButton"))
        XCTAssertTrue(registry.hasComponent("OUDSTextInput"))
        XCTAssertTrue(registry.hasComponent("OUDSSwitch"))
        XCTAssertTrue(registry.tokenNames(in: "spaces").contains("spaces.fixedMedium"))
        XCTAssertTrue(registry.themes.map(\.name).contains("OrangeTheme"))
        XCTAssertTrue(registry.rawTokenTypes.contains("ColorRawTokens"))
        XCTAssertEqual(registry.rawTokens.count, 726)
        XCTAssertEqual(Set(registry.rawTokens.map(\.namespace)), Set(registry.rawTokenTypes))
        XCTAssertTrue(registry.rawTokens.allSatisfy { $0.value != nil })
        XCTAssertEqual(registry.tokens.count, 1239)
        XCTAssertEqual(Set(registry.tokens.map(\.category)).count, 13)
        XCTAssertNotNil(registry.tokenValues.composites["elevations.default"])
        XCTAssertNotNil(registry.tokenValues.composites["fonts.bodyDefaultMedium"])
        XCTAssertNotNil(registry.tokenValues.text["fonts.familySystem"])
        XCTAssertNotNil(registry.tokenValues.numeric["effects.blurBackdrop"])
        XCTAssertNotNil(registry.tokenValues.numeric["grids.compactColumnGap"])
    }

    func testRegistryContainsVerifiedSwiftUIExtensionOverloads() throws {
        let registry = try Registry.bundled()
        XCTAssertEqual(registry.schemaVersion, 4)
        XCTAssertEqual(registry.extensionMembers.count, 89)
        XCTAssertEqual(registry.extensionMembers.filter { $0.extendedType == "View" }.count, 67)
        let simple = registry.extensionMethods(on: "View", named: "background", labels: ["_"], accepting: "MultipleColorSemanticToken")
        let shaped = registry.extensionMethods(on: "View", named: "background", labels: ["_", "in"], accepting: "MultipleColorSemanticToken")
        XCTAssertEqual(simple.map(\.signature), ["background(_ color: MultipleColorSemanticToken) -> some View"])
        XCTAssertEqual(shaped.count, 1)
        XCTAssertEqual(shaped.first?.parameters.last?.hasDefault, true)
        XCTAssertEqual(shaped.first?.sourcePath, "OUDS/Core/Components/Sources/_/Public/Extensions/View+Color.swift")
        XCTAssertTrue(registry.extensionMethods(on: "View", named: "background", labels: ["_", "alignment"]).isEmpty)
        XCTAssertTrue(registry.extensionMethods(on: "View", named: "background", labels: ["_"], accepting: "SpaceSemanticToken").isEmpty)
        XCTAssertTrue(registry.extensionMethods(on: "View", named: "isInLandscapeViewport", labels: []).isEmpty)
        XCTAssertTrue(registry.extensionMembers.contains { $0.extendedType == "EnvironmentValues" && $0.name == "theme" })
        XCTAssertTrue(registry.extensionMembers.contains { $0.extendedType == "Color" && $0.kind == .initializer })
        XCTAssertTrue(registry.extensionMembers.contains { $0.name == "padding" && $0.tokenTypes == ["MultipleSpaceSemanticToken"] })
    }

    func testModifierRecommendationsKeepTokenEvidenceAndSelectCorrectOverload() throws {
        let analyzer = try Analyzer(registry: Registry.bundled(), referenceTheme: "OrangeTheme")
        let source = """
        import SwiftUI
        Text("A").foregroundColor(.black)
        Text("B").foregroundStyle(.red)
        Text("C").background(Color(red: 1, green: 0.4745098039, blue: 0))
        Text("D").background(.red, in: RoundedRectangle(cornerRadius: 8))
        Text("E").background(Color(hexadecimalCode: "#FF7900")!)
        Text("F").shadow(color: .black, radius: 2, x: 0, y: 1)
        Circle().fill(.red)
        Text("G").font(.title)
        Text("H").font(.system(size: 14, weight: .regular))
        Text("I").border(.red, width: 2)
        Text("J").tint(.orange)
        Text("K").accentColor(.orange)
        """
        let findings = analyzer.analyze(source: source, path: "View.swift", includeCandidates: true)
        func modifiers(on line: Int) -> [String] {
            findings.filter { $0.line == line }.flatMap(\.modifierCandidates)
        }
        XCTAssertEqual(modifiers(on: 2), ["View.foregroundColor(_ color: MultipleColorSemanticToken) -> some View"])
        XCTAssertEqual(modifiers(on: 3), ["View.foregroundStyle(_ color: MultipleColorSemanticToken) -> some View"])
        XCTAssertEqual(modifiers(on: 4), ["View.background(_ color: MultipleColorSemanticToken) -> some View"])
        XCTAssertEqual(modifiers(on: 5).count, 1)
        XCTAssertTrue(modifiers(on: 5).contains { $0.contains("in shape: some Shape") })
        XCTAssertEqual(modifiers(on: 6), modifiers(on: 4))
        XCTAssertEqual(modifiers(on: 7), ["View.shadow(_ elevation: MultipleElevationCompositeRawToken) -> some View"])
        XCTAssertTrue(modifiers(on: 8).contains { $0.hasPrefix("Shape.fill(") })
        XCTAssertTrue(modifiers(on: 9).contains { $0.hasPrefix("View.font(") })
        XCTAssertTrue(modifiers(on: 10).contains { $0.hasPrefix("View.font(") })
        XCTAssertTrue(modifiers(on: 10).contains { $0.hasPrefix("View.bodyDefaultMedium(") })
        XCTAssertTrue(modifiers(on: 11).contains { $0.hasPrefix("View.border(style:") })
        XCTAssertTrue(modifiers(on: 12).contains { $0.hasPrefix("View.tint(") })
        XCTAssertTrue(modifiers(on: 13).contains { $0.hasPrefix("View.accentColor(") })
        let color = try XCTUnwrap(findings.first { $0.line == 4 && $0.rule == .color })
        XCTAssertTrue(color.candidates.contains("colors.surfaceBrandPrimary"))
        XCTAssertTrue(color.tokenMatches.allSatisfy(\.exact))
        XCTAssertTrue(color.displayCandidates.contains { $0.hasPrefix("View.background(") })
        XCTAssertTrue(color.displayCandidates.contains { $0.contains("OrangeTheme.") })
        XCTAssertTrue(analyzer.analyze(source: source, path: "View.swift").allSatisfy { $0.modifierCandidates.isEmpty })
    }

    func testModifierRecommendationsAreConservativeAndVersionGated() throws {
        let registry = try Registry.bundled()
        let analyzer = Analyzer(registry: registry)
        let source = """
        import SwiftUI
        Text("A").foregroundStyle(.red, .blue)
        Text("B").background(.red, alignment: .leading)
        Text("C").foregroundStyle(theme.colors.contentDefault)
        Text("D").shadow(theme.elevations.raised)
        Text("E").padding(.horizontal, 16)
        Text("F").opacity(0.5)
        Text("G").foregroundStyle(.red)
        """
        let findings = analyzer.analyze(source: source, path: "View.swift", includeCandidates: true)
        XCTAssertTrue(findings.filter { $0.line < 8 }.allSatisfy { $0.modifierCandidates.isEmpty })
        let foreground = try XCTUnwrap(findings.first { $0.line == 8 })
        XCTAssertTrue(foreground.tokenMatches.isEmpty)
        XCTAssertFalse(foreground.modifierCandidates.isEmpty)
        let uiKit = analyzer.analyze(source: "import UIKit\ncustom.background(.red)", path: "UIKit.swift", includeCandidates: true)
        XCTAssertTrue(uiKit.allSatisfy { $0.modifierCandidates.isEmpty })

        // A mapping must not fabricate a signature missing from the selected registry.
        let encoded = try JSONEncoder().encode(registry)
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        object["extensionMembers"] = []
        let stripped = try JSONDecoder().decode(Registry.self, from: JSONSerialization.data(withJSONObject: object))
        let missing = Analyzer(registry: stripped).analyze(source: source, path: "View.swift", includeCandidates: true)
        XCTAssertTrue(missing.allSatisfy { $0.modifierCandidates.isEmpty })
    }

    func testRulesAndCandidateGating() throws {
        let registry = try Registry.bundled()
        let analyzer = Analyzer(registry: registry)
        let source = """
        import SwiftUI
        let view = Text("Hello")
            .padding(16)
            .foregroundStyle(.red)
            .font(.system(size: 24))
            .cornerRadius(8)
            .opacity(0.5)
            .shadow(radius: 4)
            .frame(width: 64)
            .blur(radius: 8)
            .preferredColorScheme(.dark)
        let grid = Grid(horizontalSpacing: 12) {}
        let a = Button("Continue") {}
        let b = Toggle("On", isOn: $on)
        let c = TextField("Name", text: $name)
        let d = ColorRawTokens.someColor
        let e = Link("Link", destination: url)
        let f = ProgressView()
        """
        let findings = analyzer.analyze(source: source, path: "View.swift", includeCandidates: true)
        XCTAssertEqual(Set(findings.map(\.rule)), Set(Rule.allCases))
        XCTAssertTrue(findings.allSatisfy { $0.severity == .warning })
        XCTAssertEqual(findings.first { $0.rule == .spacing }?.line, 3)
        XCTAssertEqual(findings.first { $0.rule == .nativeButton }?.candidates, ["OUDSButton"])
        XCTAssertTrue(analyzer.analyze(source: source, path: "View.swift").allSatisfy { $0.candidates.isEmpty })
    }

    func testNoFindingsForNonUIOrTokenBasedCode() throws {
        let analyzer = try Analyzer(registry: Registry.bundled())
        XCTAssertTrue(analyzer.analyze(source: "let x = Button()", path: "Domain.swift").isEmpty)
        let source = """
        import SwiftUI
        // Text("This is not code").padding(99)
        let message = "Button() and .padding(16)"
        let view = OUDSButton(text: "Go") {}
        let otherView = Text("Hello").padding(theme.spaces.fixedMedium)
        let color = theme.colors.contentDefault
        """
        XCTAssertTrue(analyzer.analyze(source: source, path: "View.swift").isEmpty)
    }

    func testQualifiedNativeCallsAndNegativeSpacing() throws {
        let analyzer = try Analyzer(registry: Registry.bundled())
        let source = "import SwiftUI\nSwiftUI.Button(\"OK\") {}.padding(-2)\ncustom.Button()"
        let findings = analyzer.analyze(source: source, path: "View.swift")
        XCTAssertEqual(findings.count, 2)
        XCTAssertEqual(Set(findings.map(\.rule)), [.nativeButton, .spacing])
        XCTAssertTrue(findings.allSatisfy { $0.severity == .warning })
    }

    func testRankedSpacingUsesSemanticAxisAndThemeValues() throws {
        let registry = try Registry.bundled()
        let source = "import SwiftUI\nText(\"Hello\").padding(.horizontal, 16)"
        let orange = Analyzer(registry: registry, referenceTheme: "OrangeTheme")
        let compact = Analyzer(registry: registry, referenceTheme: "OrangeCompactTheme")
        let a = try XCTUnwrap(orange.analyze(source: source, path: "View.swift", includeCandidates: true).first)
        let b = try XCTUnwrap(compact.analyze(source: source, path: "View.swift", includeCandidates: true).first)
        XCTAssertEqual(a.candidates, ["spaces.paddingInlineLarge"])
        XCTAssertEqual(b.candidates, ["spaces.paddingInlineXlarge"])
        XCTAssertTrue(a.tokenMatches.first?.exact == true)
        XCTAssertTrue(b.tokenMatches.first?.exact == true)
        XCTAssertEqual(a.tokenMatches.first?.referenceValues["OrangeTheme"]?["default"], "16.0")
        XCTAssertTrue(a.displayCandidates[0].contains("OrangeTheme.default=16.0"))
    }

    func testUnknownAndUnsupportedThemesNeverUseAnotherThemesValues() throws {
        let registry = try Registry.bundled()
        XCTAssertEqual(Set(registry.tokenValues.referenceThemes), ["OrangeTheme", "OrangeCompactTheme", "SoshTheme", "WireframeTheme"])
        XCTAssertTrue(TokenRanker(registry: registry, referenceTheme: nil)
            .numeric(16, category: "spaces", prefixes: ["paddingInline"]).isEmpty)
        XCTAssertTrue(TokenRanker(registry: registry, referenceTheme: "WhiteLabelTheme")
            .numeric(16, category: "spaces", prefixes: ["paddingInline"]).isEmpty)
        XCTAssertTrue(TokenRanker(registry: registry, referenceTheme: "CustomTheme")
            .numeric(16, category: "spaces", prefixes: ["paddingInline"]).isEmpty)
        XCTAssertTrue(TokenRanker(registry: registry, referenceTheme: "SoshTheme")
            .numeric(-1, category: "spaces", prefixes: ["paddingInline"]).isEmpty)
    }

    func testLiteralColorsRankByUseAndDoNotInventSystemColorValues() throws {
        let analyzer = try Analyzer(registry: Registry.bundled(), referenceTheme: "OrangeTheme")
        let source = """
        import SwiftUI
        Text("Test").background(Color(red: 1, green: 0.4745098039, blue: 0))
        Text("Test").foregroundStyle(.red)
        """
        let findings = analyzer.analyze(source: source, path: "View.swift", includeCandidates: true)
        let first = try XCTUnwrap(findings.first)
        XCTAssertTrue(first.candidates.contains("colors.surfaceBrandPrimary"))
        XCTAssertTrue(first.candidates.allSatisfy { $0.hasPrefix("colors.surface") || $0.hasPrefix("colors.bg") })
        XCTAssertTrue(first.tokenMatches.allSatisfy(\.exact))
        XCTAssertTrue(try XCTUnwrap(findings.last).tokenMatches.isEmpty)
    }

    func testTypographyAndBorderRankingOnlyCompareMatchingTypes() throws {
        let ranker = try TokenRanker(registry: Registry.bundled(), referenceTheme: "OrangeTheme")
        let border = ranker.numeric(8, category: "borders", prefixes: ["radius"])
        XCTAssertEqual(border.map(\.name), ["borders.radiusMedium"])
        XCTAssertTrue(border.allSatisfy(\.exact))
        let fonts = ranker.numeric(24, category: "fonts", prefixes: ["size"])
        XCTAssertFalse(fonts.isEmpty)
        XCTAssertTrue(fonts.allSatisfy { $0.name.hasPrefix("fonts.size") })
        XCTAssertFalse(fonts.contains { $0.name.hasSuffix("Mobile") || $0.name.hasSuffix("Tablet") })
    }

    func testHexadecimalColorsAndAssetNames() throws {
        let analyzer = try Analyzer(registry: Registry.bundled(), referenceTheme: "OrangeTheme")
        let source = """
        import SwiftUI
        Text("Test").background(Color(hexadecimalCode: "#FF7900")!)
        Text("Test").background(Color(hex: 0xFF7900))
        Text("Test").background(Color(hex: "#FF7900FF"))
        Text("Test").background(Color("FF7900"))
        Text("#FF7900")
        let brandColorHex = "#FF7900"
        let accent = Color.red
        """
        let findings = analyzer.analyze(source: source, path: "View.swift", includeCandidates: true)
        XCTAssertEqual(findings.map(\.line), [2, 3, 4, 7, 8])
        XCTAssertTrue(findings.allSatisfy { $0.rule == .color })
        XCTAssertTrue(findings[0].candidates.contains("colors.surfaceBrandPrimary"))
        XCTAssertTrue(findings[1].candidates.contains("colors.surfaceBrandPrimary"))
        XCTAssertTrue(findings[2].tokenMatches.isEmpty)
        XCTAssertTrue(findings[3].tokenMatches.isEmpty)
    }

    func testElevationCompositeAndPartialMatching() throws {
        let analyzer = try Analyzer(registry: Registry.bundled(), referenceTheme: "OrangeTheme")
        let source = """
        import SwiftUI
        Text("Test").shadow(color: .black.opacity(0.24), radius: 2, x: 0, y: 1)
        Text("Test").shadow(radius: 4, x: 0, y: 4)
        Text("Test").shadow(color: theme.elevations.colorRaised, radius: theme.elevations.blurRaised)
        """
        let findings = analyzer.analyze(source: source, path: "View.swift", includeCandidates: true).filter { $0.rule == .elevation }
        XCTAssertEqual(findings.count, 2)
        XCTAssertEqual(findings[0].candidates, ["elevations.raised"])
        XCTAssertFalse(findings[0].tokenMatches[0].exact)
        XCTAssertTrue(findings[1].candidates.contains("elevations.drag"))
        XCTAssertTrue(findings[1].tokenMatches.allSatisfy { !$0.exact })
        XCTAssertTrue(findings.flatMap(\.tokenMatches).allSatisfy { Set($0.referenceValues.keys) == ["OrangeTheme"] })
    }

    func testFontStylesWeightsAndSpacing() throws {
        let analyzer = try Analyzer(registry: Registry.bundled(), referenceTheme: "OrangeTheme")
        let source = """
        import SwiftUI
        Text("Test").font(.system(size: 14, weight: .regular))
        Text("Test").font(.custom("Helvetica Neue", size: 16))
        Text("Test").font(.title).fontWeight(.bold).tracking(-0.2).lineSpacing(4)
        Text("Test").font(theme.fonts.bodyDefaultMedium)
        """
        let findings = analyzer.analyze(source: source, path: "View.swift", includeCandidates: true)
        XCTAssertEqual(findings.count, 6)
        XCTAssertTrue(findings.allSatisfy { $0.rule == .typography })
        XCTAssertTrue(findings[0].candidates.contains("fonts.bodyDefaultMedium"))
        XCTAssertTrue(findings[0].tokenMatches.allSatisfy { !$0.exact })
        XCTAssertTrue(findings.contains { $0.candidates.contains(where: { $0.hasPrefix("fonts.letterSpacing") }) })
        XCTAssertTrue(findings.filter { $0.message == "Review hard-coded typographic spacing." }.contains { $0.tokenMatches.isEmpty })
    }

    func testUIKitAndAppKitLiteralsAreReviewed() throws {
        let analyzer = try Analyzer(registry: Registry.bundled())
        let source = """
        import UIKit
        let red = UIColor.red
        let blue = UIColor(red: 0, green: 0, blue: 1, alpha: 1)
        let font = UIFont.systemFont(ofSize: 24)
        let insets = UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 16)
        """
        XCTAssertEqual(analyzer.analyze(source: source, path: "UIKit.swift").map(\.rule), [.color, .color, .typography, .spacing])
    }

    func testTechnicalConfigurationJSONRoundTrip() throws {
        let json = Data(#"{"oudsVersion":"4.0.0","oudsTheme":"OrangeTheme","excludedDirectories":["GeneratedViews"]}"#.utf8)
        let config = try JSONDecoder().decode(Configuration.self, from: json)
        XCTAssertEqual(config.oudsVersion, "4.0.0")
        XCTAssertEqual(config.excludedDirectories, ["GeneratedViews"])
        let encoded = try JSONEncoder().encode(config)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        XCTAssertEqual(Set(object.keys), ["oudsVersion", "oudsTheme", "excludedDirectories"])
        let roundTrip = try JSONDecoder().decode(Configuration.self, from: encoded)
        XCTAssertEqual(roundTrip.oudsVersion, config.oudsVersion)
        XCTAssertEqual(roundTrip.oudsTheme, config.oudsTheme)
        XCTAssertEqual(roundTrip.excludedDirectories, config.excludedDirectories)
    }
}

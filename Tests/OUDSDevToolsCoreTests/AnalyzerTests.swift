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

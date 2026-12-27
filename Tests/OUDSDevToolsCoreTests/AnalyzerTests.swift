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
        let a = Button("Continue") {}
        let b = Toggle("On", isOn: $on)
        let c = TextField("Name", text: $name)
        let d = ColorRawTokens.someColor
        let e = Link("Link", destination: url)
        let f = ProgressView()
        """
        let findings = analyzer.analyze(source: source, path: "View.swift", includeCandidates: true)
        XCTAssertEqual(Set(findings.map(\.rule)), Set(Rule.allCases))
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

    func testSettingsAndQualifiedNativeCalls() throws {
        let settings = Configuration(disabledRules: [.spacing], severities: [.nativeButton: .error])
        let analyzer = try Analyzer(registry: Registry.bundled(), configuration: settings)
        let source = "import SwiftUI\nSwiftUI.Button(\"OK\") {}.padding(-2)\ncustom.Button()"
        let findings = analyzer.analyze(source: source, path: "View.swift")
        XCTAssertEqual(findings.count, 1)
        XCTAssertEqual(findings.first?.rule, .nativeButton)
        XCTAssertEqual(findings.first?.severity, .error)
    }

    func testConfigurationJSONRoundTrip() throws {
        let json = Data(#"{"disabledRules":["native_toggle"],"severities":{"hardcoded_color":"error"}}"#.utf8)
        let config = try JSONDecoder().decode(Configuration.self, from: json)
        XCTAssertEqual(config.disabledRules, [.nativeToggle])
        XCTAssertEqual(config.severities[.color], .error)
        let roundTrip = try JSONDecoder().decode(Configuration.self, from: JSONEncoder().encode(config))
        XCTAssertEqual(roundTrip.severities, config.severities)
    }
}

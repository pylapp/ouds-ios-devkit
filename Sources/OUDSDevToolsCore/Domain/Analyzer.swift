// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation
import SwiftParser
import SwiftSyntax

/// Syntax-only review of SwiftUI/OUDS code. No semantic type resolution is performed.
public struct Analyzer: Sendable {
    public let registry: Registry
    public let referenceTheme: String?

    public init(registry: Registry, referenceTheme: String? = nil) {
        self.registry = registry
        self.referenceTheme = referenceTheme
    }

    public func analyze(source: String, path: String, includeCandidates: Bool = false) -> [Finding] {
        let tree = Parser.parse(source: source)
        let imports = ImportVisitor(viewMode: .sourceAccurate)
        imports.walk(tree)
        guard imports.hasUIImport else { return [] }
        let visitor = RuleVisitor(
            registry: registry,
            converter: SourceLocationConverter(fileName: path, tree: tree),
            path: path, includeCandidates: includeCandidates, referenceTheme: referenceTheme
        )
        visitor.walk(tree)
        var seen = Set<String>()
        return visitor.findings.filter { seen.insert($0.id).inserted }.sorted { ($0.line, $0.column, $0.rule.rawValue) < ($1.line, $1.column, $1.rule.rawValue) }
    }
}

private final class ImportVisitor: SyntaxVisitor {
    var hasUIImport = false

    override func visit(_ node: ImportDeclSyntax) -> SyntaxVisitorContinueKind {
        if let module = node.path.first?.name.text {
            hasUIImport = hasUIImport || module == "SwiftUI" || module.hasPrefix("OUDS")
        }
        return .skipChildren
    }
}

private final class RuleVisitor: SyntaxVisitor {
    let registry: Registry
    let converter: SourceLocationConverter
    let path: String
    let includeCandidates: Bool
    let ranker: TokenRanker
    var findings: [Finding] = []

    init(registry: Registry, converter: SourceLocationConverter,
         path: String, includeCandidates: Bool, referenceTheme: String?) {
        self.registry = registry
        self.converter = converter
        self.path = path
        self.includeCandidates = includeCandidates
        ranker = TokenRanker(registry: registry, referenceTheme: referenceTheme)
        super.init(viewMode: .sourceAccurate)
    }

    private func emit(_ rule: Rule, at node: some SyntaxProtocol, _ message: String,
                      candidates: [String] = [], matches: [TokenMatch] = []) {
        let location = converter.location(for: node.positionAfterSkippingLeadingTrivia)
        let names = matches.isEmpty ? candidates : matches.map(\.name)
        findings.append(Finding(rule: rule, path: path, line: location.line, column: location.column,
                                message: message, candidates: includeCandidates ? names : [],
                                tokenMatches: includeCandidates ? matches : []))
    }

    private func tokens(_ category: String, prefixes: [String], value: Double?) -> [TokenMatch] {
        guard includeCandidates, let value else { return [] }
        return ranker.numeric(value, category: category, prefixes: prefixes)
    }

    private func colors(_ value: String?, context: String?) -> [TokenMatch] {
        guard includeCandidates, let value, let context else { return [] }
        let prefixes: [String]
        switch context {
        case "foregroundStyle", "foregroundColor": prefixes = ["content"]
        case "background": prefixes = ["bg", "surface"]
        case "fill": prefixes = ["surface"]
        case "stroke", "border": prefixes = ["border"]
        case "tint": prefixes = ["action"]
        default: return []
        }
        return ranker.color(value, prefixes: prefixes)
    }

    private func components(_ names: [String]) -> [String] {
        guard includeCandidates else { return [] }
        return names.filter { registry.hasComponent($0) }
    }

    private func name(_ expression: ExprSyntax) -> String? {
        if let reference = expression.as(DeclReferenceExprSyntax.self) { return reference.baseName.text }
        if let member = expression.as(MemberAccessExprSyntax.self) { return member.declName.baseName.text }
        return nil
    }

    private func isNativeCall(_ expression: ExprSyntax) -> Bool {
        if expression.is(DeclReferenceExprSyntax.self) { return true }
        return expression.as(MemberAccessExprSyntax.self)?.base?.as(DeclReferenceExprSyntax.self)?.baseName.text == "SwiftUI"
    }

    private func isNumber(_ expression: ExprSyntax) -> Bool {
        if expression.is(IntegerLiteralExprSyntax.self) || expression.is(FloatLiteralExprSyntax.self) { return true }
        if let prefix = expression.as(PrefixOperatorExprSyntax.self), ["-", "+"].contains(prefix.operator.text) {
            return isNumber(prefix.expression)
        }
        return false
    }

    private func literalNumber(_ expression: ExprSyntax) -> Double? {
        let text: String
        if let integer = expression.as(IntegerLiteralExprSyntax.self) {
            text = integer.literal.text
        } else if let float = expression.as(FloatLiteralExprSyntax.self) {
            text = float.literal.text
        } else if let prefix = expression.as(PrefixOperatorExprSyntax.self),
                  let value = literalNumber(prefix.expression) {
            if prefix.operator.text == "-" { return -value }
            if prefix.operator.text == "+" { return value }
            return nil
        } else {
            return nil
        }
        guard let value = Double(text.replacingOccurrences(of: "_", with: "")), value.isFinite else { return nil }
        return value
    }

    private func knownColor(_ expression: ExprSyntax) -> String? {
        guard isBuiltinColor(expression), let member = expression.as(MemberAccessExprSyntax.self) else { return nil }
        // Other named SwiftUI colors are system-dependent; never invent their RGB values.
        switch member.declName.baseName.text {
        case "black": return "#000000FF"
        case "white": return "#FFFFFFFF"
        case "clear": return "#00000000"
        default: return nil
        }
    }

    private func rgbLiteral(_ arguments: LabeledExprListSyntax) -> String? {
        var channels: [String: Double] = [:]
        for arg in arguments {
            guard let label = arg.label?.text else {
                // SwiftUI Color's default space is sRGB. Never compare Display P3 as sRGB.
                guard arg.expression.trimmedDescription == ".sRGB" else { return nil }
                continue
            }
            guard ["red", "green", "blue", "white", "opacity"].contains(label),
                  let value = literalNumber(arg.expression), (0...1).contains(value) else { return nil }
            channels[label] = value
        }
        let rgb: [Double]
        if let white = channels["white"], channels.count == (channels["opacity"] == nil ? 1 : 2) {
            rgb = [white, white, white]
        } else if let red = channels["red"], let green = channels["green"], let blue = channels["blue"],
                  channels.count == (channels["opacity"] == nil ? 3 : 4) {
            rgb = [red, green, blue]
        } else {
            return nil
        }
        return "#" + (rgb + [channels["opacity"] ?? 1]).map { String(format: "%02X", UInt32(($0 * 255).rounded())) }.joined()
    }

    private func outerColorContext(_ node: FunctionCallExprSyntax) -> String? {
        var parent = Syntax(node).parent
        while let ancestor = parent {
            if let call = ancestor.as(FunctionCallExprSyntax.self) {
                guard call.calledExpression.is(MemberAccessExprSyntax.self) else { return nil }
                return name(call.calledExpression)
            }
            parent = ancestor.parent
        }
        return nil
    }

    private func isBuiltinColor(_ expression: ExprSyntax) -> Bool {
        guard let member = expression.as(MemberAccessExprSyntax.self) else { return false }
        let colors: Set<String> = ["black", "white", "gray", "red", "orange", "yellow", "green", "mint",
                                   "teal", "cyan", "blue", "indigo", "purple", "pink", "brown", "clear",
                                   "primary", "secondary"]
        guard colors.contains(member.declName.baseName.text) else { return false }
        guard let base = member.base else { return true }
        return name(base) == "Color"
    }

    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        guard let called = name(node.calledExpression) else { return .visitChildren }
        let args = node.arguments
        let member = node.calledExpression.as(MemberAccessExprSyntax.self)
        let mightBeModifier = member != nil
        let site = member.map { Syntax($0.declName) } ?? Syntax(node.calledExpression)
        func numeric(_ labels: Set<String>) -> Bool {
            args.contains { labels.contains($0.label?.text ?? "") && isNumber($0.expression) }
        }
        func value(_ label: String) -> Double? {
            args.filter { ($0.label?.text ?? "") == label }.compactMap { self.literalNumber($0.expression) }.first
        }

        if (called == "padding" && mightBeModifier && numeric([""])) ||
            (["HStack", "VStack", "LazyHStack", "LazyVStack"].contains(called) && isNativeCall(node.calledExpression) && numeric(["spacing"])) ||
            (called == "Spacer" && isNativeCall(node.calledExpression) && numeric(["minLength"])) {
            let prefixes: [String]
            let input: Double?
            if called == "padding" {
                let edge = args.first?.expression.trimmedDescription
                if [".horizontal", ".leading", ".trailing"].contains(edge ?? "") {
                    prefixes = ["paddingInline"]
                } else if [".vertical", ".top", ".bottom"].contains(edge ?? "") {
                    prefixes = ["paddingBlock"]
                } else {
                    prefixes = ["paddingInline", "paddingBlock"]
                }
                input = value("")
            } else if ["HStack", "LazyHStack"].contains(called) {
                prefixes = ["columnGap"]
                input = value("spacing")
            } else if ["VStack", "LazyVStack"].contains(called) {
                prefixes = ["rowGap"]
                input = value("spacing")
            } else {
                prefixes = ["fixed", "scaled"]
                input = value("minLength")
            }
            emit(.spacing, at: site, "Review hard-coded spacing; use a semantic spacing token when appropriate.",
                 matches: tokens("spaces", prefixes: prefixes, value: input))
        }

        if ["foregroundStyle", "foregroundColor", "background", "tint", "fill", "stroke", "border"].contains(called),
           mightBeModifier, args.contains(where: { isBuiltinColor($0.expression) }) {
            let color = args.compactMap { knownColor($0.expression) }.first
            emit(.color, at: site, "Review a built-in SwiftUI color; choose an OUDS color by semantic intent.",
                 matches: colors(color, context: called))
        }
        if called == "Color", isNativeCall(node.calledExpression),
           numeric(["red", "green", "blue", "white", "hue", "saturation", "brightness", "opacity"]) {
            emit(.color, at: site, "Review a numeric color initializer; choose an OUDS semantic color when appropriate.",
                 matches: colors(rgbLiteral(args), context: outerColorContext(node)))
        }
        if ["system", "custom"].contains(called), mightBeModifier, numeric(["size"]) {
            emit(.typography, at: site, "Review a fixed font size; use an OUDS typography token or component.",
                 matches: tokens("fonts", prefixes: ["size"], value: value("size")))
        }
        if (called == "cornerRadius" && mightBeModifier && numeric([""])) ||
            (called == "RoundedRectangle" && isNativeCall(node.calledExpression) && numeric(["cornerRadius"])) ||
            (called == "border" && mightBeModifier && numeric(["width"])) {
            let prefix = called == "border" ? "width" : "radius"
            let input = value(called == "border" ? "width" : (called == "RoundedRectangle" ? "cornerRadius" : ""))
            emit(.border, at: site, "Review a hard-coded border width or corner radius.",
                 matches: tokens("borders", prefixes: [prefix], value: input))
        }
        if called == "opacity", mightBeModifier, numeric([""]) {
            emit(.opacity, at: site, "Review a hard-coded opacity.",
                 matches: tokens("opacities", prefixes: [""], value: value("")))
        }
        if called == "shadow", mightBeModifier, numeric(["radius", "x", "y"]) {
            // An elevation combines blur, offsets and color. Comparing only the radius
            // would imply a misleading replacement for the complete effect.
            emit(.elevation, at: site, "Review a hard-coded shadow; consider OUDS elevation tokens.")
        }

        if isNativeCall(node.calledExpression) {
            let mapping: (Rule, [String])?
            switch called {
            case "Button": mapping = (.nativeButton, ["OUDSButton"])
            case "Toggle": mapping = (.nativeToggle, ["OUDSSwitch", "OUDSSwitchItem"])
            case "TextField": mapping = (.nativeTextInput, ["OUDSTextInput"])
            case "SecureField": mapping = (.nativeTextInput, ["OUDSPasswordInput"])
            case "TextEditor": mapping = (.nativeTextInput, ["OUDSTextArea"])
            case "Link": mapping = (.nativeLink, ["OUDSLink"])
            case "NavigationLink": mapping = (.nativeLink, ["OUDSNavigationLink"])
            case "ProgressView": mapping = (.nativeProgress, ["OUDSLinearProgressIndicator", "OUDSCircularProgressIndicator"])
            default: mapping = nil
            }
            if let (rule, names) = mapping {
                emit(rule, at: site, "Review native \(called) usage; an OUDS component may be appropriate.", candidates: components(names))
            }
        }
        return .visitChildren
    }

    override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
        if let base = node.base, let type = name(base), registry.rawTokenTypes.contains(type) {
            emit(.rawToken, at: node, "Review direct raw-token usage; prefer a suitable theme semantic token when available.")
        }
        return .visitChildren
    }
}

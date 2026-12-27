// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import SwiftParser
import SwiftSyntax

/// Syntax-only review of SwiftUI/OUDS code. No semantic type resolution is performed.
public struct Analyzer: Sendable {
    public let registry: Registry
    public let configuration: Configuration

    public init(registry: Registry, configuration: Configuration = .init()) {
        self.registry = registry
        self.configuration = configuration
    }

    public func analyze(source: String, path: String, includeCandidates: Bool = false) -> [Finding] {
        let tree = Parser.parse(source: source)
        let imports = ImportVisitor(viewMode: .sourceAccurate)
        imports.walk(tree)
        guard imports.hasUIImport else { return [] }
        let visitor = RuleVisitor(
            registry: registry, configuration: configuration,
            converter: SourceLocationConverter(fileName: path, tree: tree),
            path: path, includeCandidates: includeCandidates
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
    let configuration: Configuration
    let converter: SourceLocationConverter
    let path: String
    let includeCandidates: Bool
    var findings: [Finding] = []

    init(registry: Registry, configuration: Configuration, converter: SourceLocationConverter,
         path: String, includeCandidates: Bool) {
        self.registry = registry
        self.configuration = configuration
        self.converter = converter
        self.path = path
        self.includeCandidates = includeCandidates
        super.init(viewMode: .sourceAccurate)
    }

    private func emit(_ rule: Rule, at node: some SyntaxProtocol, _ message: String, candidates: [String] = []) {
        guard !configuration.disabledRules.contains(rule) else { return }
        let location = converter.location(for: node.positionAfterSkippingLeadingTrivia)
        findings.append(Finding(rule: rule, severity: configuration.severities[rule] ?? .warning,
                                path: path, line: location.line, column: location.column,
                                message: message, candidates: includeCandidates ? candidates : []))
    }

    private func tokens(_ category: String, prefix: String? = nil) -> [String] {
        guard includeCandidates else { return [] }
        return Array(registry.tokenNames(in: category, prefix: prefix).prefix(8))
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

        if (called == "padding" && mightBeModifier && numeric([""])) ||
            (["HStack", "VStack", "LazyHStack", "LazyVStack"].contains(called) && isNativeCall(node.calledExpression) && numeric(["spacing"])) ||
            (called == "Spacer" && isNativeCall(node.calledExpression) && numeric(["minLength"])) {
            let prefix = called == "padding" ? "padding" : nil
            emit(.spacing, at: site, "Review hard-coded spacing; use a semantic spacing token when appropriate.", candidates: tokens("spaces", prefix: prefix))
        }

        if ["foregroundStyle", "foregroundColor", "background", "tint", "fill", "stroke", "border"].contains(called),
           mightBeModifier, args.contains(where: { isBuiltinColor($0.expression) }) {
            emit(.color, at: site, "Review a built-in SwiftUI color; choose an OUDS color by semantic intent.", candidates: tokens("colors"))
        }
        if called == "Color", isNativeCall(node.calledExpression),
           numeric(["red", "green", "blue", "white", "hue", "saturation", "brightness", "opacity"]) {
            emit(.color, at: site, "Review a numeric color initializer; choose an OUDS semantic color when appropriate.", candidates: tokens("colors"))
        }
        if ["system", "custom"].contains(called), mightBeModifier, numeric(["size"]) {
            emit(.typography, at: site, "Review a fixed font size; use an OUDS typography token or component.", candidates: tokens("fonts"))
        }
        if (called == "cornerRadius" && mightBeModifier && numeric([""])) ||
            (called == "RoundedRectangle" && isNativeCall(node.calledExpression) && numeric(["cornerRadius"])) ||
            (called == "border" && mightBeModifier && numeric(["width"])) {
            let prefix = called == "border" ? "width" : "radius"
            emit(.border, at: site, "Review a hard-coded border width or corner radius.", candidates: tokens("borders", prefix: prefix))
        }
        if called == "opacity", mightBeModifier, numeric([""]) {
            emit(.opacity, at: site, "Review a hard-coded opacity.", candidates: tokens("opacities"))
        }
        if called == "shadow", mightBeModifier, numeric(["radius", "x", "y"]) {
            emit(.elevation, at: site, "Review a hard-coded shadow; consider OUDS elevation tokens.", candidates: tokens("elevations"))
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

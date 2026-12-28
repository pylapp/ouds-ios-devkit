// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import SwiftParser
import SwiftSyntax

/// Source evidence, not compiler-resolved theme identity.
struct ThemeEvidence {
    var names: Set<String> = []
    var hasCustomProvider = false
    var hasUnresolvedInjection = false

    mutating func merge(_ evidence: ThemeEvidence) {
        names.formUnion(evidence.names)
        hasCustomProvider = hasCustomProvider || evidence.hasCustomProvider
        hasUnresolvedInjection = hasUnresolvedInjection || evidence.hasUnresolvedInjection
    }

    func referenceTheme(explicit: String?, supported: [String]) -> String? {
        guard !hasCustomProvider else { return nil }
        if let explicit {
            // Do not disregard contradictory source evidence.
            return supported.contains(explicit) && names.allSatisfy { $0 == explicit } ? explicit : nil
        }
        guard !hasUnresolvedInjection, names.count == 1, let theme = names.first,
              supported.contains(theme) else { return nil }
        return theme
    }
}

struct ThemeDetector {
    let knownThemes: Set<String>

    func detect(source: String) -> ThemeEvidence {
        let visitor = ThemeVisitor(knownThemes: knownThemes.union(["OUDSTheme"]))
        visitor.walk(Parser.parse(source: source))
        return visitor.evidence
    }
}

private final class ThemeVisitor: SyntaxVisitor {
    let knownThemes: Set<String>
    var importsOUDS = false
    private var result = ThemeEvidence()
    private var bindings: [String: [String]] = [:]
    private var indirectInjections: [String] = []

    init(knownThemes: Set<String>) {
        self.knownThemes = knownThemes
        super.init(viewMode: .sourceAccurate)
    }

    var evidence: ThemeEvidence {
        guard importsOUDS else { return ThemeEvidence() }
        var evidence = result
        // Only accept simple, unambiguous declarations in the same source file.
        for binding in indirectInjections {
            guard let matches = bindings[binding], matches.count == 1,
                  let theme = matches.first, knownThemes.contains(theme) else {
                evidence.hasUnresolvedInjection = true
                continue
            }
            evidence.names.insert(theme)
        }
        return evidence
    }

    override func visit(_ node: ImportDeclSyntax) -> SyntaxVisitorContinueKind {
        if node.path.first?.name.text.hasPrefix("OUDS") == true { importsOUDS = true }
        return .skipChildren
    }

    private func callName(_ expression: ExprSyntax) -> String? {
        if let reference = expression.as(DeclReferenceExprSyntax.self) { return reference.baseName.text }
        if let member = expression.as(MemberAccessExprSyntax.self),
           member.base?.as(DeclReferenceExprSyntax.self)?.baseName.text.hasPrefix("OUDS") == true {
            return member.declName.baseName.text
        }
        return nil
    }

    private func stockTheme(_ call: FunctionCallExprSyntax) -> String? {
        guard let theme = callName(call.calledExpression), knownThemes.contains(theme) else { return nil }
        // A non-nil injected provider can replace the default semantic tokens.
        // Tuning, name and font family do not replace the ranked scalar/color providers.
        let nonProviderOptions: Set<String> = ["name", "fontFamily", "tuning"]
        guard call.arguments.allSatisfy({
            $0.expression.is(NilLiteralExprSyntax.self) || nonProviderOptions.contains($0.label?.text ?? "")
        }) else { return nil }
        return theme
    }

    override func visit(_ node: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
        for binding in node.bindings {
            guard let identifier = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text else { continue }
            let call = binding.initializer?.value.as(FunctionCallExprSyntax.self)
            bindings[identifier, default: []].append(call.flatMap { self.stockTheme($0) } ?? "")
        }
        return .visitChildren
    }

    private func registerInjection(_ expression: ExprSyntax) {
        if let call = expression.as(FunctionCallExprSyntax.self) {
            if let theme = stockTheme(call) {
                result.names.insert(theme)
            } else {
                result.hasCustomProvider = true
            }
        } else if let binding = expression.as(DeclReferenceExprSyntax.self) {
            indirectInjections.append(binding.baseName.text)
        } else {
            result.hasUnresolvedInjection = true
        }
    }

    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        if let name = callName(node.calledExpression) {
            if knownThemes.contains(name) {
                result.names.insert(name)
                if stockTheme(node) == nil { result.hasCustomProvider = true }
            }
            if name == "OUDSThemeableView", let argument = node.arguments.first(where: { $0.label?.text == "theme" }) {
                registerInjection(argument.expression)
            }
        }
        if node.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text == "environment",
           node.arguments.first?.expression.trimmedDescription == "\\.theme",
           node.arguments.count == 2, let value = node.arguments.last {
            registerInjection(value.expression)
        }
        return .visitChildren
    }
}

// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import SwiftSyntax

/// Curated syntax-level mappings, checked against the exact registry overload.
/// A recommendation is independent of a token's value match and is never a fix.
struct ModifierRecommendations {
    let registry: Registry
    let enabled: Bool

    private func signatures(on receiver: String = "View", named name: String, labels: [String], tokenType: String? = nil) -> [String] {
        guard enabled else { return [] }
        return registry.extensionMethods(on: receiver, named: name, labels: labels, accepting: tokenType).map(\.qualifiedSignature)
    }

    private func method(_ call: FunctionCallExprSyntax) -> String? {
        call.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text
    }

    private func labels(_ call: FunctionCallExprSyntax) -> [String] {
        call.arguments.map { $0.label?.text ?? "_" }
    }

    /// The literal must be a direct first argument, not nested in a closure,
    /// another modifier, or a color-producing expression such as a gradient.
    func enclosingModifier(for node: FunctionCallExprSyntax) -> FunctionCallExprSyntax? {
        let parent = node.parent?.is(ForceUnwrapExprSyntax.self) == true ? node.parent?.parent : node.parent
        guard enabled,
              let argument = parent?.as(LabeledExprSyntax.self),
              let call = argument.parent?.parent?.as(FunctionCallExprSyntax.self),
              call.arguments.first?.id == argument.id, method(call) != nil else { return nil }
        return call
    }

    func color(_ call: FunctionCallExprSyntax) -> [String] {
        guard enabled, let name = method(call), call.trailingClosure == nil else { return [] }
        let supplied = labels(call)
        guard supplied.first == "_" else { return [] }
        switch name {
        case "foregroundStyle", "foregroundColor", "tint", "accentColor":
            guard supplied == ["_"] else { return [] }
            return signatures(named: name, labels: supplied, tokenType: "MultipleColorSemanticToken")
        case "background":
            guard [["_"], ["_", "in"], ["_", "in", "fillStyle"]].contains(supplied) else { return [] }
            return signatures(named: name, labels: supplied, tokenType: "MultipleColorSemanticToken")
        case "fill":
            guard [["_"], ["_", "style"]].contains(supplied) else { return [] }
            return signatures(on: "Shape", named: name, labels: supplied, tokenType: "MultipleColorSemanticToken")
        case "border":
            return border(call)
        default:
            return []
        }
    }

    func border(_ call: FunctionCallExprSyntax) -> [String] {
        guard method(call) == "border", [["_"], ["_", "width"]].contains(labels(call)) else { return [] }
        // This API also requires a style and radius: present it for review,
        // never as a drop-in replacement of SwiftUI's two-parameter border.
        return signatures(named: "border", labels: ["style", "width", "radius", "color"], tokenType: "BorderWidthSemanticToken")
    }

    func shadow(_ call: FunctionCallExprSyntax) -> [String] {
        let supplied = labels(call)
        guard method(call) == "shadow", supplied.contains("radius"),
              supplied.allSatisfy({ ["color", "radius", "x", "y"].contains($0) }) else { return [] }
        // ElevationCompositeSemanticToken aliases MultipleElevationCompositeRawToken in OUDS 4.0.0.
        return signatures(named: "shadow", labels: ["_"], tokenType: "MultipleElevationCompositeRawToken")
    }

    func font(_ call: FunctionCallExprSyntax, matches: [TokenMatch] = []) -> [String] {
        guard method(call) == "font", labels(call) == ["_"] else { return [] }
        let composite = signatures(named: "font", labels: ["_"], tokenType: "MultipleFontCompositeSemanticToken")
        guard enabled else { return [] }
        let named = matches.flatMap { match -> [String] in
            guard let token = registry.tokens.first(where: {
                $0.qualifiedName == match.name && $0.type == "MultipleFontCompositeSemanticToken"
            }) else { return [] }
            return registry.extensionMethods(on: "View", named: token.name, labels: ["_"])
                .filter { $0.parameters.first?.type == "OUDSTheme" }.map(\.qualifiedSignature)
        }
        return composite + Array(Set(named)).sorted()
    }

    func padding(_ call: FunctionCallExprSyntax, matches: [TokenMatch]) -> [String] {
        // The OUDS overload expects adaptive spaces, not a scalar fixed token.
        guard method(call) == "padding",
              matches.contains(where: { match in
                  registry.tokens.contains { $0.qualifiedName == match.name && $0.type == "MultipleSpaceSemanticToken" }
              }) else { return [] }
        return signatures(named: "padding", labels: ["_", "_"], tokenType: "MultipleSpaceSemanticToken")
    }
}

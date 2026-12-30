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
            path: path, includeCandidates: includeCandidates, referenceTheme: referenceTheme, hasSwiftUIImport: imports.hasSwiftUIImport
        )
        visitor.walk(tree)
        var seen = Set<String>()
        return visitor.findings.filter { seen.insert($0.id).inserted }.sorted { ($0.line, $0.column, $0.rule.rawValue) < ($1.line, $1.column, $1.rule.rawValue) }
    }
}

private final class ImportVisitor: SyntaxVisitor {
    var hasUIImport = false
    var hasSwiftUIImport = false

    override func visit(_ node: ImportDeclSyntax) -> SyntaxVisitorContinueKind {
        if let module = node.path.first?.name.text {
            hasSwiftUIImport = hasSwiftUIImport || module == "SwiftUI" || module.hasPrefix("OUDS")
            hasUIImport = hasUIImport || ["SwiftUI", "UIKit", "AppKit"].contains(module) || module.hasPrefix("OUDS")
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
    let modifiers: ModifierRecommendations
    var findings: [Finding] = []

    init(registry: Registry, converter: SourceLocationConverter,
         path: String, includeCandidates: Bool, referenceTheme: String?, hasSwiftUIImport: Bool) {
        self.registry = registry
        self.converter = converter
        self.path = path
        self.includeCandidates = includeCandidates
        ranker = TokenRanker(registry: registry, referenceTheme: referenceTheme)
        modifiers = ModifierRecommendations(registry: registry, enabled: includeCandidates && hasSwiftUIImport)
        super.init(viewMode: .sourceAccurate)
    }

    private func emit(_ rule: Rule, at node: some SyntaxProtocol, _ message: String,
                      candidates: [String] = [], matches: [TokenMatch] = [], modifierCandidates: [String] = []) {
        let location = converter.location(for: node.positionAfterSkippingLeadingTrivia)
        let names = matches.isEmpty ? candidates : matches.map(\.name)
        findings.append(Finding(rule: rule, path: path, line: location.line, column: location.column,
                                message: message, candidates: includeCandidates ? names : [],
                                tokenMatches: includeCandidates ? matches : [], modifierCandidates: includeCandidates ? modifierCandidates : []))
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
        case "stroke", "strokeBorder", "border": prefixes = ["border"]
        case "tint", "accentColor": prefixes = ["action"]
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
        return ["SwiftUI", "UIKit", "AppKit"].contains(expression.as(MemberAccessExprSyntax.self)?.base?.as(DeclReferenceExprSyntax.self)?.baseName.text ?? "")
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
            let channel = label == "alpha" ? "opacity" : (label == "srgbRed" ? "red" : label)
            guard ["red", "green", "blue", "white", "opacity"].contains(channel),
                  let value = literalNumber(arg.expression), (0...1).contains(value) else { return nil }
            channels[channel] = value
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

    private func stringLiteral(_ expression: ExprSyntax) -> String? {
        guard let literal = expression.as(StringLiteralExprSyntax.self), literal.segments.count == 1,
              let segment = literal.segments.first?.as(StringSegmentSyntax.self) else { return nil }
        return segment.content.text
    }

    /// Detect hexadecimal color literals in a color initializer, not arbitrary strings or numbers.
    /// Only known RGB/RGBA conventions are eligible for value comparisons.
    private func hexLiteral(_ expression: ExprSyntax, label: String) -> (recognized: Bool, rgba: String?) {
        let labels = ["hexadecimalCode", "hex", "hexString", "rgba", "rgb", "argb"]
        let text: String
        if let string = stringLiteral(expression) {
            guard labels.contains(label) || string.hasPrefix("#") else { return (false, nil) }
            text = string
        } else if let integer = expression.as(IntegerLiteralExprSyntax.self), labels.contains(label),
                  integer.literal.text.lowercased().hasPrefix("0x") {
            text = String(integer.literal.text.dropFirst(2)).replacingOccurrences(of: "_", with: "")
        } else {
            return (false, nil)
        }
        let digits = text.hasPrefix("#") ? String(text.dropFirst()) : text
        guard [3, 4, 6, 8].contains(digits.count), UInt32(digits, radix: 16) != nil,
              digits.allSatisfy({ "0123456789abcdefABCDEF".contains($0) }) else { return (false, nil) }
        if digits.count == 6, label != "argb", label != "rgba" {
            return (true, "#" + digits.uppercased() + "FF")
        }
        if digits.count == 8, ["hexadecimalCode", "rgba"].contains(label) {
            return (true, "#" + digits.uppercased())
        }
        return (true, nil)
    }

    private func colorLiteral(_ expression: ExprSyntax) -> String? {
        if let known = knownColor(expression) { return known }
        if let unwrap = expression.as(ForceUnwrapExprSyntax.self) { return colorLiteral(unwrap.expression) }
        guard let call = expression.as(FunctionCallExprSyntax.self) else { return nil }
        if let member = call.calledExpression.as(MemberAccessExprSyntax.self),
           name(call.calledExpression) == "opacity", let base = member.base,
           let rgba = colorLiteral(base), let arg = call.arguments.first,
           let opacity = literalNumber(arg.expression), (0...1).contains(opacity),
           let alpha = UInt32(rgba.suffix(2), radix: 16) {
            return String(rgba.dropLast(2)) + String(format: "%02X", UInt32((Double(alpha) * opacity).rounded()))
        }
        guard let type = name(call.calledExpression), ["Color", "UIColor", "NSColor"].contains(type),
              isNativeCall(call.calledExpression) else { return nil }
        for arg in call.arguments {
            let hex = hexLiteral(arg.expression, label: arg.label?.text ?? "")
            if hex.recognized { return hex.rgba }
        }
        // UIKit/AppKit numeric spaces are not assumed to be SwiftUI sRGB.
        return type == "Color" ? rgbLiteral(call.arguments) : nil
    }

    private func isNamedColorExpression(_ expression: ExprSyntax) -> Bool {
        if isBuiltinColor(expression) { return true }
        if let call = expression.as(FunctionCallExprSyntax.self),
           name(call.calledExpression) == "opacity",
           let base = call.calledExpression.as(MemberAccessExprSyntax.self)?.base {
            return isBuiltinColor(base)
        }
        return false
    }

    private func isFontStyle(_ expression: ExprSyntax) -> Bool {
        guard let member = expression.as(MemberAccessExprSyntax.self),
              member.base.map({ name($0) == "Font" || name($0) == "TextStyle" }) ?? true else { return false }
        return ["largeTitle", "title", "title2", "title3", "headline", "subheadline", "body", "callout",
                "footnote", "caption", "caption2"].contains(member.declName.baseName.text)
    }

    private func fontWeight(_ expression: ExprSyntax) -> Double? {
        let weights: [String: Double] = ["thin": 100, "ultraLight": 200, "light": 300, "regular": 400,
                                         "medium": 500, "semibold": 600, "bold": 700, "black": 950]
        guard let member = expression.as(MemberAccessExprSyntax.self),
              member.base.map({ name($0) == "Weight" }) ?? true else { return nil }
        return weights[member.declName.baseName.text]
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
                                   "primary", "secondary", "systemRed", "systemOrange", "systemBlue", "systemGreen",
                                   "systemYellow", "systemPink", "systemPurple", "systemGray", "label", "systemBackground"]
        guard colors.contains(member.declName.baseName.text) else { return false }
        guard let base = member.base else { return true }
        return ["Color", "UIColor", "NSColor"].contains(name(base) ?? "")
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
            let matches = tokens("spaces", prefixes: prefixes, value: input)
            emit(.spacing, at: site, "Review hard-coded spacing; use a semantic spacing token when appropriate.",
                 matches: matches, modifierCandidates: modifiers.padding(node, matches: matches))
        }

        if ["foregroundStyle", "foregroundColor", "background", "tint", "accentColor", "fill", "stroke", "strokeBorder", "border"].contains(called),
           mightBeModifier, args.contains(where: { isNamedColorExpression($0.expression) }) {
            let color = args.compactMap { colorLiteral($0.expression) }.first
            emit(.color, at: site, "Review a built-in SwiftUI color; choose an OUDS color by semantic intent.",
                 matches: colors(color, context: called),
                 modifierCandidates: args.first.map { isNamedColorExpression($0.expression) } == true ? modifiers.color(node) : [])
        }
        if ["Color", "UIColor", "NSColor", "CGColor"].contains(called), isNativeCall(node.calledExpression) {
            let recommendations = called == "Color" ? modifiers.enclosingModifier(for: node).map { modifiers.color($0) } ?? [] : []
            let hex = args.map { hexLiteral($0.expression, label: $0.label?.text ?? "") }.first { $0.recognized }
            if let hex {
                emit(.color, at: site, "Review a hard-coded hexadecimal color; choose an OUDS semantic color when appropriate.",
                     matches: colors(hex.rgba, context: outerColorContext(node)), modifierCandidates: recommendations)
            } else if numeric(["red", "srgbRed", "green", "blue", "white", "hue", "saturation", "brightness", "opacity", "alpha"]) {
                emit(.color, at: site, "Review a numeric color initializer; choose an OUDS semantic color when appropriate.",
                     matches: colors(called == "Color" ? rgbLiteral(args) : nil, context: outerColorContext(node)), modifierCandidates: recommendations)
            }
        }

        let fontConstructor = ["system", "custom", "systemFont", "boldSystemFont", "italicSystemFont"].contains(called) && mightBeModifier
        let explicitFont = ["Font", "UIFont", "NSFont"].contains(called) && isNativeCall(node.calledExpression)
        let fontSize = value("size") ?? value("ofSize")
        let weight = args.first { $0.label?.text == "weight" }.flatMap { fontWeight($0.expression) }
        if (fontConstructor || explicitFont),
           fontSize != nil || args.contains(where: { ["", "name"].contains($0.label?.text ?? "") &&
               (stringLiteral($0.expression) != nil || isFontStyle($0.expression)) }) ||
               weight != nil || args.contains(where: { $0.label?.text == "weight" && $0.expression.trimmedDescription == ".heavy" }) {
            var matches = tokens("fonts", prefixes: ["size"], value: fontSize)
            if let size = fontSize, let weight, includeCandidates {
                matches = ranker.composite(category: "fonts", fields: ["size": String(size), "weight": String(weight)])
            } else if fontSize == nil {
                matches = tokens("fonts", prefixes: ["weight"], value: weight)
            }
            let recommendations = ["system", "custom", "Font"].contains(called)
                ? modifiers.enclosingModifier(for: node).map { modifiers.font($0, matches: matches) } ?? [] : []
            emit(.typography, at: site, "Review a hard-coded font; use OUDS typography tokens or components.",
                 matches: matches, modifierCandidates: recommendations)
        }
        if called == "font", mightBeModifier, args.contains(where: { isFontStyle($0.expression) }) {
            emit(.typography, at: site, "Review a hard-coded font; use OUDS typography tokens or components.",
                 modifierCandidates: modifiers.font(node))
        }
        if called == "Weight", mightBeModifier, let base = member?.base, name(base) == "Font", numeric(["weight"]) {
            emit(.typography, at: site, "Review a hard-coded font weight or style.",
                 matches: tokens("fonts", prefixes: ["weight"], value: value("weight")))
        }
        if ["fontWeight", "bold", "italic"].contains(called), mightBeModifier,
           called != "fontWeight" || args.contains(where: { fontWeight($0.expression) != nil || $0.expression.trimmedDescription == ".heavy" }) {
            emit(.typography, at: site, "Review a hard-coded font weight or style.",
                 matches: tokens("fonts", prefixes: ["weight"], value: args.first.flatMap { fontWeight($0.expression) }))
        }
        if ["tracking", "kerning", "lineSpacing"].contains(called), mightBeModifier, numeric([""]) {
            emit(.typography, at: site, "Review hard-coded typographic spacing.",
                 matches: called == "lineSpacing" ? [] : tokens("fonts", prefixes: ["letterSpacing"], value: value("")))
        }
        if (called == "cornerRadius" && mightBeModifier && numeric([""])) ||
            (["RoundedRectangle", "UnevenRoundedRectangle"].contains(called) && isNativeCall(node.calledExpression) &&
                numeric(["cornerRadius", "topLeadingRadius", "bottomLeadingRadius", "bottomTrailingRadius", "topTrailingRadius"])) ||
            (called == "border" && mightBeModifier && numeric(["width"])) ||
            (["stroke", "strokeBorder", "StrokeStyle"].contains(called) && numeric(["lineWidth"])) {
            let isWidth = ["border", "stroke", "strokeBorder", "StrokeStyle"].contains(called)
            let input = value(called == "border" ? "width" : (isWidth ? "lineWidth" : (called == "RoundedRectangle" ? "cornerRadius" : "")))
            emit(.border, at: site, "Review a hard-coded border width or corner radius.",
                 matches: tokens("borders", prefixes: [isWidth ? "width" : "radius"], value: input), modifierCandidates: modifiers.border(node))
        }
        if called == "opacity", mightBeModifier, numeric([""]) {
            emit(.opacity, at: site, "Review a hard-coded opacity.",
                 matches: tokens("opacities", prefixes: [""], value: value("")))
        }
        if ["shadow", "drop", "inner"].contains(called), mightBeModifier,
           (called == "shadow" || outerColorContext(node) == "shadow"),
           numeric(["radius", "x", "y"]) || args.contains(where: { $0.label?.text == "color" && (isNamedColorExpression($0.expression) || colorLiteral($0.expression) != nil) }) {
            var matches: [TokenMatch] = []
            let x = args.contains { $0.label?.text == "x" } ? value("x") : 0
            let y = args.contains { $0.label?.text == "y" } ? value("y") : 0
            if includeCandidates, called != "inner", let radius = value("radius"), radius >= 0, let x, let y {
                var fields = ["blur": String(radius), "x": String(x), "y": String(y)]
                if let color = args.first(where: { $0.label?.text == "color" }).flatMap({ colorLiteral($0.expression) }) {
                    fields["color"] = color
                }
                matches = ranker.composite(category: "elevations", fields: fields)
            }
            emit(.elevation, at: site, "Review a hard-coded shadow; consider OUDS elevation tokens.",
                 matches: matches, modifierCandidates: modifiers.shadow(node))
        }
        if ["EdgeInsets", "UIEdgeInsets", "NSEdgeInsets"].contains(called), isNativeCall(node.calledExpression),
           numeric(["top", "leading", "left", "bottom", "trailing", "right"]) {
            emit(.spacing, at: site, "Review hard-coded spacing; use a semantic spacing token when appropriate.")
        }
        if called == "frame", mightBeModifier, numeric(["width", "height", "minWidth", "maxWidth", "idealWidth", "minHeight", "maxHeight", "idealHeight"]) {
            emit(.size, at: site, "Review a hard-coded size; choose an OUDS size or dimension token by semantic intent.")
        }
        if ["Grid", "GridItem", "LazyVGrid", "LazyHGrid"].contains(called), isNativeCall(node.calledExpression),
           numeric(["spacing", "horizontalSpacing", "verticalSpacing"]) {
            let horizontal = value("horizontalSpacing") ?? (called == "LazyHGrid" ? value("spacing") : nil)
            let vertical = value("verticalSpacing") ?? (called == "LazyVGrid" ? value("spacing") : nil)
            var matches: [TokenMatch] = []
            if vertical == nil, let horizontal {
                matches = tokens("spaces", prefixes: ["columnGap"], value: horizontal)
            } else if horizontal == nil, let vertical {
                matches = tokens("spaces", prefixes: ["rowGap"], value: vertical)
            }
            emit(.grid, at: site, "Review hard-coded grid spacing; consider the OUDS grid and spacing tokens.", matches: matches)
        }
        if called == "blur", mightBeModifier, numeric(["radius"]) {
            emit(.effect, at: site, "Review a hard-coded blur; consider OUDS effect tokens.",
                 matches: tokens("effects", prefixes: ["blur"], value: value("radius")))
        }
        if ["preferredColorScheme", "colorScheme"].contains(called), mightBeModifier,
           args.contains(where: { [".light", ".dark", "ColorScheme.light", "ColorScheme.dark"].contains($0.expression.trimmedDescription) }) {
            emit(.colorMode, at: site, "Review a fixed color scheme; consider the OUDS color-mode tokens.")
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

    override func visit(_ node: PatternBindingSyntax) -> SyntaxVisitorContinueKind {
        if let identifier = node.pattern.as(IdentifierPatternSyntax.self)?.identifier.text.lowercased(),
           identifier.contains("color") || identifier.contains("colour"),
           let value = node.initializer?.value,
           hexLiteral(value, label: identifier.contains("hex") ? "hex" : "").recognized {
            emit(.color, at: node, "Review a hard-coded hexadecimal color; choose an OUDS semantic color when appropriate.")
        }
        return .visitChildren
    }

    private func isDirectColorArgument(_ node: MemberAccessExprSyntax) -> Bool {
        guard let argument = node.parent?.as(LabeledExprSyntax.self),
              let call = argument.parent?.parent?.as(FunctionCallExprSyntax.self),
              let called = name(call.calledExpression) else { return false }
        return ["foregroundStyle", "foregroundColor", "background", "tint", "accentColor", "fill", "stroke", "strokeBorder", "border"].contains(called)
    }

    override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
        if node.base != nil, isBuiltinColor(ExprSyntax(node)),
           !isDirectColorArgument(node) {
            emit(.color, at: node, "Review a built-in SwiftUI color; choose an OUDS color by semantic intent.")
        }
        if let base = node.base, let type = name(base), registry.rawTokenTypes.contains(type) {
            emit(.rawToken, at: node, "Review direct raw-token usage; prefer a suitable theme semantic token when available.")
        }
        return .visitChildren
    }
}

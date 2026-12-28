// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation

/// Ranks only semantically eligible, resolved values in the reference themes.
struct TokenRanker {
    let registry: Registry
    let referenceTheme: String?

    private var themes: [String] {
        let supported = registry.tokenValues.referenceThemes
        guard let referenceTheme else { return [] }
        return supported.contains(referenceTheme) ? [referenceTheme] : []
    }

    func numeric(_ value: Double, category: String, prefixes: [String]) -> [TokenMatch] {
        guard value.isFinite, value >= 0 || (category == "fonts" && prefixes == ["letterSpacing"]) else { return [] }
        return rank(registry.tokenValues.numeric, source: value, names: eligible(category, prefixes: prefixes),
                    description: { String($0) }, distance: { abs($0 - $1) })
    }

    func color(_ value: String, prefixes: [String]) -> [TokenMatch] {
        guard Self.channels(value) != nil else { return [] }
        let names = Set(registry.tokens.filter { token in
            token.category == "colors" && token.type == "MultipleColorSemanticToken" &&
                prefixes.contains(where: { token.name.hasPrefix($0) })
        }.map(\.qualifiedName))
        return rank(registry.tokenValues.colors, source: value, names: names, description: { $0 }, distance: { lhs, rhs in
            guard let a = Self.channels(lhs), let b = Self.channels(rhs) else { return .infinity }
            return zip(a, b).reduce(0) { $0 + pow($1.0 - $1.1, 2) }.squareRoot()
        })
    }

    /// Compare known fields of composite elevation or typography tokens. Missing
    /// fields prevent an exact match, even if every supplied field agrees.
    func composite(category: String, fields: [String: String]) -> [TokenMatch] {
        guard !fields.isEmpty else { return [] }
        let required = category == "elevations" ? ["x", "y", "blur", "color"] : ["size", "weight", "lineHeight", "letterSpacing"]
        guard fields.keys.allSatisfy({ required.contains($0) }) else { return [] }
        return rank(registry.tokenValues.composites, source: fields, names: eligible(category, prefixes: [""]),
                    complete: required.allSatisfy { fields[$0] != nil },
                    description: { $0.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ", ") },
                    distance: { lhs, rhs in
                        var result = 0.0
                        for (key, value) in lhs.sorted(by: { $0.key < $1.key }) {
                            guard let target = rhs[key] else { return .infinity }
                            if key == "color" {
                                guard let a = Self.channels(value), let b = Self.channels(target) else { return .infinity }
                                result += zip(a, b).reduce(0) { $0 + pow($1.0 - $1.1, 2) }.squareRoot()
                            } else {
                                guard let a = Double(value), let b = Double(target) else { return .infinity }
                                result += abs(a - b) / (key == "weight" ? 100 : 1)
                            }
                        }
                        return result
                    })
    }

    private func eligible(_ category: String, prefixes: [String]) -> Set<String> {
        Set(registry.tokens.filter { token in
            token.category == category && prefixes.contains(where: { token.name.hasPrefix($0) }) &&
                !token.name.hasSuffix("Mobile") && !token.name.hasSuffix("Tablet")
        }.map(\.qualifiedName))
    }

    /// Prefer candidates close in every applicable context. Unknown themes,
    /// unsupported expressions never create guessed matches. Partial composite
    /// comparisons are explicitly approximate.
    private func rank<Value>(
        _ values: [String: [String: [String: Value]]], source: Value, names: Set<String>, complete: Bool = true,
        description: (Value) -> String, distance: (Value, Value) -> Double
    ) -> [TokenMatch] {
        guard !themes.isEmpty else { return [] }
        var scored: [(match: TokenMatch, worst: Double, average: Double)] = []
        for name in names {
            guard let reference = values[name], themes.allSatisfy({ reference[$0]?.isEmpty == false }) else { continue }
            var distances: [Double] = []
            var compared: [String: [String: String]] = [:]
            for theme in themes {
                guard let contexts = reference[theme] else { continue }
                compared[theme] = contexts.mapValues(description)
                distances += contexts.values.map { distance(source, $0) }
            }
            guard distances.allSatisfy(\.isFinite), let worst = distances.max() else { continue }
            let average = distances.reduce(0, +) / Double(distances.count)
            scored.append((TokenMatch(name: name, sourceValue: description(source),
                                      referenceValues: compared, exact: complete && worst < 0.000001), worst, average))
        }
        scored.sort { ($0.worst, $0.average, $0.match.name) < ($1.worst, $1.average, $1.match.name) }
        guard let best = scored.first else { return [] }
        // Return only equally relevant best candidates, never arbitrary category entries.
        return Array(scored.prefix {
            abs($0.worst - best.worst) < 0.000001 && abs($0.average - best.average) < 0.000001
        }.prefix(5).map { $0.match })
    }

    private static func channels(_ color: String) -> [Double]? {
        guard color.count == 9, color.first == "#", let rgba = UInt32(color.dropFirst(), radix: 16) else { return nil }
        return [24, 16, 8, 0].map { Double((rgba >> $0) & 255) / 255 }
    }
}

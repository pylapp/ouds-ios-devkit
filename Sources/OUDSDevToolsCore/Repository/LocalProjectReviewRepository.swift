// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation

/// Shared filesystem adapter for project-level analysis.
public struct LocalProjectReviewRepository: Sendable {
    public init() {}

    public func scan(root: URL, inputs: [URL] = [], configurationURL: URL? = nil, registryURL: URL? = nil) throws -> Report {
        let registry = try registryURL.map { try Registry.load(from: $0) } ?? Registry.bundled()
        let configuration = try configurationURL.map { try Configuration.load(from: $0) } ?? Configuration.loadIfPresent(in: root)
        return try ProjectScanner(registry: registry, configuration: configuration).scan(root: root, inputs: inputs)
    }
}

// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation

extension Registry {
    public static func load(from url: URL) throws -> Self {
        let catalog = try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
        guard catalog.schemaVersion == 4, !catalog.oudsVersion.isEmpty else {
            throw DevToolsError.invalidRegistry
        }
        return catalog
    }

    public static func bundled() throws -> Self {
        guard let url = Bundle.module.url(forResource: "registry-4.0.0", withExtension: "json") else {
            throw DevToolsError.missingRegistry
        }
        return try load(from: url)
    }
}

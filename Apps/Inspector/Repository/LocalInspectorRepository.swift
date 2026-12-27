// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation
import OUDSDevToolsCore
import OUDSInspectorDomain

struct LocalInspectorRepository: InspectorRepository {
    func scan(project: URL) async throws -> Report {
        try await Task.detached(priority: .userInitiated) {
            let access = project.startAccessingSecurityScopedResource()
            defer { if access { project.stopAccessingSecurityScopedResource() } }
            return try LocalProjectReviewRepository().scan(root: project)
        }.value
    }

    func export(_ report: Report, to destination: URL) throws {
        let access = destination.startAccessingSecurityScopedResource()
        defer { if access { destination.stopAccessingSecurityScopedResource() } }
        try report.jsonData().write(to: destination, options: .atomic)
    }
}

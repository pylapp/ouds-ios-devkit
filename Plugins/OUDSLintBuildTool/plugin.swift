// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation
import PackagePlugin

@main
struct OUDSLintBuildTool: BuildToolPlugin {
    func createBuildCommands(context: PluginContext, target: Target) async throws -> [Command] {
        guard let source = target as? SourceModuleTarget else { return [] }
        let files = source.sourceFiles(withSuffix: "swift").map(\.url)
        guard !files.isEmpty else { return [] }
        let tool = try context.tool(named: "OUDSLintCLI")
        let root = context.package.directoryURL
        let stamp = context.pluginWorkDirectoryURL.appendingPathComponent("ouds-lint.stamp")
        let dependencies = [root.appendingPathComponent(".ouds-devtools.json"), root.appendingPathComponent("Package.resolved")]
            .filter { FileManager.default.fileExists(atPath: $0.path) }
        return [.buildCommand(
            displayName: "Review OUDS adoption in \(target.name)",
            executable: tool.url,
            arguments: ["scan", "--root", root.path, "--format", "xcode", "--stamp", stamp.path, "--"] + files.map(\.path),
            inputFiles: files + dependencies,
            outputFiles: [stamp]
        )]
    }
}

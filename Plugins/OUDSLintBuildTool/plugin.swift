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
        guard !source.sourceFiles(withSuffix: "swift").isEmpty else { return [] }
        let tool = try context.tool(named: "OUDSLintCLI")
        let root = context.package.directoryURL
        // SwiftPM treats other declared file outputs as generated resources.
        // A comment-only Swift marker preserves incremental builds without a resource.
        let stamp = context.pluginWorkDirectoryURL.appendingPathComponent("ouds-lint.stamp.swift")
        return [.buildCommand(
            displayName: "Review OUDS adoption in \(root.lastPathComponent)",
            executable: tool.url,
            arguments: ["scan", root.path, "--format", "xcode", "--stamp", stamp.path],
            inputFiles: try projectInputs(in: root),
            outputFiles: [stamp]
        )]
    }

    /// Declare conservative build dependencies across the package, not just
    /// the attached target. The scanner owns the actual scan exclusions.
    private func projectInputs(in root: URL) throws -> [URL] {
        let keys: [URLResourceKey] = [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey]
        let dependencyDirectories: Set<String> = ["DerivedData", "Pods", "Carthage", "SourcePackages"]
        var inputs = [root.appendingPathComponent(".ouds-devtools.json")]
            .filter { FileManager.default.fileExists(atPath: $0.path) }
        guard let walker = FileManager.default.enumerator(at: root, includingPropertiesForKeys: keys,
                                                         options: [.skipsHiddenFiles]) else { return inputs }
        for case let url as URL in walker {
            let info = try url.resourceValues(forKeys: Set(keys))
            if info.isSymbolicLink == true || (info.isDirectory == true && dependencyDirectories.contains(url.lastPathComponent)) {
                walker.skipDescendants()
            } else if info.isRegularFile == true, url.pathExtension == "swift" || url.lastPathComponent == "Package.resolved" {
                inputs.append(url)
            }
        }
        return inputs.sorted { $0.path < $1.path }
    }
}

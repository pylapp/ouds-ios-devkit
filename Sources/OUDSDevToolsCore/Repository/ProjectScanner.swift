// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation

/// Scans on-disk Swift files without traversing symbolic links or dependencies.
public struct ProjectScanner: Sendable {
    public static let defaultExcludedDirectories: Set<String> = [
        ".git", ".build", ".swiftpm", "DerivedData", "Pods", "Carthage", "SourcePackages", "Generated"
    ]

    public let registry: Registry
    public let configuration: Configuration

    public init(registry: Registry, configuration: Configuration = .init()) {
        self.registry = registry
        self.configuration = configuration
    }

    /// Scan a directory or explicit files, with paths relative to root.
    public func scan(root: URL, inputs: [URL] = []) throws -> Report {
        let root = root.standardizedFileURL
        let paths = try collectFiles(inputs.isEmpty ? [root] : inputs)
        let versions = try detectVersions(root: root)
        let status: VersionStatus = versions.isEmpty ? .unknown :
            (versions == [registry.oudsVersion] ? .compatible : .mismatch)
        let sources = try paths.map { url in
            (path: relativePath(url, to: root), source: try String(contentsOf: url, encoding: .utf8))
        }
        let detector = ThemeDetector(knownThemes: Set(registry.themes.map(\.name)))
        var evidence = ThemeEvidence()
        for file in sources {
            evidence.merge(detector.detect(source: file.source))
        }
        let referenceTheme = status == .compatible
            ? evidence.referenceTheme(explicit: configuration.oudsTheme, supported: registry.tokenValues.referenceThemes)
            : nil
        let analyzer = Analyzer(registry: registry, referenceTheme: referenceTheme)
        var findings: [Finding] = []
        for file in sources {
            findings.append(contentsOf: analyzer.analyze(source: file.source, path: file.path,
                                                        includeCandidates: status == .compatible))
        }
        findings.sort {
            ($0.path, $0.line, $0.column, $0.rule.rawValue) < ($1.path, $1.line, $1.column, $1.rule.rawValue)
        }
        return Report(schemaVersion: 2, registryVersion: registry.oudsVersion,
                      detectedOUDSVersions: versions, versionStatus: status,
                      filesScanned: paths.count, findings: findings,
                      referenceTheme: referenceTheme, detectedOUDSThemes: evidence.names.sorted())
    }

    private func relativePath(_ url: URL, to root: URL) -> String {
        let prefix = root.path == "/" ? "/" : root.path + "/"
        return url.path.hasPrefix(prefix) ? String(url.path.dropFirst(prefix.count)) : url.path
    }

    private var excluded: Set<String> {
        Self.defaultExcludedDirectories.union(configuration.excludedDirectories)
    }

    private func collectFiles(_ inputs: [URL]) throws -> [URL] {
        let manager = FileManager.default
        let keys: [URLResourceKey] = [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey]
        var files = Set<URL>()
        for input in inputs {
            let input = input.standardizedFileURL
            let values = try input.resourceValues(forKeys: Set(keys))
            if values.isSymbolicLink == true { continue }
            if values.isRegularFile == true, input.pathExtension == "swift" {
                files.insert(input)
            } else if values.isDirectory == true {
                var traversalError: Error?
                guard let walker = manager.enumerator(at: input, includingPropertiesForKeys: keys,
                                                      options: [.skipsHiddenFiles], errorHandler: { _, error in
                    traversalError = error
                    return false
                }) else { throw DevToolsError.invalidPath(input.path) }
                for case let url as URL in walker {
                    let info = try url.resourceValues(forKeys: Set(keys))
                    if info.isSymbolicLink == true || (info.isDirectory == true && excluded.contains(url.lastPathComponent)) {
                        walker.skipDescendants()
                    } else if info.isRegularFile == true, url.pathExtension == "swift" {
                        files.insert(url.standardizedFileURL)
                    }
                }
                if let traversalError { throw traversalError }
            } else {
                throw DevToolsError.invalidPath(input.path)
            }
        }
        return files.sorted { $0.path < $1.path }
    }

    /// Recognizes root SwiftPM and ordinary Xcode workspace Package.resolved locations.
    private func detectVersions(root: URL) throws -> [String] {
        let manager = FileManager.default
        var resolved = [root.appendingPathComponent("Package.resolved")]
        if let children = try? manager.contentsOfDirectory(at: root, includingPropertiesForKeys: [.isSymbolicLinkKey]) {
            for item in children where (try? item.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink) != true {
                switch item.pathExtension {
                case "xcodeproj":
                    resolved.append(item.appendingPathComponent("project.xcworkspace/xcshareddata/swiftpm/Package.resolved"))
                case "xcworkspace":
                    resolved.append(item.appendingPathComponent("xcshareddata/swiftpm/Package.resolved"))
                default: break
                }
            }
        }
        var versions = Set<String>()
        for file in resolved where manager.fileExists(atPath: file.path) {
            let data = try Data(contentsOf: file)
            guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { continue }
            let old = object["object"] as? [String: Any]
            let pins = (object["pins"] ?? old?["pins"]) as? [[String: Any]] ?? []
            for pin in pins {
                let identity = (pin["identity"] ?? pin["package"]) as? String ?? ""
                let location = (pin["location"] ?? pin["repositoryURL"]) as? String ?? ""
                let normalized = location.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "/"))
                guard identity.lowercased() == "ouds-ios" ||
                    normalized.hasSuffix("/orange-opensource/ouds-ios") ||
                    normalized.hasSuffix("/orange-opensource/ouds-ios.git") else { continue }
                if let state = pin["state"] as? [String: Any] {
                    if let version = state["version"] as? String { versions.insert(version) }
                    else { versions.insert("unversioned") }
                }
            }
        }
        if let explicit = configuration.oudsVersion { versions.insert(explicit) }
        return versions.sorted()
    }
}

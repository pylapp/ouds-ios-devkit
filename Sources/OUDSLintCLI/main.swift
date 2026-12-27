// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation
import OUDSDevToolsCore
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

private enum OutputFormat: String { case text, json, xcode }

private struct Options {
    var inputs: [String] = []
    var root: String?
    var format = OutputFormat.text
    var config: String?
    var registry: String?
    var strict = false
    var stamp: String?

    enum ParseError: LocalizedError {
        case message(String)
        var errorDescription: String? {
            if case let .message(value) = self { return value }
            return nil
        }
    }

    init(_ arguments: [String]) throws {
        var index = 0
        while index < arguments.count {
            let argument = arguments[index]
            func value() throws -> String {
                guard index + 1 < arguments.count else { throw ParseError.message("Missing value for \(argument)") }
                index += 1
                return arguments[index]
            }
            switch argument {
            case "--root": root = try value()
            case "--format":
                guard let output = OutputFormat(rawValue: try value()) else {
                    throw ParseError.message("Expected text, json or xcode output format")
                }
                format = output
            case "--config": config = try value()
            case "--registry": registry = try value()
            case "--strict": strict = true
            case "--stamp": stamp = try value()
            case "--":
                inputs += arguments.dropFirst(index + 1)
                return
            default:
                guard !argument.hasPrefix("-") else { throw ParseError.message("Unknown option: \(argument)") }
                inputs.append(argument)
            }
            index += 1
        }
    }
}

private let help = """
Usage:
  ouds-lint scan [PATH ...] [--root DIRECTORY] [--format text|json|xcode]
                           [--strict] [--config FILE] [--registry FILE]
  ouds-lint rules
  ouds-lint registry

Paths default to the project root. A single directory is inferred as the root.
With --root, relative finding paths and
Package.resolved detection are anchored there; explicit paths resolve from
the current working directory. --strict fails on warnings as well as errors.
Exit codes: 0 success, 1 policy findings, 2 usage or operational failure.
"""
private func stderr(_ text: String) {
    FileHandle.standardError.write(Data((text + "\n").utf8))
}

private func run() throws -> Int32 {
    let args = Array(CommandLine.arguments.dropFirst())
    if args.isEmpty || ["--help", "-h", "help"].contains(args[0]) {
        print(help)
        return 0
    }
    switch args[0] {
    case "rules":
        Rule.allCases.forEach { print($0.rawValue) }
        return 0
    case "registry":
        let catalog = try Registry.bundled()
        print("OUDS \(catalog.oudsVersion) — \(catalog.components.count) components, \(catalog.tokens.count) semantic token declarations, \(catalog.themes.count) themes")
        return 0
    case "scan":
        if args.dropFirst().contains("--help") {
            print(help)
            return 0
        }
        let options = try Options(Array(args.dropFirst()))
        let inferredRoot: String? = options.inputs.count == 1 ? options.inputs.first.flatMap { path in
            var directory: ObjCBool = false
            return FileManager.default.fileExists(atPath: path, isDirectory: &directory) && directory.boolValue ? path : nil
        } : nil
        let root = URL(fileURLWithPath: options.root ?? inferredRoot ?? FileManager.default.currentDirectoryPath,
                       isDirectory: true).standardizedFileURL
        let registry = try options.registry.map { try Registry.load(from: URL(fileURLWithPath: $0)) } ?? Registry.bundled()
        let config = try options.config.map { try Configuration.load(from: URL(fileURLWithPath: $0)) } ?? Configuration.loadIfPresent(in: root)
        let report = try ProjectScanner(registry: registry, configuration: config).scan(
            root: root, inputs: options.inputs.map { URL(fileURLWithPath: $0) }
        )
        switch options.format {
        case .json:
            FileHandle.standardOutput.write(try report.jsonData())
            FileHandle.standardOutput.write(Data("\n".utf8))
        case .text, .xcode:
            for finding in report.findings {
                let path = options.format == .xcode
                    ? URL(fileURLWithPath: finding.path, relativeTo: root).standardizedFileURL.path
                    : finding.path
                print("\(path):\(finding.line):\(finding.column): \(finding.severity.rawValue): [\(finding.rule.rawValue)] \(finding.message)")
                if options.format == .text && !finding.candidates.isEmpty {
                    print("  Review candidates: \(finding.candidates.joined(separator: ", "))")
                }
            }
            if report.versionStatus != .compatible {
                stderr("OUDS registry \(report.registryVersion); project compatibility \(report.versionStatus.rawValue). API candidates omitted.")
            }
            if options.format == .text {
                print("\(report.filesScanned) Swift files scanned; \(report.warningCount) warnings, \(report.errorCount) errors.")
            }
        }
        let policyFailure = report.errorCount > 0 || (options.strict && report.warningCount > 0)
        if let path = options.stamp, !policyFailure {
            let url = URL(fileURLWithPath: path)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data("OUDS lint completed\n".utf8).write(to: url, options: .atomic)
        }
        return policyFailure ? 1 : 0
    default:
        throw Options.ParseError.message("Unknown command: \(args[0])")
    }
}

do { exit(try run()) }
catch {
    stderr("ouds-lint: \(error.localizedDescription)")
    exit(2)
}

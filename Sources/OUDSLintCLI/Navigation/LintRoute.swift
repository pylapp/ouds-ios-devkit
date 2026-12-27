// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation

enum OutputFormat: String { case text, json, xcode }

struct LintScanOptions {
    var request = LintScanRequest()
    var format = OutputFormat.text
    var strict = false
    var stamp: String?
}

enum LintRoute {
    case help
    case rules
    case registry
    case scan(LintScanOptions)
}

enum LintCommandError: LocalizedError {
    case message(String)

    var errorDescription: String? {
        if case let .message(value) = self { return value }
        return nil
    }
}

struct LintCommandParser {
    func parse(_ arguments: [String]) throws -> LintRoute {
        guard let command = arguments.first else { return .help }
        switch command {
        case "--help", "-h", "help": return .help
        case "rules": return .rules
        case "registry": return .registry
        case "scan":
            if arguments.dropFirst().contains("--help") { return .help }
            return .scan(try scanOptions(Array(arguments.dropFirst())))
        default:
            throw LintCommandError.message("Unknown command: \(command)")
        }
    }

    private func scanOptions(_ arguments: [String]) throws -> LintScanOptions {
        var options = LintScanOptions()
        var index = 0
        while index < arguments.count {
            let argument = arguments[index]
            func value() throws -> String {
                guard index + 1 < arguments.count else { throw LintCommandError.message("Missing value for \(argument)") }
                index += 1
                return arguments[index]
            }
            switch argument {
            case "--root": options.request.root = try value()
            case "--format":
                guard let output = OutputFormat(rawValue: try value()) else {
                    throw LintCommandError.message("Expected text, json or xcode output format")
                }
                options.format = output
            case "--config": options.request.configuration = try value()
            case "--registry": options.request.registry = try value()
            case "--strict": options.strict = true
            case "--stamp": options.stamp = try value()
            case "--":
                options.request.inputs += arguments.dropFirst(index + 1)
                return options
            default:
                guard !argument.hasPrefix("-") else { throw LintCommandError.message("Unknown option: \(argument)") }
                options.request.inputs.append(argument)
            }
            index += 1
        }
        return options
    }
}

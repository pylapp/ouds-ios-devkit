// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Foundation

enum OutputFormat: String { case text, json, xcode }

struct LintScanOptions {
    var request = LintScanRequest()
    var format = OutputFormat.text
    var stamp: String?
}

enum LintRoute {
    case help
    case registry
    case scan(LintScanOptions)
}

enum LintCommandError: Error {
    case unknownCommand(String)
    case missingValue(String)
    case invalidFormat
    case multipleDirectories
    case unknownOption(String)
}

struct LintCommandParser {
    func parse(_ arguments: [String]) throws -> LintRoute {
        guard let command = arguments.first else { return .help }
        switch command {
        case "--help", "-h", "help": return .help
        case "registry": return .registry
        case "scan":
            if arguments.dropFirst().contains("--help") { return .help }
            return .scan(try scanOptions(Array(arguments.dropFirst())))
        default:
            throw LintCommandError.unknownCommand(command)
        }
    }

    private func scanOptions(_ arguments: [String]) throws -> LintScanOptions {
        var options = LintScanOptions()
        var index = 0
        while index < arguments.count {
            let argument = arguments[index]
            func value() throws -> String {
                guard index + 1 < arguments.count else { throw LintCommandError.missingValue(argument) }
                index += 1
                return arguments[index]
            }
            switch argument {
            case "--format":
                guard let output = OutputFormat(rawValue: try value()) else {
                    throw LintCommandError.invalidFormat
                }
                options.format = output
            case "--config": options.request.configuration = try value()
            case "--registry": options.request.registry = try value()
            case "--stamp": options.stamp = try value()
            case "--":
                let paths = arguments.dropFirst(index + 1)
                guard paths.count <= (options.request.directory == nil ? 1 : 0) else {
                    throw LintCommandError.multipleDirectories
                }
                if let path = paths.first { options.request.directory = path }
                return options
            default:
                guard !argument.hasPrefix("-") else { throw LintCommandError.unknownOption(argument) }
                guard options.request.directory == nil else { throw LintCommandError.multipleDirectories }
                options.request.directory = argument
            }
            index += 1
        }
        return options
    }
}

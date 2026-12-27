// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

struct LintRouter {
    let parser: LintCommandParser
    let useCases: LintUseCases
    let presenter: LintPresenter

    func run(arguments: [String]) -> Int32 {
        do {
            switch try parser.parse(arguments) {
            case .help:
                presenter.showHelp()
            case .rules:
                presenter.showRules(useCases.rules())
            case .registry:
                presenter.showRegistry(try useCases.registry())
            case .scan(let options):
                let result = try useCases.scan(options.request, strict: options.strict)
                try presenter.showReview(result.review, format: options.format)
                try useCases.complete(result, stamp: options.stamp)
                return result.exitCode
            }
            return 0
        } catch {
            presenter.showError(error)
            return 2
        }
    }
}

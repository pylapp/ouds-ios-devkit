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
                let review = try useCases.scan(options.request)
                try presenter.showReview(review, format: options.format)
                try useCases.complete(stamp: options.stamp)
            }
            return 0
        } catch {
            presenter.showError(error)
            return 2
        }
    }
}

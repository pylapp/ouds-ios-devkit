// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import Darwin

@main
struct LintMain {
    static func main() {
        let router = LintRouter(
            parser: LintCommandParser(),
            useCases: LintUseCases(repository: FileLintRepository()),
            presenter: LintPresenter(console: StandardLintConsole())
        )
        exit(router.run(arguments: Array(CommandLine.arguments.dropFirst())))
    }
}

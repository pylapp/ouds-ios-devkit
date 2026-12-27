// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import OUDSAssistDomain

struct EditorRouter {
    let useCase: SelectFindingsUseCase
    let presenter: any EditorBufferPresenting

    func handle(_ route: EditorRoute) throws {
        switch route {
        case .selectFindings:
            let selections = try useCase.selections(in: presenter.snapshot())
            presenter.apply(selections)
        }
    }
}

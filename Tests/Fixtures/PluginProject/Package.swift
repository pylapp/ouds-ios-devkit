// swift-tools-version: 6.0
// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import PackageDescription

let package = Package(
    name: "OUDSPluginFixture",
    dependencies: [.package(name: "OUDSDevTools", path: "../../..")],
    targets: [
        .executableTarget(
            name: "Fixture",
            plugins: [.plugin(name: "OUDSLintBuildTool", package: "OUDSDevTools")]
        )
    ]
)

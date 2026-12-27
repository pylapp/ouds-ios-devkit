// swift-tools-version: 6.0
// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import PackageDescription

let package = Package(
    name: "OUDSAppleFixture",
    platforms: [.macOS(.v13)],
    products: [.library(name: "AppleFeature", targets: ["AppleFeature"])],
    dependencies: [.package(name: "OUDSDevTools", path: "../../..")],
    targets: [
        .target(
            name: "AppleFeature",
            plugins: [.plugin(name: "OUDSLintBuildTool", package: "OUDSDevTools")]
        )
    ]
)

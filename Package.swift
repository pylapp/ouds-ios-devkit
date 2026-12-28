// swift-tools-version: 6.0
// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

import PackageDescription

let package = Package(
    name: "OUDSDevTools",
    platforms: [.iOS(.v15), .macOS(.v13), .visionOS(.v1), .watchOS(.v11), .tvOS(.v16)],
    products: [
        .library(name: "OUDSDevToolsCore", targets: ["OUDSDevToolsCore"]),
        .library(name: "OUDSInspectorDomain", targets: ["OUDSInspectorDomain"]),
        .library(name: "OUDSAssistDomain", targets: ["OUDSAssistDomain"]),
        .executable(name: "ouds-lint", targets: ["OUDSLintCLI"]),
        .plugin(name: "OUDSLintCommand", targets: ["OUDSLintCommand"]),
        .plugin(name: "OUDSLintBuildTool", targets: ["OUDSLintBuildTool"])
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-syntax.git", exact: "600.0.1")
    ],
    targets: [
        .target(
            name: "OUDSDevToolsCore",
            dependencies: [
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftParser", package: "swift-syntax")
            ],
            resources: [.process("Resources/registry-4.0.0.json"), .copy("Resources/Localization")]
        ),
        .target(name: "OUDSInspectorDomain", dependencies: ["OUDSDevToolsCore"], path: "Apps/Inspector/Domain"),
        .target(name: "OUDSAssistDomain", dependencies: ["OUDSDevToolsCore"], path: "Apps/EditorExtension/Domain"),
        .executableTarget(
            name: "OUDSLintCLI",
            dependencies: ["OUDSDevToolsCore"],
            exclude: ["README.md"],
            resources: [.copy("Resources/Localization")]
        ),
        .plugin(name: "OUDSLintCommand", capability: .command(
            intent: .custom(verb: "ouds-lint", description: "Review OUDS adoption in this package"),
            permissions: []
        ), dependencies: ["OUDSLintCLI"]),
        .plugin(name: "OUDSLintBuildTool", capability: .buildTool(), dependencies: ["OUDSLintCLI"]),
        .testTarget(name: "OUDSDevToolsCoreTests", dependencies: ["OUDSDevToolsCore"]),
        .testTarget(name: "OUDSLintCLITests", dependencies: ["OUDSLintCLI", "OUDSDevToolsCore"]),
        .testTarget(name: "OUDSInspectorDomainTests", dependencies: ["OUDSInspectorDomain", "OUDSDevToolsCore"]),
        .testTarget(name: "OUDSAssistDomainTests", dependencies: ["OUDSAssistDomain", "OUDSDevToolsCore"])
    ],
    swiftLanguageModes: [.v5]
)

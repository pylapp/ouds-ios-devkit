// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "OUDSDevTools",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "OUDSDevToolsCore", targets: ["OUDSDevToolsCore"])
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
            resources: [.process("Resources")]
        ),
        .testTarget(name: "OUDSDevToolsCoreTests", dependencies: ["OUDSDevToolsCore"])
    ],
    swiftLanguageModes: [.v5]
)

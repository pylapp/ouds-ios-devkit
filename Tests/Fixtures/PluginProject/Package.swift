// swift-tools-version: 6.0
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

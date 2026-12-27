# Usage

## CLI

From the repository, build the executable:

```sh
swift build -c release
.build/release/ouds-lint scan /path/to/ios-project --root /path/to/ios-project
.build/release/ouds-lint scan --root /path/to/ios-project --format json > report.json
.build/release/ouds-lint scan --root /path/to/ios-project --strict
.build/release/ouds-lint rules
.build/release/ouds-lint registry
```

Exit status 0 means no errors (warnings are allowed by default); 1 means policy
findings; 2 means a usage, configuration or operational failure. With
`--strict`, warnings also produce exit 1. Reports are local; no score is computed.

## Swift Package Manager integrations

Until a release is tagged, use a local checkout or a pinned commit. Example
dependency for a package that uses the tools:

```swift
.package(path: "../ouds-ios-devtools")
```

Attach the build-tool plugin to a Swift target:

```swift
.target(
    name: "MyFeature",
    plugins: [.plugin(name: "OUDSLintBuildTool", package: "ouds-ios-devtools")]
)
```

The build tool inspects **only the attached target's Swift source files**.
Build diagnostics are formatted as file/line/column and the task writes a small
stamp in its plugin work directory. The command plugin scans its package directory
on demand:

```sh
swift package plugin ouds-lint --strict
```

For app-wide analysis of an Xcode project, use the CLI or Inspector instead.
Build plugin execution, permissions and incremental invalidation must be
validated on supported SwiftPM and Xcode versions.

## macOS app and Xcode extension

See [macOS development](macOS.md). The extension is embedded in the companion
application; there is no separate runtime package to install.

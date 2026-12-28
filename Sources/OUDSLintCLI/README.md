# OUDS Lint

Review Swift projects from the terminal or CI for hard-coded design values,
raw tokens and native controls with possible OUDS alternatives.

## 🚀 Setup

Use macOS with Swift 6.0 or newer. From a repository checkout, run the CLI
directly or build it with `swift build -c release` and use
`.build/release/ouds-lint`.

## 🛠️ Usage

### Command line

```sh
swift run ouds-lint scan /path/to/your/project
swift run ouds-lint scan --root /path/to/your/project --format json > report.json
swift run ouds-lint rules
```

All rules are active and non-blocking. Exit status `0` means a successful
scan; `2` means a usage or operational failure.

### SwiftPM plugins

Until a release is tagged, add the local package to the consuming manifest:

```swift
.package(path: "../ouds-ios-devtools")
```

Run the command plugin from the consuming package's root:

```sh
swift package plugin ouds-lint
```

For build-time review, attach the build-tool plugin to a Swift target:

```swift
.target(
    name: "MyFeature",
    plugins: [.plugin(name: "OUDSLintBuildTool", package: "ouds-ios-devtools")]
)
```

## 📚 Documentation

[Usage and plugin details](../../Documentation/Usage.md) ·
[Rules and configuration](../../Documentation/Rules.md) ·
[Registry](../../Documentation/Registry.md) ·
[Architecture](../../Documentation/Architecture.md)

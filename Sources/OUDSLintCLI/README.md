# OUDS Lint

Review Swift projects from the terminal or CI for hard-coded design values,
raw tokens and native controls with possible OUDS alternatives.

## 🚀 Installation

Use macOS with Swift 6.0 or newer. Until a release is tagged, build from source:

```sh
git clone https://github.com/pylapp/ouds-ios-devtools.git
cd ouds-ios-devtools
swift build -c release
```

Run the executable at `.build/release/ouds-lint`, or use `swift run ouds-lint`
from this checkout.

## 🛠️ Usage

### Command line

```sh
swift run ouds-lint scan /path/to/your/project
swift run ouds-lint scan /path/to/your/project --format json > report.json
```

![OUDS Lint advisory diagnostics from macOS CI](../../Documentation/Images/lint-output.png)

*Actual command-plugin output from the [macOS CI fixture](https://github.com/pylapp/ouds-ios-devtools/actions/runs/52161356698), rendered for readability (excerpt).*

The scanner reviews one directory recursively, defaulting to the current directory.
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

For build-time review of the entire package, attach the build-tool plugin to one Swift target:

```swift
.target(
    name: "MyFeature",
    plugins: [.plugin(name: "OUDSLintBuildTool", package: "ouds-ios-devtools")]
)
```

## 🌐 Languages

Human-readable output (help, messages, errors and findings) supports English and
French. The CLI uses the message locale (`LC_ALL`, `LC_MESSAGES`, then `LANG`) or
the macOS language preference:

```sh
LC_ALL=fr_FR.UTF-8 swift run ouds-lint scan /path/to/your/project
LC_ALL=en_US.UTF-8 swift run ouds-lint --help
```

Commands, rule IDs, paths, Xcode diagnostic severity keywords and JSON output
remain stable. System-provided error messages follow the system's localization.

## 📚 Documentation

[Usage and plugin details](../../Documentation/Usage.md) ·
[Rules and configuration](../../Documentation/Rules.md) ·
[Registry](../../Documentation/Registry.md) ·
[Architecture](../../Documentation/Architecture.md) · [MIT license](../../LICENSE)

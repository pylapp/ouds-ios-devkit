# OUDS Lint

Review Swift projects from the terminal or CI for hard-coded design values,
raw tokens and native controls with possible OUDS alternatives.

## 🚀 Swift Package Manager

Requires macOS and Swift 6.0 or newer. Add OUDS Lint 4.0.0 to the
`dependencies` array of your `Package.swift`:

```swift
.package(url: "https://github.com/pylapp/ouds-ios-devkit.git", exact: "4.0.0")
```

From the package directory, run:

```sh
swift package plugin ouds-lint
```

SwiftPM resolves the dependency and builds the linter. The scan
reviews the entire package directory; no local clone or configuration is required.

![OUDS Lint advisory diagnostics from macOS CI](../../Documentation/Images/lint-output.png)

*Actual command-plugin output from the [macOS CI fixture](https://github.com/pylapp/ouds-ios-devkit/actions/runs/52161356698), rendered for readability (excerpt).*

### Optional: build-time review

Add the build-tool plugin to one existing Swift target in `Package.swift`:

```swift
.target(
    name: "MyFeature",
    plugins: [.plugin(name: "OUDSLintBuildTool", package: "ouds-ios-devkit")]
)
```

The same package-wide scan runs during the build.

## 🛠️ Standalone CLI

For projects without a Swift package manifest, download `OUDSLint-4.0.0.zip` from
the [4.0.0 release](https://github.com/pylapp/ouds-ios-devkit/releases/tag/4.0.0).
Extract it and keep the executable alongside its resource bundles. From that
directory, run:

```sh
./ouds-lint scan /path/to/your/project
```

The scan recursively reviews one directory (the current directory by default).
All rules are active and non-blocking. Exit status `0` means a successful
scan; `2` means a usage or operational failure.

To export a report for CI or automation, optionally add `--format json`:

```sh
./ouds-lint scan /path/to/your/project --format json > report.json
```

## 🌐 Languages

Human-readable output (help, messages, errors and findings) supports English and
French. The CLI uses the message locale (`LC_ALL`, `LC_MESSAGES`, then `LANG`) or
the macOS language preference:

```sh
LC_ALL=fr_FR.UTF-8 swift package plugin ouds-lint
LC_ALL=en_US.UTF-8 swift package plugin ouds-lint
```

Commands, rule IDs, paths, Xcode diagnostic severity keywords and JSON output
remain stable. System-provided error messages follow the system's localization.

## 📚 Documentation

[Usage and plugin details](../../Documentation/Usage.md) ·
[Rules and configuration](../../Documentation/Rules.md) ·
[Registry](../../Documentation/Registry.md) ·
[Architecture](../../Documentation/Architecture.md) · [MIT license](../../LICENSE)

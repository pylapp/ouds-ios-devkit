<p align="center">
  <img src="https://raw.githubusercontent.com/Orange-OpenSource/ouds-ios/4.0.0/images/logo-OUDS.png" alt="Logo of Orange Unified Design System" height="150" />
</p>

<h1 align="center">OUDS iOS DevTools</h1>

<p align="center">
  Developer tools for Orange Unified Design System on Apple platforms
  <br>
  Review design-system adoption from your terminal, Xcode or macOS app.
  <br>
  <a href="https://github.com/pylapp/ouds-ios-devtools/issues">Issues and feature requests</a>
  ·
  <a href="https://github.com/Orange-OpenSource/ouds-ios">OUDS iOS</a>
  ·
  <a href="https://unified-design-system.orange.com/">Design system</a>
</p>

<p align="center">
  <a href="https://github.com/pylapp/ouds-ios-devtools/actions/workflows/tests.yml"><img src="https://github.com/pylapp/ouds-ios-devtools/actions/workflows/tests.yml/badge.svg?branch=main" alt="Tests status" /></a>
  <a href="https://github.com/pylapp/ouds-ios-devtools/actions/workflows/lint.yml"><img src="https://github.com/pylapp/ouds-ios-devtools/actions/workflows/lint.yml/badge.svg?branch=main" alt="Lint status" /></a>
  <a href="https://github.com/pylapp/ouds-ios-devtools/actions/workflows/format.yml"><img src="https://github.com/pylapp/ouds-ios-devtools/actions/workflows/format.yml/badge.svg?branch=main" alt="Format status" /></a>
  <a href="https://github.com/pylapp/ouds-ios-devtools/actions/workflows/dead-code.yml"><img src="https://github.com/pylapp/ouds-ios-devtools/actions/workflows/dead-code.yml/badge.svg?branch=main" alt="Dead code status" /></a>
  <a href="https://github.com/pylapp/ouds-ios-devtools/actions/workflows/swiftpolyglot.yml"><img src="https://github.com/pylapp/ouds-ios-devtools/actions/workflows/swiftpolyglot.yml/badge.svg?branch=main" alt="Localizations status" /></a>
  <a href="https://github.com/pylapp/ouds-ios-devtools/actions/workflows/sbom.yml"><img src="https://github.com/pylapp/ouds-ios-devtools/actions/workflows/sbom.yml/badge.svg?branch=main" alt="SBOM status" /></a>
</p>

## ⚙️ Status

Early development, not an official Orange release. No release published yet.
See the [roadmap](ROADMAP.md).

## 📦 Content

| Tool | Purpose |
| --- | --- |
| [OUDS Lint](Sources/OUDSLintCLI/README.md) | Swift package, CLI and SwiftPM plugins for project analysis and CI. |
| [OUDS Assist](Apps/EditorExtension/README.md) | Xcode extension for reviewing the active Swift file, with its own containing app. |
| [OUDS Inspector](Apps/Inspector/README.md) | Native macOS dashboard using the OUDS Orange theme. |

The three tools are independent and share a local analysis engine and OUDS 4.0.0
registry. All rules are active; findings are non-blocking review suggestions.

## 🚀 Quick start

From a repository checkout:

```sh
swift run ouds-lint scan /path/to/your/project
```

Lint requires macOS and Swift 6.0+. Assist and Inspector target macOS 13+ and
build with Xcode 26.4+ (Swift 6.3) on a supported Mac. The shared package uses
[OUDS iOS 4.0.0 deployment minima](Documentation/macOS.md#requirements).

See each tool's README for setup and usage.

## 📚 Documentation

[Architecture](Documentation/Architecture.md) · [Rules](Documentation/Rules.md) ·
[Registry](Documentation/Registry.md) · [Usage](Documentation/Usage.md) ·
[macOS distribution](Documentation/macOS.md)

## 🤝 Contributing

Enable the [versioned Git hooks](Documentation/Quality.md#git-hooks) after cloning:

```sh
git config --local core.hooksPath .git-hooks
```

See the [quality guide](Documentation/Quality.md) for individual Fastlane lanes,
tests, lint, formatting, localizations, dead code and SBOM. Each check has an independent
GitHub Actions workflow running exclusively on macOS.

## 🔒 Data and privacy

The Orange Unified Design System DevTools are a set of developer tools that
allow developers to review OUDS adoption in their applications. As such:

- these tools do not collect, transmit or store personal data for their own purposes;
- these tools analyze source code locally and do not upload or modify it;
- no device permission is required beyond access to the selected source files
  and enabling the Xcode extension when using OUDS Assist.

Source files and exported reports can themselves contain personal data;
they remain under the developer's control.

## ⚖️ Copyright and license

Code licensed under the [MIT License](LICENSE).
The OUDS logo and design system come from [OUDS iOS](https://github.com/Orange-OpenSource/ouds-ios); see its [NOTICE](https://github.com/Orange-OpenSource/ouds-ios/blob/main/NOTICE.txt) for assets.

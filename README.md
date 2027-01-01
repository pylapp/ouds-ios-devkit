<p align="center">
  <img src="https://raw.githubusercontent.com/Orange-OpenSource/ouds-ios/4.0.0/images/logo-OUDS.png" alt="Logo of Orange Unified Design System" height="150" />
</p>

<h1 align="center">OUDS iOS DevTools</h1>

<p align="center">
  Developer tools for Orange Unified Design System on Apple platforms
  <br>
  Review design-system adoption from your terminal, Xcode or macOS app.
  <br>
  <a href="https://github.com/pylapp/ouds-ios-devkit/issues">Issues and feature requests</a>
  ·
  <a href="https://github.com/Orange-OpenSource/ouds-ios">OUDS iOS</a>
  ·
  <a href="https://unified-design-system.orange.com/">Design system</a>
</p>

<p align="center">
  <a href="https://github.com/pylapp/ouds-ios-devkit/actions/workflows/tests.yml"><img src="https://github.com/pylapp/ouds-ios-devkit/actions/workflows/tests.yml/badge.svg?branch=main" alt="Tests status" /></a>
  <a href="https://github.com/pylapp/ouds-ios-devkit/actions/workflows/lint.yml"><img src="https://github.com/pylapp/ouds-ios-devkit/actions/workflows/lint.yml/badge.svg?branch=main" alt="Lint status" /></a>
  <a href="https://github.com/pylapp/ouds-ios-devkit/actions/workflows/format.yml"><img src="https://github.com/pylapp/ouds-ios-devkit/actions/workflows/format.yml/badge.svg?branch=main" alt="Format status" /></a>
  <a href="https://github.com/pylapp/ouds-ios-devkit/actions/workflows/dead-code.yml"><img src="https://github.com/pylapp/ouds-ios-devkit/actions/workflows/dead-code.yml/badge.svg?branch=main" alt="Dead code status" /></a>
  <a href="https://github.com/pylapp/ouds-ios-devkit/actions/workflows/swiftpolyglot.yml"><img src="https://github.com/pylapp/ouds-ios-devkit/actions/workflows/swiftpolyglot.yml/badge.svg?branch=main" alt="Localizations status" /></a>
  <a href="https://github.com/pylapp/ouds-ios-devkit/actions/workflows/build.yml"><img src="https://github.com/pylapp/ouds-ios-devkit/actions/workflows/build.yml/badge.svg?branch=main" alt="Build status" /></a>
  <a href="https://github.com/pylapp/ouds-ios-devkit/actions/workflows/sbom.yml"><img src="https://github.com/pylapp/ouds-ios-devkit/actions/workflows/sbom.yml/badge.svg?branch=main" alt="SBOM status" /></a>
</p>

## 📦 Content

| Tool | Purpose |
| --- | --- |
| [OUDS Lint](Sources/OUDSLintCLI/README.md) | Swift package, CLI and SwiftPM plugins for project analysis and CI. |
| [OUDS Assist](Apps/EditorExtension/README.md) | Xcode extension for reviewing the active Swift file, with its own containing app. |
| [OUDS Inspector](Apps/Inspector/README.md) | Native macOS dashboard using the OUDS Orange theme. |

The three tools are independent and share a local analysis engine and OUDS 4.0.0
registry. All rules are active; findings are non-blocking review suggestions.

## 🔎 How the tools work

All three clients share **SwiftSyntax/SwiftParser** in the local analysis
engine. It walks source-accurate Swift syntax trees to recognize relevant
calls and literals, rather than relying on a compiler type-checked AST or
symbol graph. The versioned
[`registry-4.0.0.json`](Sources/OUDSDevToolsCore/Resources/registry-4.0.0.json)
supplies known OUDS APIs, token values and modifier overloads for advisory
recommendations.

The registry is generated from the exact upstream OUDS iOS release at
maintenance time, and bundled with the tools. Lint and Inspector produce
separate per-project JSON reports; Assist produces editor line selections.
See the [analysis architecture](Documentation/Architecture.md#syntax-trees-and-compiler-information)
and [registry generation procedure](Documentation/Registry.md#regenerate-maintainer-only).

## 🚀 Quick start

With OUDS DevTools 4.0.0, add this dependency to your Swift package:

```swift
.package(url: "https://github.com/pylapp/ouds-ios-devkit.git", exact: "4.0.0")
```

From your project's Swift package directory, run:

```sh
swift package plugin ouds-lint
```

For a standalone CLI, Xcode extension or macOS dashboard, download the
corresponding tool from the [4.0.0 release](https://github.com/pylapp/ouds-ios-devkit/releases/tag/4.0.0).
See each tool's README for installation and usage.

Lint's SwiftPM plugins require macOS and Swift 6.0+. Assist and Inspector
target macOS 13+. The shared package uses
[OUDS iOS 4.0.0 deployment minima](Documentation/macOS.md#requirements).

## 📚 Documentation

[Architecture](Documentation/Architecture.md) · [Rules](Documentation/Rules.md) ·
[Registry](Documentation/Registry.md) · [Usage](Documentation/Usage.md) ·
[macOS distribution](Documentation/macOS.md)

## 🤝 Contributing

[Contributing guide](.github/CONTRIBUTING.md) ·
[Developer guide](.github/DEVELOP.md) ·
[Quality guide](Documentation/Quality.md)

[Code of Conduct](.github/CODE_OF_CONDUCT.md) ·
[Code of Conflict](.github/CODE_OF_CONFLICT.md) ·
[Security policy](.github/SECURITY.md)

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

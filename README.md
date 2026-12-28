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
  <a href="https://github.com/pylapp/ouds-ios-devtools/actions/workflows/ci.yml"><img src="https://github.com/pylapp/ouds-ios-devtools/actions/workflows/ci.yml/badge.svg?branch=main" alt="DevTools CI status" /></a>
  <a href="https://github.com/pylapp/ouds-ios-devtools/actions/workflows/quality.yml"><img src="https://github.com/pylapp/ouds-ios-devtools/actions/workflows/quality.yml/badge.svg?branch=main" alt="DevTools Quality status" /></a>
</p>

## ⚙️ Status

Early development project, not an official Orange release. Builds and tests run
on macOS in CI. Interactive app and extension validation, signed distribution
and rule precision on real projects remain to be validated. See the [roadmap](ROADMAP.md).

## ℹ️ About OUDS iOS DevTools

Three macOS tools share `OUDSDevToolsCore`, a SwiftSyntax-based analysis engine
with a versioned registry of OUDS 4.0.0 components, design tokens and themes.
Each tool is independently installable; Inspector does not contain Assist.
All rules are active and findings are non-blocking review suggestions, not compliance certification.

## 🚀 Quick start

- **OUDS Lint:** macOS with Swift 6.0 or newer.
- **OUDS Assist and Inspector:** macOS 13 or later; Xcode 26.4 or newer
  (Swift 6.3) to build them, on a host supported by that Xcode version.
- The package declares the same deployment minima as OUDS iOS 4.0.0:
  iOS/iPadOS 15, macOS 13, visionOS 1, watchOS 11 and tvOS 16.

From the repository root, try the CLI with `swift run ouds-lint scan /path/to/your/project`.
Follow each tool's README for setup and usage.

## 📦 Content

| Tool | Purpose |
| --- | --- |
| [OUDS Lint](Sources/OUDSLintCLI/README.md) | Swift package, CLI and SwiftPM plugins for project analysis and CI. |
| [OUDS Assist](Apps/EditorExtension/README.md) | Standalone Xcode extension (with its own minimal containing app) that detects potential gaps in the active Swift file. |
| [OUDS Inspector](Apps/Inspector/README.md) | Native macOS dashboard using the OUDS Orange theme, with search, filters and JSON export. |

[Architecture](Documentation/Architecture.md) · [Rules](Documentation/Rules.md) ·
[Registry](Documentation/Registry.md)

## 🪲 Bugs and feature requests

Report issues and suggest improvements on the [GitHub issue tracker](https://github.com/pylapp/ouds-ios-devtools/issues).

## 🤝 Contributing

```sh
brew bundle
bundle install
bundle exec fastlane lanes
```

Run individual Fastlane lanes as needed; see the [quality guide](Documentation/Quality.md)
for formatting, lint, tests, dead code, SBOM and vulnerability analysis.
All GitHub Actions runners use macOS.

## 🔒 Data and privacy

Analysis runs locally. Application source is never uploaded or modified by the tools.

## ⚖️ Copyright and license

The project is under development; no release or project license has been established.
The OUDS logo and design system come from [OUDS iOS](https://github.com/Orange-OpenSource/ouds-ios).

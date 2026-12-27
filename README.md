# OUDS iOS DevTools

Apple-only developer tooling for [Orange Unified Design System (OUDS) iOS](https://github.com/Orange-OpenSource/ouds-ios).
All three tools run on macOS and analyze Swift projects locally. This is an
early development project, not an official Orange release.

## Tools

| Tool | Purpose |
| --- | --- |
| [OUDS Lint](Sources/OUDSLintCLI/README.md) | Swift package, CLI and SwiftPM plugins for project analysis and CI. |
| [OUDS Assist](Apps/EditorExtension/README.md) | Xcode extension that detects potential gaps in the active Swift file. |
| [OUDS Inspector](Apps/Inspector/README.md) | Native macOS dashboard using the OUDS Orange theme, with search, filters and JSON export. |

All tools share `OUDSDevToolsCore`, a SwiftSyntax-based analysis engine with
a versioned registry of OUDS 4.0.0 components, design tokens and themes.
Findings are review suggestions, not compliance certification. Application
source is never uploaded or modified by the tools.

## Requirements

- macOS 13 or later for Inspector and Assist; Xcode 26.4 or newer (Swift 6.3)
  to build them. Lint and the analysis package require Swift 6.0 or newer.
- The package declares the same deployment minima as OUDS iOS 4.0.0:
  iOS/iPadOS 15, macOS 13, visionOS 1, watchOS 11 and tvOS 16.
- All GitHub Actions runners use macOS.

## Development

```sh
brew bundle
bundle install
bundle exec fastlane lanes
```

Run individual Fastlane lanes as needed; see the [quality guide](Documentation/Quality.md)
for formatting, lint, tests, dead code, SBOM and vulnerability analysis.

[Architecture](Documentation/Architecture.md) · [Rules](Documentation/Rules.md) ·
[Registry](Documentation/Registry.md) · [Roadmap](ROADMAP.md) ·
[CI](https://github.com/pylapp/ouds-ios-devtools/actions)

Interactive app and extension validation, signed distribution and rule
precision on real projects remain to be validated. No release or project
license has been established.

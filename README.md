# OUDS iOS DevTools

Developer tooling for [Orange Unified Design System (OUDS) iOS](https://github.com/Orange-OpenSource/ouds-ios).

An Apple-only toolset: all developer tools run on macOS and analyze projects targeting Apple platforms. The goal is to help developers discover and adopt OUDS without sending application source code to a server. Three clients share a single Swift analysis engine:

- **OUDS Lint** — command-line analysis and Swift Package Manager integrations for projects and CI.
- **OUDS Assist** — Xcode source-editor commands for the active Swift file.
- **OUDS Inspector** — a macOS application for inspecting findings across a selected project, built with OUDS and the Orange theme.

This is an early development project, not an official Orange release. Diagnostics are syntactic review candidates, not a certification of design-system compliance. Native SwiftUI views and numeric values can be legitimate.

## Quick start

```sh
swift test
swift run ouds-lint scan /path/to/your/project --format json
swift run ouds-lint scan /path/to/your/project --strict
```

The initial registry is generated from OUDS iOS 4.0.0. API candidates are
omitted if the exact project version is unknown or incompatible. Rules and
configuration are shared between the CLI and Inspector.

See [usage](Documentation/Usage.md), [macOS development](Documentation/macOS.md), [architecture](Documentation/Architecture.md), [rule reference](Documentation/Rules.md), [registry](Documentation/Registry.md) and [roadmap](ROADMAP.md).

## Quality checks

On macOS, install the development tools with `brew bundle` and `bundle install`.
Run `bundle exec fastlane quality` for tests, SwiftLint, read-only SwiftFormat,
Periphery, SPDX SBOM generation and vulnerability analysis. See
[quality tooling](Documentation/Quality.md) for individual lanes.

## Development requirements

- A Mac and access to Swift Package Manager dependencies. The analysis package and CLI require Swift 6.0 or later.
- Xcode 26.4 or newer (Swift 6.3 or newer) and XcodeGen for the app and source-editor extension. Their deployment target is macOS 13. All GitHub Actions jobs run on macOS with Xcode 26.4.
- The package declares the same deployment minima as OUDS iOS 4.0.0: iOS/iPadOS 15, macOS 13, visionOS 1, watchOS 11 and tvOS 16. The developer tools themselves are host-side tools; this does not imply that they ship apps for the other platforms.
- Python 3 for regenerating the versioned registry from an upstream OUDS checkout (maintainer-only).

Source code and reports remain local unless you explicitly export them.

## Status

The macOS CI verifies Swift unit tests, CLI JSON and strict-mode behavior,
both SwiftPM plugins against a consuming SwiftUI package, deterministic registry
reproduction, software composition analysis and an unsigned Xcode build of
Inspector with its embedded source-editor extension. Interactive extension
activation, signed distribution and rule precision on real projects still
require validation. See [CI](https://github.com/pylapp/ouds-ios-devtools/actions)
for the current build state. Inspector links OUDS iOS 4.0.0 for its own UI,
while the analyzer, CLI and editor extension remain independent of OUDS at runtime.
No automatic fixes, scoring model, release artifacts, or project license have
been established yet.

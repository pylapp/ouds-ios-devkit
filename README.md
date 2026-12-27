# OUDS iOS DevTools

Developer tooling for [Orange Unified Design System (OUDS) iOS](https://github.com/Orange-OpenSource/ouds-ios).

An Apple-only toolset: all developer tools run on macOS and analyze projects
targeting Apple platforms. They help developers review OUDS adoption without
sending application source code to a server. This is an early development
project, not an official Orange release.

## How the three tools work

### OUDS Lint — project analysis and CI

A Swift package exposes a reusable analysis engine, the `ouds-lint` CLI and
two SwiftPM plugins. Scan a project for potential design-system adoption gaps
before committing code or in CI. From this repository:

```sh
swift run ouds-lint scan /path/to/your/project
swift run ouds-lint scan /path/to/your/project --format json > report.json
swift run ouds-lint scan /path/to/your/project --strict
```

By default, warnings are advisory; strict mode also fails on warnings. The
command plugin runs a package-wide review on demand (`swift package plugin
ouds-lint`), while the build-tool plugin reviews the Swift sources of an attached
target during the build. See [CLI and SwiftPM integration](Documentation/Usage.md).

### OUDS Assist — in the Xcode editor

An XcodeKit source editor extension, embedded in Inspector, helps while editing
a Swift file. Enable the extension in macOS System Settings, then choose
**Select OUDS Review Findings** from Xcode's Editor menu. It analyzes the active
buffer, including unsaved edits, and selects lines containing potential findings.
It does not scan the whole project, inject inline diagnostics or modify source
code. See the [extension setup](Documentation/macOS.md#assist).

### OUDS Inspector — macOS dashboard

A native macOS app built with SwiftUI, OUDS and the Orange theme. Choose a local
project directory to review the same findings, browse warning and error counts,
search and filter by severity or rule, and export the report as JSON. It also
shows which OUDS version was detected. It is not a compliance scoring tool.

To build Inspector and its embedded extension from this repository:

```sh
brew install xcodegen
xcodegen generate --spec Apps/project.yml
open Apps/OUDSInspector.xcodeproj
```

Select a development team in Xcode and run the OUDSInspector scheme. See
[macOS development](Documentation/macOS.md) for signing and extension activation.

### One shared analysis engine

All three clients use `OUDSDevToolsCore`, which parses Swift source with
SwiftSyntax and SwiftParser. Its rules flag potential issues such as hard-coded
colors and spacing, raw-token usage or native controls with possible OUDS
alternatives. A versioned registry generated from the official OUDS iOS 4.0.0
release supplies known components, semantic tokens and themes. Project scans
omit API suggestions when the OUDS version is unknown or incompatible; the
editor extension has no project-version context. CLI and Inspector also read
the same optional `.ouds-devtools.json` configuration.

Findings are syntax-based review candidates, not a certification of compliance.
Native SwiftUI views and numeric values can be legitimate. All analysis is
local and read-only; none of the tools silently changes application source code.

See the [architecture](Documentation/Architecture.md), [rule reference](Documentation/Rules.md),
[registry](Documentation/Registry.md) and [roadmap](ROADMAP.md).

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

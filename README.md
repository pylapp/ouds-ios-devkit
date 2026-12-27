# OUDS iOS DevTools

Developer tooling for [Orange Unified Design System (OUDS) iOS](https://github.com/Orange-OpenSource/ouds-ios).

The goal is to help developers discover and adopt OUDS without sending application source code to a server. Three clients share a single Swift analysis engine:

- **OUDS Lint** — command-line analysis and Swift Package Manager integrations for projects and CI.
- **OUDS Assist** — Xcode source-editor commands for the active Swift file.
- **OUDS Inspector** — a macOS application for inspecting findings across a selected project.

This is an early development project, not an official Orange release. Diagnostics are syntactic review candidates, not a certification of design-system compliance. Native SwiftUI views and numeric values can be legitimate.

See [architecture](Documentation/Architecture.md), [rule reference](Documentation/Rules.md), [registry](Documentation/Registry.md) and [roadmap](ROADMAP.md).

## Development requirements

- Swift 6.0 or later and access to Swift Package Manager dependencies for the core and CLI.
- macOS with a compatible Xcode installation and XcodeGen for the app and source-editor extension.
- Python 3 for regenerating the versioned registry from an upstream OUDS checkout (maintainer-only).

Source code and reports remain local unless you explicitly export them.

## Status

Work in progress. Validate the package and Apple-specific targets in CI before distribution. The upstream OUDS library is not a runtime dependency of the analyzer.

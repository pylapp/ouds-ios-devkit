# Roadmap

## Milestone 0 — Foundations
- [x] Define the monorepo and shared core architecture.
- [x] Generate the initial 4.0.0 registry from the tagged OUDS release.
- [x] Implement the initial rule engine, CLI, configuration and test sources.
- [x] Run initial clean CI builds on macOS and standardize all workflows on Apple runners.

## Milestone 1 — Project analysis
- [ ] Validate rules with the design-system team and representative applications.
- [x] Implement both SwiftPM plugins and provide a consuming SwiftUI package for macOS CI.
- [ ] Validate plugin execution and incremental behavior in additional Xcode/SwiftPM toolchains; refine build bookkeeping.
- [x] Define a versioned JSON report format and CI smoke checks.
- [ ] Design an informational baseline to distinguish new, existing and resolved findings without hiding any findings.
- [ ] Reintroduce opt-in strict enforcement only after rule validation and baseline support ([issue #7](https://github.com/pylapp/ouds-ios-devtools/issues/7)).

## Milestone 2 — Developer experience
- [x] Implement an editor command selecting potential findings (interactive validation pending).
- [ ] Explore context-aware, explicitly confirmed corrections.
- [ ] Investigate project/version configuration that works independently of Inspector.
- [x] Define a separate Xcode project and minimal containing app for Assist.
- [ ] Test the standalone Xcode extension on physical macOS/Xcode installations.
- [ ] Sign, notarize and package Assist independently.

## Milestone 3 — Inspector
- [x] Implement a project picker and scan workflow (macOS validation pending).
- [x] Implement report filters and JSON export (macOS validation pending).
- [ ] Establish validated adoption metrics before showing any compliance score.
- [x] Define Inspector as a standalone Xcode project without an editor extension.
- [ ] Sign, notarize and package Inspector independently.

## Tracking

See [GitHub issues](https://github.com/pylapp/ouds-ios-devtools/issues) for the next implementation and validation tasks.

## Future
- Support multiple exact OUDS releases and custom themes.
- Investigate semantic symbol resolution, safe refactoring, SARIF and report history.
- Provide distribution through approved channels.

# Roadmap

## Milestone 0 — Foundations
- [x] Define the monorepo and shared core architecture.
- [ ] Extract a versioned registry from a tagged OUDS release.
- [ ] Add a rule engine, CLI, configuration and tests.
- [ ] Run clean builds on supported Swift toolchains.

## Milestone 1 — Project analysis
- [ ] Validate rules with the design-system team and representative applications.
- [ ] Add SwiftPM command and per-target build-tool plugins.
- [ ] Add stable machine-readable reports for CI.
- [ ] Design a baseline/suppression strategy for incremental adoption.

## Milestone 2 — Developer experience
- [ ] Select review candidates in the active Xcode editor.
- [ ] Explore context-aware, explicitly confirmed corrections.
- [ ] Add project/version configuration shared with the companion application.
- [ ] Test the Xcode extension on physical macOS/Xcode installations.

## Milestone 3 — Inspector
- [ ] Scan a project selected by the user.
- [ ] Filter findings and export reports.
- [ ] Establish validated adoption metrics before showing any compliance score.
- [ ] Sign, notarize and package the app with its embedded extension.

## Future
- Support multiple exact OUDS releases and custom themes.
- Investigate semantic symbol resolution, safe refactoring, SARIF and report history.
- Provide distribution through approved channels.

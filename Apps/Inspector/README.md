# OUDS Inspector

A standalone macOS dashboard to review OUDS adoption in local Swift projects,
built with OUDS iOS 4.0.0 and the Orange theme.

## 🚀 Installation

Requires macOS 13 or newer.

1. Download `OUDSInspector-4.0.0.dmg` from the [4.0.0 release](https://github.com/pylapp/ouds-ios-devkit/releases/tag/4.0.0).
2. Open the DMG, drag `OUDSInspector.app` to **Applications**, and open the installed app.

No Lint, Assist or Xcode installation is required.

## 🛠️ Usage

1. Choose a local project directory.
2. Review the findings and detected OUDS version.
3. Search or filter the report by rule.
4. Export the report as JSON if needed.

![OUDS Inspector analyzing the AppleProject fixture](../../Documentation/Images/inspector.png)

*Actual dashboard content captured on [macOS CI](https://github.com/pylapp/ouds-ios-devkit/actions/runs/52164072793), showing the bundled SwiftUI fixture and the OUDS Orange theme.*

Findings are advisory, not a compliance score.

The dashboard interface supports English and French. Analyzer findings and known operational errors are also localized. Rule IDs, reported source paths and JSON exports remain language-independent.

## 📚 Documentation

[Build and distribution](../../Documentation/macOS.md#inspector) ·
[Rules and configuration](../../Documentation/Rules.md) ·
[OUDS integration and architecture](../../Documentation/Architecture.md#inspector-ui) · [MIT license](../../LICENSE)

# OUDS Inspector

A standalone macOS dashboard to review OUDS adoption in local Swift projects,
built with OUDS iOS 4.0.0 and the Orange theme.

## 🚀 Installation

Requires Xcode 26.4+ (Swift 6.3) on a supported Mac; deployment target macOS 13.
Until a signed release is available, build from source:

```sh
git clone https://github.com/pylapp/ouds-ios-devtools.git
cd ouds-ios-devtools
brew install xcodegen
xcodegen generate --spec Apps/Inspector/project.yml
open Apps/Inspector/OUDSInspector.xcodeproj
```

Select an authorized development team and run the `OUDSInspector` scheme.
The resulting `OUDSInspector.app` is standalone. No Lint or Assist installation
is required.

## 🛠️ Usage

1. Choose a local project directory.
2. Review the findings and detected OUDS version.
3. Search or filter the report by rule.
4. Export the report as JSON if needed.

![OUDS Inspector analyzing the AppleProject fixture](../../Documentation/Images/inspector.png)

*Actual dashboard content captured on [macOS CI](https://github.com/pylapp/ouds-ios-devtools/actions/runs/52164072793), showing the bundled SwiftUI fixture and the OUDS Orange theme.*

Findings are advisory, not a compliance score. Interactive app validation
on a Mac is still pending.

The dashboard interface supports English and French. Analyzer findings and known operational errors are also localized. Rule IDs, reported source paths and JSON exports remain language-independent.

## 📚 Documentation

[Build and distribution](../../Documentation/macOS.md#inspector) ·
[Rules and configuration](../../Documentation/Rules.md) ·
[OUDS integration and architecture](../../Documentation/Architecture.md#inspector-ui) · [MIT license](../../LICENSE)

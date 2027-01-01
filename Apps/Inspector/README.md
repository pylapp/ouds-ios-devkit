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

## 🔎 How it works

Inspector combines the shared [`OUDSDevToolsCore`](../../Sources/OUDSDevToolsCore/)
analysis engine with a native SwiftUI dashboard built using OUDS. The OUDS
theme used to render the dashboard is independent of the reference theme used
to analyze your project.

1. The native directory picker grants access to the selected local project.
2. The shared project scanner reads its Swift files and attempts to establish
   the OUDS release and reference theme.
3. [SwiftParser and SwiftSyntax](https://github.com/swiftlang/swift-syntax/tree/600.0.1)
   parse the code into a source-accurate syntax tree (CST). Syntax visitors
   recognize function calls, member accesses and literal arguments, such as a
   hard-coded `foregroundStyle` color or `shadow` radius.
4. The versioned registry validates available OUDS API candidates and
   supplies known theme token values for ranking where possible.
5. The view model presents the resulting findings, summary and optional
   candidates. The finding tooltip includes available token-match evidence
   and verified modifier signatures; search and rule filters change only
   the displayed list, not the underlying report.

Inspector does not build the analyzed application or use a compiler
type-checked AST, semantic overload resolution or symbol graph. It relies on
syntax and the versioned registry for advisory suggestions. See the
[shared syntax-tree example and compiler terminology](../../Documentation/Architecture.md#syntax-trees-and-compiler-information).

### Two different JSON files

| JSON | Purpose |
| --- | --- |
| [`registry-4.0.0.json`](../../Sources/OUDSDevToolsCore/Resources/registry-4.0.0.json) | Bundled static input catalog (schema 4): components, themes, raw/semantic tokens, 89 extension members, signatures and resolved stock theme values. |
| Exported report | Dynamic analysis output (schema 3): scanned project version, reference theme, findings, token matches and modifier candidates. |

The registry is generated at maintenance time from the official tagged OUDS
iOS source tree with [`Scripts/generate_registry.py`](../../Scripts/generate_registry.py).
It is bundled when Inspector is rebuilt; the app never downloads or regenerates
it during an analysis. See the [generation and validation instructions](../../Documentation/Registry.md#regenerate-maintainer-only).

The **Export JSON** button writes the complete review, including findings hidden
by the current search or rule filter. It does not export the registry.
Neither the analyzed source nor the exported report is uploaded by Inspector.

## 📚 Documentation

[Build and distribution](../../Documentation/macOS.md#inspector) ·
[Rules and configuration](../../Documentation/Rules.md) ·
[Registry](../../Documentation/Registry.md) ·
[OUDS integration and architecture](../../Documentation/Architecture.md#inspector-ui) · [MIT license](../../LICENSE)

# OUDS Assist

Review the active Swift file directly in Xcode. Assist is distributed in its
own minimal containing app; it does not require Lint or Inspector.

## 🚀 Installation

Requires Xcode 26.4+ (Swift 6.3) on a supported Mac; deployment target macOS 13.
Until a signed release is available, build from source:

```sh
git clone https://github.com/pylapp/ouds-ios-devtools.git
cd ouds-ios-devtools
brew install xcodegen
xcodegen generate --spec Apps/EditorExtension/project.yml
open Apps/EditorExtension/OUDSAssist.xcodeproj
```

1. Select an authorized development team for both targets.
2. Build and run the `OUDSAssist` scheme. The resulting `OUDSAssist.app`
   contains the extension.
3. Enable OUDS Assist in System Settings under **Xcode Source Editor**
   extensions, then relaunch Xcode.

See the [activation guide](../../Documentation/macOS.md#assist) for
version-specific settings. The containing app does not need to stay open.

![OUDS Assist containing app](../../Documentation/Images/assist.png)

*Actual containing-app content captured on [macOS CI](https://github.com/pylapp/ouds-ios-devtools/actions/runs/52164072793), composited on a light background for readability. The extension command itself runs in Xcode.*

## 🛠️ Usage

1. Open a Swift file in Xcode.
2. In the **Editor** menu, select **Select OUDS Review Findings** from the extension's submenu.
3. Review the selected lines, including unsaved edits.

Assist only reviews the current editor buffer. It neither changes the source
nor inspects the full project. Interactive activation still requires Mac validation.

The containing app supports English and French; the Xcode command name stays in English.

## 📚 Documentation

[Activation and distribution](../../Documentation/macOS.md#assist) ·
[Rules](../../Documentation/Rules.md) ·
[Architecture](../../Documentation/Architecture.md) · [MIT license](../../LICENSE)

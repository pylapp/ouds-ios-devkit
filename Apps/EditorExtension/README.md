# OUDS Assist

Review the active Swift file directly in Xcode. Assist is distributed in its
own minimal containing app; it does not require Lint or Inspector.

## 🚀 Installation

Requires macOS 13 or newer and Xcode.

1. Download `OUDSAssist-4.0.0.dmg` from the [4.0.0 release](https://github.com/pylapp/ouds-ios-devkit/releases/tag/4.0.0).
2. Open the DMG, drag `OUDSAssist.app` to **Applications**, and open the installed app once.
3. Enable OUDS Assist in System Settings under **Xcode Source Editor**
   extensions, then relaunch Xcode.

The containing app does not need to stay open.
See the [activation guide](../../Documentation/macOS.md#assist) for
version-specific settings.

![OUDS Assist containing app](../../Documentation/Images/assist.png)

*Actual containing-app content captured on [macOS CI](https://github.com/pylapp/ouds-ios-devkit/actions/runs/52164072793), composited on a light background for readability. The extension command itself runs in Xcode.*

## 🛠️ Usage

1. Open a Swift file in Xcode.
2. In the **Editor** menu, select **Select OUDS Review Findings** from the extension's submenu.
3. Review the selected lines, including unsaved edits.

Assist only reviews the current editor buffer. It neither changes the source
nor inspects the full project.

The containing app supports English and French; the Xcode command name stays in English.

## 📚 Documentation

[Activation and distribution](../../Documentation/macOS.md#assist) ·
[Rules](../../Documentation/Rules.md) ·
[Architecture](../../Documentation/Architecture.md) · [MIT license](../../LICENSE)

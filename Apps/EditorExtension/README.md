# OUDS Assist

Review the active Swift file directly in Xcode. Assist is distributed in its
own minimal containing app; it does not require Lint or Inspector.

## 🚀 Setup

Requires Xcode 26.4+ (Swift 6.3) on a supported Mac; deployment target macOS 13.
From the repository root:

```sh
brew install xcodegen
xcodegen generate --spec Apps/EditorExtension/project.yml
open Apps/EditorExtension/OUDSAssist.xcodeproj
```

Select an authorized development team for both targets and run the
`OUDSAssist` scheme. Enable OUDS Assist in System Settings under
**Xcode Source Editor** extensions, then relaunch Xcode.

## 🛠️ Usage

1. Open a Swift file in Xcode.
2. In the **Editor** menu, select **Select OUDS Review Findings** from the extension's submenu.
3. Review the selected lines, including unsaved edits.

Assist only reviews the current editor buffer. It neither changes the source
nor inspects the full project. Interactive activation still requires Mac validation.

## 📚 Documentation

[Activation and distribution](../../Documentation/macOS.md#assist) ·
[Rules](../../Documentation/Rules.md) ·
[Architecture](../../Documentation/Architecture.md)

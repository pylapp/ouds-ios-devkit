# OUDS Assist

Assist is an XcodeKit source editor extension for reviewing the currently open
Swift file without leaving Xcode. It ships in its own minimal containing app,
`OUDSAssist.app`, as required by the Apple app-extension distribution model.
Xcode runs the extension; the containing app only provides installation and
activation guidance. Neither Inspector nor Lint needs to be installed. Assist
uses the shared analysis engine without linking the OUDS UI library.

## Build and enable

Use macOS with Xcode 26.4 or newer and XcodeGen. Both Assist targets have a
minimum deployment target of macOS 13. From the repository root:

```sh
brew install xcodegen
xcodegen generate --spec Apps/EditorExtension/project.yml
open Apps/EditorExtension/OUDSAssist.xcodeproj
```

Select an authorized development team for both targets. Build and run the
`OUDSAssist` scheme to launch the containing app. Enable OUDS Assist under
Xcode Source Editor extensions in macOS System Settings, then relaunch Xcode.
On macOS Sequoia, the setting is under General > Login Items & Extensions;
on Sonoma, it is under Privacy & Security > Extensions. The exact location
varies by macOS version.

For debugging, use the `OUDSEditorExtension` scheme and choose Xcode as its host
if prompted. When a signed distribution is available, users will install only
`OUDSAssist.app`; the extension is inside its bundle. No Inspector installation
or source checkout will be required. See [Apple's extension documentation](https://developer.apple.com/documentation/xcodekit/creating-a-source-editor-extension)
and the [macOS distribution guide](../../Documentation/macOS.md).

## Review the active file

1. Open a Swift file in Xcode, including a file with unsaved edits.
2. In the **Editor** menu, find the extension's submenu and choose
   **Select OUDS Review Findings**.
3. Review the selected lines containing potential OUDS adoption gaps.

The command parses the active editor buffer and selects complete lines
containing findings. It leaves source code and, when there are no findings,
the existing selection unchanged.

XcodeKit does not give this extension project-wide context. It cannot
determine the project's OUDS version, inject inline diagnostics, enumerate
all project files or apply automatic fixes. For project-wide analysis, use
[OUDS Lint](../../Sources/OUDSLintCLI/README.md) or
[Inspector](../Inspector/README.md). Interactive extension activation in Xcode
requires validation on a Mac.

## Architecture

The source is organized into `Navigation`, `Router`, `Presentation`,
`Domain` and `Repository` layers. See the [architecture guide](../../Documentation/Architecture.md#client-layers)
for dependency boundaries and the testing strategy.

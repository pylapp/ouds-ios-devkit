# OUDS Assist

Assist is an XcodeKit source editor extension for reviewing the currently open
Swift file without leaving Xcode. It is embedded in the
[OUDS Inspector](../Inspector/README.md) macOS application and uses the same
analysis engine without linking the OUDS UI library.

## Build and enable

Generate and build the companion Xcode project as described in the
[Inspector README](../Inspector/README.md). Both targets have a minimum
deployment target of macOS 13.

In Xcode, run the `OUDSEditorExtension` scheme and choose Xcode as the host if
prompted. Alternatively, launch Inspector and enable its Xcode source editor
extension in macOS System Settings (the location of the setting varies
by macOS version).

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

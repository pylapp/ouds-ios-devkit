# Building the macOS companion

The Xcode project is generated from the tracked XcodeGen specification rather than
committing generated project files. Build with Xcode 26.4 or newer (Swift 6.3
or newer), as required by OUDS iOS 4.0.0, and install [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
cd Apps
xcodegen generate --spec project.yml
open OUDSInspector.xcodeproj
```

Select your development team for both targets and choose a unique bundle identifier
if needed. The identifiers in the spec are placeholders for development.
Build and run the OUDSInspector scheme. Both targets declare macOS 13 as their
minimum deployment version, matching the upstream package manifest. The build
requires a Mac capable of running the newer Xcode; deployment and build-host
requirements are different.

## Inspector

Choose a project directory using the system file picker. The desktop app uses the
shared scanner to display findings and counts, supports filters, and exports JSON.
Inspector links the actual OUDS 4.0.0 component, Orange theme and theme-contract
packages. The root view injects `OrangeTheme` via `OUDSThemeableView`; OUDS buttons,
headings, text input and progress indicator are used with semantic color,
typography, space, size and border tokens. Light/dark appearance follows the
theme and environment. The desktop-specific table, filter pickers, system
panels and window/column sizing remain native. The Swift analysis package and
embedded editor extension have no OUDS UI dependency.
It does not calculate an unsupported compliance percentage. It currently does not
persist reports or directory permissions between launches.

## Assist

OUDSEditorExtension is an Xcode source-editor extension embedded in the companion
application. From Xcode, run the extension scheme and choose Xcode as the host if
prompted, or launch the containing app and enable its Xcode source editor extension
in macOS System Settings. Exact labels vary by macOS version.

In a Swift file, use Editor → OUDSEditorExtension → Select OUDS Review Findings
(the actual submenu label may vary). The command selects complete lines containing
potential violations; it leaves the buffer unchanged. With no findings, selections
are unchanged. It does not claim to know the project version, expose editor
diagnostics, or silently apply a fix.

## Distribution

Release only after compiling both targets, exercising the extension in Xcode,
and verifying sandbox/resource behavior. A signed and notarized app or approved
managed distribution can include both targets. No signing certificates or
notarization secrets are stored in this repository. No release artifact is
produced automatically by the initial CI.

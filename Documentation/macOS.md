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

See the [Inspector README](../Apps/Inspector/README.md) for dashboard usage and
OUDS UI integration.

## Assist

See the [Assist README](../Apps/EditorExtension/README.md) for extension
activation, editor commands and XcodeKit limitations.

## Distribution

Release only after compiling both targets, exercising the extension in Xcode,
and verifying sandbox/resource behavior. A signed and notarized app or approved
managed distribution can include both targets. No signing certificates or
notarization secrets are stored in this repository. No release artifact is
produced automatically by the initial CI.

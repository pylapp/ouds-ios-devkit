# Building and distributing the macOS tools

Inspector and Assist have separate XcodeGen specifications, applications and
bundle identifiers. For installation of released tools, use their individual
[Lint](../Sources/OUDSLintCLI/README.md), [Assist](../Apps/EditorExtension/README.md)
and [Inspector](../Apps/Inspector/README.md) READMEs. The instructions below are
for maintainers building and distributing them.

## Requirements

Build with Xcode 26.4 or newer and install
[XcodeGen](https://github.com/yonaskolb/XcodeGen). Both products target macOS 13;
the build host must support the newer Xcode version. Building Lint or using its SwiftPM plugins requires macOS and
Swift 6.0 or newer. The shared package declares the same deployment minima as
OUDS iOS 4.0.0: iOS/iPadOS 15, macOS 13, visionOS 1, watchOS 11 and tvOS 16.

## Inspector

```sh
xcodegen generate --spec Apps/Inspector/project.yml
open Apps/Inspector/OUDSInspector.xcodeproj
```

Select an authorized development team and build the `OUDSInspector` scheme.
The product is `OUDSInspector.app`, the standalone native OUDS dashboard.
See the [Inspector README](../Apps/Inspector/README.md).

## Assist

```sh
xcodegen generate --spec Apps/EditorExtension/project.yml
open Apps/EditorExtension/OUDSAssist.xcodeproj
```

Select an authorized development team for both Assist targets and build the
`OUDSAssist` scheme. The product is `OUDSAssist.app`, containing
`Contents/PlugIns/OUDSEditorExtension.appex`. The app provides activation
instructions; Xcode is the runtime host. Inspector is not involved.
Enable OUDS Assist under Xcode Source Editor extensions in System Settings,
then relaunch Xcode. On macOS Sequoia, the setting is under General > Login
Items & Extensions; on Sonoma, under Privacy & Security > Extensions. The
location varies by macOS version. For debugging, run the
`OUDSEditorExtension` scheme and choose Xcode as its host if prompted.
See [Apple's extension documentation](https://developer.apple.com/documentation/xcodekit/creating-a-source-editor-extension)
and the [Assist README](../Apps/EditorExtension/README.md) for editor commands.

The bundle identifiers in the specifications are development
placeholders; keep the extension identifier prefixed by its containing app's
identifier if changing them.

## Distribution

Release each tool independently after validation and maintainer approval:

- Lint: the SwiftPM release tag and an independent CLI archive containing the
  executable and its SwiftPM resource bundles.
- Inspector: a signed and notarized macOS app, packaged separately.
- Assist: its own signed and notarized macOS containing app, packaged separately.

Use separate downloads for the macOS apps, for example two DMGs.
Users of either app should not need to install the other. The containing app
must be distributed with its XcodeKit extension, not as a bare extension
bundle. See [Apple's app extension programming guide](https://developer.apple.com/library/archive/documentation/General/Conceptual/ExtensibilityPG/ExtensionCreation.html).

No signing certificates or notarization secrets are stored in the repository.
CI compiles the products independently without signing; it does not produce a
release artifact or substitute for interactive testing on a Mac. Interactive
activation of Assist and use of Inspector on a physical Mac still require validation.

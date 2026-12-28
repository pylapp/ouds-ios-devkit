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

Release each tool independently after validation and maintainer approval.
Run the packaging lanes locally on a Mac with the appropriate certificates.
The [Build workflow](../.github/workflows/build.yml) only compiles the three
tools in Release configuration for Apple silicon and Intel; it does not create
distribution archives or disk images, or use distribution signing credentials.
Each local packaging lane builds for Apple silicon (`arm64`) and Intel
(`x86_64`), verifies the architectures and includes the required licenses.

| Lane | Artifact (in `dist/`) |
| --- | --- |
| `package_lint` | `OUDSLint-4.0.0.zip` |
| `package_assist` | `OUDSAssist-4.0.0.dmg` |
| `package_inspector` | `OUDSInspector-4.0.0.dmg` |

Each lane also emits a SHA-256 checksum. The CLI archive contains its SwiftPM
resource bundles; the two DMGs contain separate applications and an
Applications shortcut. Assist includes its XcodeKit extension, while Inspector
never includes one.

### Optional local validation without distribution credentials

From the repository root, using the existing Fastlane installation:

```sh
bundle exec fastlane package_lint unsigned:true
bundle exec fastlane package_assist unsigned:true
bundle exec fastlane package_inspector unsigned:true
```

These commands create **validation-only** artifacts in `dist/unsigned/` with
an `-unsigned` suffix. The CLI is ad-hoc signed to permit local smoke testing.
The DMGs contain unsigned applications. Do not publish these artifacts as
releases. The local packaging lanes verify the extracted ZIP and mount each
DMG read-only to validate its contents. Physical Mac installation and Xcode
extension activation still require interactive validation.

### Distribution signing and notarization

The default mode requires the following environment variables and a
configured Apple Developer account on the build Mac:

| Variable | Purpose |
| --- | --- |
| `OUDS_SIGNING_IDENTITY` | Full installed Developer ID Application certificate name |
| `OUDS_DEVELOPMENT_TEAM` | Apple developer team ID for the two Xcode applications |
| `OUDS_NOTARY_PROFILE` | Existing `notarytool` keychain profile |

Configure the certificate and profile using your organization's authorized
process. Do not commit credentials, private keys or signing secrets.

```sh
bundle exec fastlane package_lint
bundle exec fastlane package_assist
bundle exec fastlane package_inspector
```

The signed lanes build the CLI with hardened runtime, archive and export the
applications with Xcode using Developer ID, sign the DMGs, require a successful
Apple notarization, and staple the tickets to the DMGs. ZIP archives do not
support stapling directly; the notarized command-line executable's ticket
is available online. A failure prevents a new distribution artifact from being
written. See [Apple's distribution guide](https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution).

After testing the signed artifacts, publish the Git tag `4.0.0` for SwiftPM
and attach the three independent artifacts, their checksums and the generated
SBOM to the GitHub release. The lanes do not create tags or publish releases.

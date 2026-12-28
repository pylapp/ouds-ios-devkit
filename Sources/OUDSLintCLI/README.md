# OUDS Lint

OUDS Lint is the command-line interface of OUDS iOS DevTools. It runs on macOS
and scans Swift source locally for potential design-system adoption gaps:
hard-coded design values, raw tokens and native controls with possible OUDS
alternatives. It uses the shared `OUDSDevToolsCore` engine and versioned OUDS
registry, not the OUDS UI library.

## Command-line interface

From the repository root, using Swift 6.0 or newer:

```sh
swift run ouds-lint scan /path/to/your/project
swift run ouds-lint scan --root /path/to/your/project --format json > report.json
swift run ouds-lint rules
swift run ouds-lint registry
```

For repeated or CI use, build once with `swift build -c release` and invoke
`.build/release/ouds-lint`. The output contains relative source paths, line and
column numbers, rule IDs, severity, explanations and optional API candidates.

Exit status:

| Code | Meaning |
| --- | --- |
| 0 | Successful scan; advisory warnings do not cause failure. |
| 2 | Usage, configuration or operational failure. |

All rules are active and all findings are advisory warnings. Rules cannot be
disabled, promoted to errors or otherwise customized. A successful scan
returns zero regardless of the number of findings, including in CI.

## Swift Package Manager integrations

Until a release is tagged, use a local checkout or a pinned commit. Add the
DevTools dependency to the consuming package's manifest, for example:

```swift
.package(path: "../ouds-ios-devtools")
```

The [command plugin](../../Plugins/OUDSLintCommand) scans the consuming package
on demand. Run from its root:

```sh
swift package plugin ouds-lint
```

The [build-tool plugin](../../Plugins/OUDSLintBuildTool) validates only the
attached target's Swift source files during a build:

```swift
.target(
    name: "MyFeature",
    plugins: [.plugin(name: "OUDSLintBuildTool", package: "ouds-ios-devtools")]
)
```

It emits file/line/column diagnostics and writes a small stamp in the plugin
work directory. Both plugins are exercised against a real SwiftUI consuming
package in macOS CI. Build-plugin incremental behavior and permissions in
additional Xcode/SwiftPM toolchains still require validation. SwiftPM currently
treats the stamp as a generated resource; see [issue #6](https://github.com/pylapp/ouds-ios-devtools/issues/6).
For app-wide analysis of an Xcode project, use the CLI or
[Inspector](../../Apps/Inspector/README.md).

## Configuration and limitations

Add an optional `.ouds-devtools.json` in the analyzed project root to configure
the OUDS version and directory exclusions for scan scope. Rule configuration
is not supported. See the
[example configuration](../../.ouds-devtools.example.json) and
[rule reference](../../Documentation/Rules.md).

API candidates are omitted if the project's OUDS version is unknown or does
not match the bundled registry exactly. Findings are syntax-based review
suggestions, not compliance certification or automatic fixes. No source code
is uploaded or modified. See the [registry](../../Documentation/Registry.md)
and [architecture](../../Documentation/Architecture.md).

## Architecture

The source is organized into `Navigation`, `Router`, `Presentation`,
`Domain` and `Repository` layers. See the [architecture guide](../../Documentation/Architecture.md#client-layers)
for dependency boundaries and the testing strategy.

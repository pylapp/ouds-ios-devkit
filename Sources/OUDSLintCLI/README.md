# OUDS Lint

Review Swift projects from the terminal or CI for hard-coded design values,
raw tokens and native controls with possible OUDS alternatives.

## 🚀 Swift Package Manager

Requires macOS and Swift 6.0 or newer. Add OUDS Lint 4.0.0 to the
`dependencies` array of your `Package.swift`:

```swift
.package(url: "https://github.com/pylapp/ouds-ios-devkit.git", exact: "4.0.0")
```

From the package directory, run:

```sh
swift package plugin ouds-lint
```

SwiftPM resolves the dependency and builds the linter. The scan
reviews the entire package directory; no local clone or configuration is required.

![OUDS Lint advisory diagnostics from macOS CI](../../Documentation/Images/lint-output.png)

*Actual command-plugin output from the [macOS CI fixture](https://github.com/pylapp/ouds-ios-devkit/actions/runs/52161356698), rendered for readability (excerpt).*

### Optional: build-time review

Add the build-tool plugin to one existing Swift target in `Package.swift`:

```swift
.target(
    name: "MyFeature",
    plugins: [.plugin(name: "OUDSLintBuildTool", package: "ouds-ios-devkit")]
)
```

The same package-wide scan runs during the build.

## 🛠️ Standalone CLI

For projects without a Swift package manifest, download `OUDSLint-4.0.0.zip` from
the [4.0.0 release](https://github.com/pylapp/ouds-ios-devkit/releases/tag/4.0.0).
Extract it and keep the executable alongside its resource bundles. From that
directory, run:

```sh
./ouds-lint scan /path/to/your/project
```

The scan recursively reviews one directory (the current directory by default).
All rules are active and non-blocking. Exit status `0` means a successful
scan; `2` means a usage or operational failure.

To export a report for CI or automation, optionally add `--format json`:

```sh
./ouds-lint scan /path/to/your/project --format json > report.json
```

## 🔎 How it works

Lint and the two SwiftPM plugins use the shared
[`OUDSDevToolsCore`](../OUDSDevToolsCore/) analysis engine. The pipeline is
entirely local:

1. Recursively collect Swift files, respecting directory exclusions.
2. Discover the OUDS release from `Package.resolved` or project configuration,
   and identify a supported reference theme when possible.
3. Parse source with [SwiftParser and SwiftSyntax](https://github.com/swiftlang/swift-syntax/tree/600.0.1)
   into a source-accurate syntax tree (a concrete syntax tree, or CST).
4. Walk nodes such as function calls, member accesses and numeric literals with
   a `SyntaxVisitor`. For example, `Text("Hello").padding(16)` contains a
   call to `padding` with an integer literal, which can trigger a spacing rule.
5. Check the versioned registry for OUDS component, token and modifier
   candidates. Compare known token values in the reference theme, then render
   advisory findings as text, Xcode diagnostics or JSON.

A compiler abstract syntax tree (AST) can also carry resolved type information.
Lint does not request that compiler representation, resolve the actual overload
at every call site, or build a compiler symbol graph. A source tree alone cannot
prove that every method named `padding` is SwiftUI's. See the
[syntax-tree example and compiler terminology](../../Documentation/Architecture.md#syntax-trees-and-compiler-information).

### The registry and the JSON report

The shared [registry-4.0.0.json](../OUDSDevToolsCore/Resources/registry-4.0.0.json)
is a **static input** bundled with Lint. Schema 4 inventories 64 components,
5 themes, 726 raw-token declarations, 1,239 semantic-token declarations and 89
public SwiftUI extension members, with known default token values and upstream
source paths. It is not a complete compiler symbol graph or an analysis of
your project.

```sh
./ouds-lint registry
```

This command displays catalog counts; it does not regenerate the file. The
registry is generated at maintenance time from the tagged OUDS iOS sources
using [`Scripts/generate_registry.py`](../../Scripts/generate_registry.py).
See [how to regenerate and verify the registry](../../Documentation/Registry.md#regenerate-maintainer-only).

By contrast, `--format json` produces a **new output report** (schema 3) for
the scanned project. It includes the detected OUDS version, compatibility,
reference theme, source locations, stable rule IDs, token matches and
modifier candidates. Findings remain advisory even when no compatible
catalog or reference theme can be established. For a different supported
catalog, Lint accepts a generated file through `--registry FILE`.

## 🌐 Languages

Human-readable output (help, messages, errors and findings) supports English and
French. The CLI uses the message locale (`LC_ALL`, `LC_MESSAGES`, then `LANG`) or
the macOS language preference:

```sh
LC_ALL=fr_FR.UTF-8 swift package plugin ouds-lint
LC_ALL=en_US.UTF-8 swift package plugin ouds-lint
```

Commands, rule IDs, paths, Xcode diagnostic severity keywords and JSON output
remain stable. System-provided error messages follow the system's localization.

## 📚 Documentation

[Usage and plugin details](../../Documentation/Usage.md) ·
[Rules and configuration](../../Documentation/Rules.md) ·
[Registry](../../Documentation/Registry.md) ·
[Architecture](../../Documentation/Architecture.md) · [MIT license](../../LICENSE)

# Usage

See the individual READMEs for the quick start:
[Lint](../Sources/OUDSLintCLI/README.md),
[Assist](../Apps/EditorExtension/README.md) and
[Inspector](../Apps/Inspector/README.md).

## CLI reference

```sh
swift run ouds-lint scan --help
swift run ouds-lint registry
swift run ouds-lint scan --root /path/to/your/project --format xcode
```

The scanner accepts directories or individual Swift files. A single directory
is inferred as the project root; with `--root`, finding paths and version
discovery are anchored there while explicit inputs resolve from the current
working directory. Use `--` before explicit inputs that start with a hyphen.

The default text format contains paths, line and column numbers, rule IDs,
explanations and optional API candidates, including the compared theme values
for value-ranked tokens. JSON produces a deterministic report;
Xcode format emits file/line/column warning diagnostics.

All rules are active. A successful scan returns `0`, regardless of the number
of findings; usage, configuration or operational failures return `2`.
There is no rule enablement or severity configuration.

An optional `.ouds-devtools.json` sets the OUDS version, stock reference theme
and directory exclusions for scan scope. The scanner detects the app theme
from the scanned Swift files; an explicit theme may supply a missing stock
reference but cannot override contradictory source evidence. Use `--config FILE` to select a configuration explicitly or
`--registry FILE` to select a generated registry. See the
[configuration example and rule reference](Rules.md#configuration) and
[registry guide](Registry.md).

## SwiftPM plugins

See the [Lint README](../Sources/OUDSLintCLI/README.md) for the manifest
examples and invocation. Use a local checkout or a pinned commit until a
release is tagged.

- The [command plugin](../Plugins/OUDSLintCommand) scans the consuming package
  on demand.
- The [build-tool plugin](../Plugins/OUDSLintBuildTool) reviews only the
  attached target's Swift files. It writes a small completion stamp in the
  plugin work directory.

Both are exercised against a real SwiftUI consuming package in macOS CI.
Build-plugin incremental behavior and permissions in additional toolchains
still require validation. SwiftPM currently treats the stamp as a generated
resource; see [issue #6](https://github.com/pylapp/ouds-ios-devtools/issues/6).
Use Lint or Inspector for app-wide analysis of an Xcode project.

## Editor extension

Assist selects complete lines containing findings in the active buffer. It
preserves the current selection when no findings are detected. XcodeKit does
not provide project-wide context: the extension cannot infer the project's
OUDS version, offer version-specific API candidates, inject inline diagnostics,
enumerate project files or apply automatic fixes.

## Dashboard

Inspector obtains access to a user-selected project directory, scans it locally,
and displays file locations, rule IDs, explanations and optional API candidates
with value comparisons in the finding tooltip.
Search and rule filters affect only the displayed report, never the scan.
Inspector reads the same optional project configuration as Lint.
Reports and directory permissions are not persisted between launches.

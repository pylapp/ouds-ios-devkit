# Usage

See the individual READMEs for the quick start:
[Lint](../Sources/OUDSLintCLI/README.md),
[Assist](../Apps/EditorExtension/README.md) and
[Inspector](../Apps/Inspector/README.md).

## CLI reference

Install Lint via the [Lint README](../Sources/OUDSLintCLI/README.md).
With the standalone CLI, run:

```sh
./ouds-lint scan /path/to/your/project
./ouds-lint scan --help
```

The scanner recursively reviews one directory, defaulting to the current
working directory. Configuration, OUDS version discovery and relative finding
paths are anchored to that directory. Use `--` before a directory whose name
starts with a hyphen.

The default text format contains paths, line and column numbers, rule IDs,
explanations and optional API candidates, including verified modifier signatures
and the compared theme values for value-ranked tokens. The `registry` command
reports the public SwiftUI extension member count alongside the existing catalog
counts. Optional `--format json` produces a deterministic
report; `--format xcode` emits file/line/column warning diagnostics.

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

Add the 4.0.0 dependency to your `Package.swift` as shown in the
[Lint README](../Sources/OUDSLintCLI/README.md). Invoke the plugin from the
package directory with `swift package plugin ouds-lint`.

- The [command plugin](../Plugins/OUDSLintCommand) scans the consuming package
  on demand.
- The [build-tool plugin](../Plugins/OUDSLintBuildTool) recursively reviews the
  consuming package. Attach it to one target per package to avoid redundant
  scans. It writes a comment-only Swift completion marker in the plugin work
  directory. SwiftPM can use it for incremental builds without copying a
  lint bookkeeping resource into the consuming target's resource bundle.

Both are exercised against a real SwiftUI consuming package in macOS CI.
The build-tool tests check unchanged builds, changed source and configuration
inputs, and the absence of the marker from resource bundles. The marker is
compiled as an empty Swift source, adding no runtime declarations. Behavior
and permissions in additional toolchains still require validation.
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
with value comparisons and verified modifier signatures in the finding tooltip.
Search and rule filters affect only the displayed report, never the scan.
Inspector reads the same optional project configuration as Lint.
Reports and directory permissions are not persisted between launches.

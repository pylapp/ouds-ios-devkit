# OUDS Inspector

Inspector is a native macOS application for reviewing design-system adoption
across a local Swift project. It uses the shared `OUDSDevToolsCore` analysis
engine and the actual OUDS iOS 4.0.0 library with the Orange theme.

## Build and run

Use macOS with Xcode 26.4 or newer (Swift 6.3 or newer). The deployment target
is macOS 13; the build host must support the newer Xcode.

From the repository root:

```sh
brew install xcodegen
xcodegen generate --spec Apps/Inspector/project.yml
open Apps/Inspector/OUDSInspector.xcodeproj
```

Select an authorized development team in Xcode and choose a unique bundle
identifier if needed. Build and run the `OUDSInspector` scheme. Inspector is
a standalone dashboard; it neither contains nor requires OUDS Assist or Lint.
See [macOS development and distribution](../../Documentation/macOS.md).

## Review a project

1. Choose a local project directory with the system file picker.
2. Review the counts of scanned files and review findings, and the detected
   OUDS version.
3. Search findings, filter the displayed report by rule, and view the file, line,
   explanation and optional API candidates.
4. Export the report as JSON if needed.

Inspector reads the same optional `.ouds-devtools.json` as
[OUDS Lint](../../Sources/OUDSLintCLI/README.md). All rules remain active; display filters never affect the scan. Code and reports remain local.

## OUDS integration

The root view injects `OrangeTheme` via `OUDSThemeableView`. Buttons, headings,
text input and progress indicators use OUDS components; colors, typography,
space, size and borders use OUDS tokens. The theme follows light and dark
appearance. The desktop table, filter pickers, system panels and window
and column sizing remain native to macOS.

Findings are syntax-based review candidates, not a compliance score. Reports
and directory permissions are not persisted between launches. Interactive
visual and sandbox validation on a physical Mac is still required.

## Architecture

The source is organized into `Navigation`, `Router`, `Presentation`,
`Domain` and `Repository` layers. See the [architecture guide](../../Documentation/Architecture.md#client-layers)
for dependency boundaries and the testing strategy.

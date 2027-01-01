# Architecture

```mermaid
flowchart TD
    O[Tagged OUDS iOS checkout] --> G[Registry generator]
    G --> R[Versioned registry JSON]
    R --> C[OUDSDevToolsCore]
    C --> L[OUDS Lint CLI]
    L --> P[SwiftPM plugins and CI]
    C --> A[OUDS Assist Xcode extension]
    C --> I[OUDS Inspector macOS app]
```

## Independent products

The monorepo shares source code, not installed applications. The root Swift
package builds Lint and provides the analyzer and domain libraries. Inspector
and Assist each have a separate XcodeGen project and build independently:

- `Apps/Inspector/project.yml` builds `OUDSInspector.app` and links the OUDS
  UI library; it contains no editor extension.
- `Apps/EditorExtension/project.yml` builds `OUDSAssist.app`, a minimal
  containing application with the XcodeKit extension in its PlugIns directory.
  The containing app only presents activation instructions; the extension
  runs in Xcode and does not depend on Inspector or the OUDS UI library.

Each product can be distributed and installed independently. CI builds the
two apps in separate macOS jobs and validates their bundle contents.

## Client layers

Each client follows the same dependency-inversion pattern, with five source
directories. Its entry point composes the concrete adapters, use cases and
router. The domain owns the repository contracts; concrete repositories
implement them and can be replaced by test doubles.

| Layer | OUDS Lint | OUDS Inspector | OUDS Assist |
| --- | --- | --- | --- |
| Navigation | Parses arguments into typed command routes. | Declares project/export routes and system panel navigation. | Declares the editor command route owned by Xcode. |
| Router | Dispatches commands and returns exit codes. | Handles user navigation intents and coordinates the view model. | Dispatches the active-buffer selection command. |
| Presentation | Renders text, JSON and Xcode diagnostic formats to a console port. | SwiftUI views with OUDS, observable view model and presentation state. | Maps editor snapshots and selections to XcodeKit. |
| Domain | Scan, successful completion and registry/rule use cases. | Scan/export use cases, repository contract and finding filters. | Review repository contract and deterministic line selection use case. |
| Repository | Resolves local paths, runs shared project analysis, writes completion stamps. | Handles scoped filesystem access, background scans and report export. | Runs the shared analyzer against the editor's source snapshot. |

```mermaid
flowchart TD
    Entry[Composition root] --> Router
    Entry --> Adapter[Concrete repository]
    Navigation --> Router
    Router --> Presentation
    Router --> Domain[Use cases and entities]
    Presentation --> Domain
    Domain --> Port[Domain repository protocol]
    Adapter -. implements .-> Port
    Adapter --> Core[Shared analyzer / filesystem repository]
```

The Inspector and Assist domains are separate SwiftPM targets
(`OUDSInspectorDomain` and `OUDSAssistDomain`), independent of SwiftUI, AppKit,
XcodeKit and the OUDS UI library. The CLI has the same boundaries as source
directories within its executable target, keeping its single command-line
product. SwiftPM unit tests inject repository and console doubles to exercise
routing, successful advisory scans, filtering, export failures and editor selections
without running a GUI. The existing macOS integration tests exercise the real
CLI and plugins and compile both independent Xcode projects.

The two non-graphical clients do not invent navigation stacks or screens.
Navigation means typed commands for Lint and the Xcode-owned editor route for
Assist. Only Inspector navigates to system panels.

The shared core is also organized into `Domain` (entities, registry model,
syntax analyzer) and `Repository` (registry/configuration loading, project
scanning and shared filesystem adapter). Public analyzer APIs remain
available under `OUDSDevToolsCore`.

## Shared analysis engine

The registry lists discoverable API symbols and source-resolved stock token
values, not automatic substitutions. A small, reviewable mapping connects
native UI constructs to possible OUDS components and verified SwiftUI extension
overloads. A shared domain ranker
filters token candidates by semantic use, then compares resolved context
values only in the app's uniquely detected or explicitly configured stock
theme; absent or ambiguous values do not produce guessed matches.
The core parses Swift source using SwiftSyntax/SwiftParser. Every rule applies
without per-project customization; all findings are advisory warnings. Report
filters are presentation-only. Project configuration controls scan scope and
OUDS version detection, not rule activation or severity. No dependency on the
OUDS UI framework, build, network service, compiler index or source upload is required.

The CLI recursively analyses one project directory. A command plugin runs it
on demand; a build tool plugin scans the consuming package during a build. The Xcode source editor extension
uses XcodeKit to inspect the active unsaved buffer only; it cannot enumerate the
project or inject custom diagnostics into Xcode. The macOS app obtains access to
a user-selected directory, uses the same scanner and exposes a local report.

Findings include stable rule IDs, severity, relative path, one-based line and
UTF-8 column, explanation and optional review candidates with value-match evidence
and separate verified modifier signatures. Treat
candidates as advisory. A numeric equality is not enough to determine a
semantic token.

The initial catalog targets one exact OUDS release. Unsupported or unclear
project versions must be disclosed, never silently treated as compatible.

## Syntax trees and compiler information

All three tools use SwiftSyntax and SwiftParser 600.0.1, pinned in
[`Package.swift`](../Package.swift). The
[`Analyzer`](../Sources/OUDSDevToolsCore/Domain/Analyzer.swift) parses each
Swift source snapshot with `Parser.parse(source:)`, walks it with
`SyntaxVisitor` subclasses and uses `SourceLocationConverter` to locate
findings in the original text. This is **static, syntax-based analysis**.

Consider a Swift file importing SwiftUI with this expression:

```swift
Text("Hello").padding(16)
```

The following diagram simplifies its source-accurate syntax tree (omitting
punctuation, trivia and other intermediate nodes):

```mermaid
flowchart TD
    Call["FunctionCallExprSyntax (outer call)"]
    Call --> Member["MemberAccessExprSyntax (called expression)"]
    Member --> Base["FunctionCallExprSyntax: Text(...)"]
    Member --> Name["Declaration name: padding"]
    Call --> Args["LabeledExprListSyntax (arguments)"]
    Args --> Arg["LabeledExprSyntax"]
    Arg --> Literal["IntegerLiteralExprSyntax: 16"]
```

The visitor identifies a candidate call to a known modifier and reads the
integer literal. It can emit the `hardcoded_spacing` finding and, for a
compatible registry and known reference theme, rank semantically eligible
spacing tokens. It does not know from syntax alone whether the receiver
really conforms to SwiftUI's `View` or whether another declaration shadows
the modifier.

| Concept | Meaning | DevTools today |
| --- | --- | --- |
| CST (Concrete Syntax Tree) | Hierarchical representation of source structure retaining tokens and trivia, including comments and whitespace. | Yes: source-accurate SwiftSyntax tree. |
| AST (Abstract Syntax Tree) | More abstract representation of program constructs; the compiler's type-checked AST can carry semantic information. | No direct inspection of the compiler's type-checked AST. |
| Type and symbol resolution | Determine the actual types, referenced declarations and overloads selected by the compiler. | No compiler resolution; use conservative syntactic patterns and curated registry mappings. |
| Symbol graph | Compiler-extracted API symbols and relationships between declarations, e.g. members, conformances and extensions. | Not used; the JSON registry is a source-derived inventory, not a symbol graph. |
| Call/dependency graph and data-flow analysis | Represent call or dependency relationships and follow how values propagate through code. | Not implemented; no whole-program analysis. |

Swift's symbol graph extraction tools (such as
`swift-symbolgraph-extract`) could help enrich a future API inventory; they
would not by themselves resolve every call site or evaluate token getters.
Semantic tooling and compiler indexes could reduce false positives in future
versions, but would introduce additional build or indexing requirements.
The current tools need neither a compiled user project nor a compiler
index; Assist deliberately works with only the active unsaved buffer.

The [registry generator](Registry.md) is a separate maintenance-time Python
tool. It reads tagged upstream source declarations and supported token
expressions, not the consuming project's syntax tree. The generated registry
is bundled into the shared core; scan reports are produced locally at runtime.

## Inspector UI

The root view injects `OrangeTheme` via `OUDSThemeableView`. Buttons, headings,
text inputs and progress indicators use OUDS components; colors, typography,
space, size and borders use OUDS tokens. The theme follows light and dark
appearance. The desktop table, filter picker, system panels and window and
column sizing remain native to macOS. Interactive visual and sandbox validation
on a physical Mac is still required.

## Localization

The shared analyzer retains English source messages in its deterministic reports.
Its presentation adapter provides localized findings and known errors for the
CLI and Inspector using bundled String Catalogs. Lint owns a separate catalog for
commands' human-readable help and presentation; it never translates command
arguments, rule IDs, paths, Xcode diagnostic severity markers or the JSON schema.
The two macOS apps own their interface catalogs and use native system localization.

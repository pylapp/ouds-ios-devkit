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

The registry lists discoverable API symbols, not automatic substitutions. A small,
reviewable mapping connects native UI constructs to possible OUDS components.
The core parses Swift source using SwiftSyntax/SwiftParser. No dependency on the
OUDS UI framework, build, network service, compiler index or source upload is required.

The CLI analyses files and project directories. A command plugin runs it on demand;
a build tool plugin has per-target source access. The Xcode source editor extension
uses XcodeKit to inspect the active unsaved buffer only; it cannot enumerate the
project or inject custom diagnostics into Xcode. The macOS app obtains access to
a user-selected directory, uses the same scanner and exposes a local report.

Findings include stable rule IDs, severity, relative path, one-based line and
UTF-8 column, explanation and optional review candidates. Treat candidates as
advisory. A numeric equality is not enough to determine a semantic token.

The initial catalog targets one exact OUDS release. Unsupported or unclear
project versions must be disclosed, never silently treated as compatible.

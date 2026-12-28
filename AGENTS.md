# Repository instructions

- Communicate and write source, comments, documentation and Git commit subjects in English.
- Use small, coherent commits with [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/) subjects: `type(optional-scope)!: description` (scope and `!` are optional). Scopes are lowercase ASCII identifiers. Work on the default branch when explicitly requested by the maintainer; otherwise follow the repository's contribution workflow.
- Enable the versioned Git hooks in local clones with `git config --local core.hooksPath .git-hooks`. The pre-commit hook formats staged Swift files; the commit-msg hook validates Conventional Commit subjects and identity trailers.
- Every AI-assisted commit must include a final trailer: `Assisted-by: <actual model> (<actual tool>)`. Do not guess or misrepresent the model/tool.
- Every Swift, Python, Ruby and shell source (including Fastfile, Gemfile, Brewfile and Git hooks) must carry the following exact four-line header. For Python, Ruby and shell scripts, use `#` instead of `//`. Keep SwiftPM's tools-version declaration and executable script shebangs on the required first line, followed immediately by the header.

  ```swift
  // Software: ouds-ios-devtools
  // SPDX-License-Identifier: MIT
  // SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
  // ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一
  ```

  Verify headers with `python3 Scripts/check_headers.py`.

- Target Apple platforms only. Use macOS runners for every GitHub Actions job, run integration fixtures against the Apple SDK, and avoid portability shims for other operating systems.
- Build and distribute Lint, Assist and Inspector independently. Assist has its own minimal containing app for the XcodeKit extension; Inspector must never embed it or depend on Assist. Only Inspector links the OUDS UI library.
- CI verifies compilation and quality checks. Generate distribution ZIPs and DMGs, sign with Developer ID and notarize only on a maintainer's local Mac via Fastlane. Do not configure distribution signing in CI.
- Keep analyzer functionality in the shared Swift package; clients must not duplicate rules or registry logic.
- Before the first release, remove superseded APIs and configuration instead of adding backward-compatibility paths or tests.
- All review rules must be active and advisory. Do not expose per-project rule enablement, disablement, suppression, or severity overrides. Only operational failures may fail a scan. Keep report filters presentation-only; future strict enforcement requires explicit maintainer approval.
- Preserve the Navigation, Router, Presentation, Domain and Repository client boundaries. Domain use cases depend on domain-owned repository protocols, not concrete filesystem or UI adapters. Compose dependencies at the client entry point; no fabricated navigation stacks for command-line or XcodeKit clients. Keep repository doubles and domain tests framework-independent.
- Verify OUDS APIs against a tagged upstream release. Do not invent token names, component names, or substitutions.
- Distinguish syntax-based findings from resolved semantic facts. Prefer review suggestions over speculative automatic fixes.
- Never send analyzed application code to an external service. No network access at runtime.
- Keep rule identifiers stable, output deterministic, tests representative, and source changes reversible.
- Run available checks and report explicitly which Apple-specific checks could not be performed.
- Do not change upstream OUDS repositories, publish releases, or configure signing secrets without the maintainer's explicit direction.

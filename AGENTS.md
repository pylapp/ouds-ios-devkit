# Repository instructions

- Communicate and write source, comments, documentation and Git commit subjects in English.
- Use small, coherent commits. Work on the default branch when explicitly requested by the maintainer; otherwise follow the repository's contribution workflow.
- Every AI-assisted commit must include a final trailer: `Assisted-by: <actual model> (<actual tool>)`. Do not guess or misrepresent the model/tool.
- Every Swift, Python and Ruby source (including Fastfile, Gemfile and Brewfile) must carry the following exact four-line header. For Python and Ruby, use `#` instead of `//`. Keep SwiftPM's tools-version declaration and executable script shebangs on the required first line, followed immediately by the header.

  ```swift
  // Software: ouds-ios-devtools
  // SPDX-License-Identifier: MIT
  // SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
  // ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一
  ```

  Verify headers with `python3 Scripts/check_headers.py`.

- Target Apple platforms only. Use macOS runners for every GitHub Actions job, run integration fixtures against the Apple SDK, and avoid portability shims for other operating systems.
- Build and distribute Lint, Assist and Inspector independently. Assist has its own minimal containing app for the XcodeKit extension; Inspector must never embed it or depend on Assist. Only Inspector links the OUDS UI library.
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

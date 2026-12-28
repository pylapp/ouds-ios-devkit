# Developer guide

This guide describes how to develop and contribute to OUDS iOS DevTools, an
independent set of tools distributed under the [MIT License](../LICENSE).
It follows the approach of the
[OUDS iOS developer guide](https://github.com/Orange-OpenSource/ouds-ios/blob/5d2350f7dfadf90be7f76198e6d8a91a4c64b2fd/.github/DEVELOP.md).

- [Technical preconditions](#technical-preconditions)
- [Build the tools](#build-the-tools)
- [Documentation](#documentation)
- [Run tests](#run-tests)
- [Developer Certificate of Origin](#developer-certificate-of-origin)
- [Commits, changelog, release notes and versioning](#commits-changelog-release-notes-and-versioning)
- [Prepare a release](#prepare-a-release)
- [Git hooks](#git-hooks)
- [Fastlane and quality checks](#fastlane-and-quality-checks)
- [Update dependencies and the OUDS registry](#update-dependencies-and-the-ouds-registry)
- [CI/CD](#cicd)
- [Use of GenAI](#use-of-genai)
- [Use of bots](#use-of-bots)

## Technical preconditions

Use macOS, with Xcode 26.4 or newer (Swift 6.3 or newer to build all three
tools). The standalone CLI requires Swift 6.0 or newer; Assist and Inspector
target macOS 13 or newer. See the [deployment requirements](../Documentation/macOS.md#requirements)
for the shared Swift package.

Install Homebrew, Ruby 3.3 or newer, Bundler and Python 3, then, from the
repository root:

```sh
brew bundle --file Brewfile
bundle install
git config --local core.hooksPath .git-hooks
bundle exec fastlane lanes
```

The [Brewfile](../Brewfile) lists the development tools; the
[Gemfile](../Gemfile) pins Fastlane. Check the selected Xcode and Swift
toolchains with `xcodebuild -version` and `swift --version`.

Every Swift, Python, Ruby and shell source, including the Fastfile, Gemfile,
Brewfile and hooks, must carry the following header:

```swift
// Software: ouds-ios-devtools
// SPDX-License-Identifier: MIT
// SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
// ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一
```

Use `#` instead of `//` in Python, Ruby and shell files. Keep executable
shebangs and the SwiftPM tools-version declaration on the first line when
required, followed by the header.

## Build the tools

Each tool is an independent product; they share the analysis engine, not the
installed applications.

- [OUDS Lint](../Sources/OUDSLintCLI/README.md): build the Swift package, CLI
  and plugins with `bundle exec fastlane build`, or run
  `swift run ouds-lint --help`.
- [OUDS Assist](../Apps/EditorExtension/README.md): generate its Xcode project
  with `xcodegen generate --spec Apps/EditorExtension/project.yml` and open
  `Apps/EditorExtension/OUDSAssist.xcodeproj`. Build the `OUDSAssist` scheme
  (the minimal containing app with the XcodeKit extension).
- [OUDS Inspector](../Apps/Inspector/README.md): generate its Xcode project
  with `xcodegen generate --spec Apps/Inspector/project.yml` and open
  `Apps/Inspector/OUDSInspector.xcodeproj`. Build the `OUDSInspector` scheme
  (the native dashboard and the only product using the OUDS UI library).

Follow the [architecture guide](../Documentation/Architecture.md) when adding
features: keep navigation, routing, presentation, domain and repository
responsibilities separate, and put shared analysis rules in the core.
Use the [macOS guide](../Documentation/macOS.md) for signing, activation,
debugging and distribution instructions. No signing secrets belong in Git.

## Documentation

Keep the [main README](../README.md) short, and update the individual tool
READMEs and [technical documentation](../Documentation) when behavior changes.
Write source code, comments, documentation and commit subjects in English.

For illustrations, prefer real screenshots of the tools. The
[documentation screenshots workflow](workflows/documentation-screenshots.yml)
can build and capture Assist and Inspector on demand. Review the resulting
artifacts before updating the images in `Documentation/Images` and the
tool READMEs. Do not include private application code or personal data.

## Run tests

From the repository root:

```sh
bundle exec fastlane test_unit jobs:2
bundle exec fastlane test_registry
bundle exec fastlane test_hooks
```

Add regression tests for new rules and fixes. Domain tests should use repository
doubles rather than depending on SwiftUI or XcodeKit. Use the Apple SDK fixture
in [Tests/Fixtures/AppleProject](../Tests/Fixtures/AppleProject) for project and
plugin integration. Verify stable rule IDs and deterministic reports; findings
must remain advisory, with no rule opt-outs or severity overrides.

In addition to automated tests, test Lint against a local Swift project,
activate Assist in Xcode and review an unsaved buffer, and exercise Inspector's
folder selection, findings, report export, appearance and English/French UI.
Unsigned CI builds do not validate installation, signing, extension activation,
sandbox permissions or interactive behavior.

## Developer Certificate of Origin

The [Developer Certificate of Origin (DCO), version 1.1](https://developercertificate.org/)
is a contributor's certification that they have the right to submit their
contribution under the project's open-source license.

Contributors must read the DCO and sign off their own commits when they can
make that certification. Configure your real Git identity and use:

```sh
git commit -s -m "docs: improve the developer guide"
```

Git appends a `Signed-off-by: Name <email>` trailer using the committer's
configured identity. A sign-off is not a cryptographic signature, and an AI
assistant cannot certify the DCO on a human contributor's behalf. Each sign-off
must reflect a genuine certification by the named contributor.

The local commit-message hook checks the syntax of a sign-off when present;
it does not require the trailer. No dedicated DCO bot or CI check is currently
configured.

## Commits, changelog, release notes and versioning

### Conventional Commits

Use [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/).
Keep commits small, coherent and written in English. Use this subject format:

```text
type(optional-scope)!: description
```

The accepted types are `feat`, `fix`, `docs`, `style`, `refactor`, `perf`,
`test`, `build`, `ci`, `chore` and `revert`. Both the scope and the
breaking-change marker (`!`) are optional. Scopes are lowercase ASCII
identifiers, not emoji-based categories. Examples:

```text
feat(lint): detect hardcoded spacing (#123)
fix(assist): preserve the editor selection
docs(inspector): explain installation
refactor(core)!: remove an obsolete API
```

Reference the relevant issue and pull request if they exist. Add a body to
explain the motivation or significant decisions, and describe breaking changes
with a `BREAKING CHANGE:` footer when applicable. Follow the maintainers'
contribution workflow; work directly on the default branch when explicitly
requested.

### Chain of responsibility

Record genuine contributions in commit trailers when relevant:

| Trailer | Purpose |
| --- | --- |
| `Reported-by` | Reported a problem. |
| `Suggested-by` | Suggested a change. |
| `Tested-by` | Tested the change. |
| `Reviewed-by` | Reviewed the change. |
| `Acked-by` | Acknowledged the change. |
| `Co-authored-by` | Contributed to authoring the change. |
| `Signed-off-by` | Certified the contribution under the DCO. |
| `Assisted-by` | Identifies the AI model and tool used. |

Use the exact spelling and `Name <email>` format for identity trailers.
Credit co-authors and only claim reviews, tests, acknowledgments or sign-offs
that actually occurred. Keep AI attribution separate, as explained below.

### Verifying cryptographic signatures

If you cryptographically sign commits with GPG or SSH, you can inspect and
verify the signatures with:

```sh
git log --show-signature
git verify-commit HEAD
```

Verification requires the corresponding trusted public key or SSH verification
configuration. Cryptographic signing is separate from the DCO and is not
currently required by the repository's hooks.

### Release notes and changelog

Follow [Semantic Versioning](https://semver.org/) and
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) when preparing releases.
Document user-facing additions, fixes, removals and breaking changes per tool.
Publish user-facing release notes and artifacts through [GitHub Releases](https://github.com/pylapp/ouds-ios-devkit/releases). See the [roadmap](../ROADMAP.md) for remaining validation work.
See [Prepare a release](#prepare-a-release) for the distribution procedure.

## Prepare a release

Build and distribute each tool independently as a universal macOS artifact
(Apple silicon and Intel). Run the following steps from the repository root
on macOS, with the development prerequisites installed. Packaging, signing and notarization
take place locally, using maintainer-managed certificates; CI only verifies
compilation and runs the development quality checks.

1. Prepare the version and release notes, and verify the quality checks.
2. Optionally validate packaging locally without distribution credentials by
   running the desired packaging lanes with `unsigned:true`, for example
   `bundle exec fastlane package_assist unsigned:true`. These validation-only
   artifacts are written to `dist/unsigned/` and must not be published.
3. With maintainer approval, configure the Developer ID Application certificate,
   development team and notarization keychain profile. Follow the
   [distribution guide](../Documentation/macOS.md#distribution) for the required
   environment variables, signing and notarization instructions. Never commit
   signing credentials.
4. Build the signed release artifacts and generate the SBOM:

   ```sh
   bundle exec fastlane package_lint
   bundle exec fastlane package_assist
   bundle exec fastlane package_inspector
   bundle exec fastlane update_sbom
   bundle exec fastlane check_vulnerabilities fail_on:high
   ```

5. Test the signed artifacts, including installation and Xcode extension
   activation. Publish the approved version tag (for example `4.0.0`) for
   SwiftPM and attach the three packages, their generated SHA-256 checksums
   and the SBOM to the GitHub release. For version 4.0.0:

   - `dist/OUDSLint-4.0.0.zip`
   - `dist/OUDSAssist-4.0.0.dmg`
   - `dist/OUDSInspector-4.0.0.dmg`
   - `SBOM.json`

The packaging lanes sign and notarize the distribution artifacts by default;
they do not create tags or publish releases. Do not publish, sign or notarize
release artifacts without maintainer approval.

## Git hooks

The versioned [Git hooks](../.git-hooks) are local to a clone. Activate them once:

```sh
git config --local core.hooksPath .git-hooks
```

- [pre-commit](../.git-hooks/pre-commit) formats staged Swift files with
  SwiftFormat, preserving unstaged edits and the required headers. If
  SwiftFormat is absent, it warns and continues; actual formatter failures
  abort the commit. The independent Format workflow checks formatting in CI.
- [commit-msg](../.git-hooks/commit-msg) validates Conventional Commit subjects
  and identity trailers. It accepts a non-empty `Assisted-by` value instead
  of an email address.

Inspect staged changes after formatting. Do not bypass these hooks to avoid
fixing an error. Run `bundle exec fastlane test_hooks` after modifying them.
Commits made through remote APIs do not execute local hooks, so their authors
must apply the same checks to the content and message.

## Fastlane and quality checks

The [Fastfile](../fastlane/Fastfile) wraps each command in its own lane.
Run the relevant lanes separately from the repository root with
`bundle exec fastlane <lane>`:

| Lane | Purpose |
| --- | --- |
| `build` | Build the shared Swift package and CLI. |
| `package_lint` | Package the universal standalone CLI as a ZIP. |
| `package_assist` | Package the universal Assist app and Xcode extension as a DMG. |
| `package_inspector` | Package the universal standalone Inspector app as a DMG. |
| `test_unit jobs:2` | Run Swift unit tests. |
| `test_registry` | Test registry generation. |
| `test_packaging` | Test local packaging logic without building or signing artifacts. |
| `test_hooks` | Test the Git hooks. |
| `check_headers` | Check required source headers. |
| `lint` | Run SwiftLint in strict mode on DevTools sources. |
| `format` | Apply SwiftFormat. |
| `check_format` | Check formatting without modifying files. |
| `check_localizables` | Check English and French String Catalogs with SwiftPolyglot. |
| `check_dead_code` | Analyze SwiftPM targets with Periphery. |
| `check_dead_code_inspector` | Analyze the Inspector Xcode project locally. |
| `check_dead_code_assist` | Analyze the Assist Xcode project locally. |
| `update_sbom` | Generate an SPDX software bill of materials with Syft. |
| `check_vulnerabilities fail_on:high` | Scan the generated SBOM with Grype. |

Use `format` before committing source changes and `check_format` to verify
them. Review Periphery's findings before removing code, especially public APIs
and runtime-loaded extension classes. Keep all user-facing String Catalogs
translated in English and French, including the CLI; do not translate rule IDs,
command arguments or machine-readable reports.

SwiftLint's strict mode concerns this repository's own source quality, not
OUDS Lint's advisory findings in consuming projects. The SBOM describes the
independently resolved dependency graphs of the three tools and the development
tooling; vulnerability findings at high or critical severity fail the default
scan. See the [quality guide](../Documentation/Quality.md) for each lane's
details, localizations and generated SBOM artifacts.

## Update dependencies and the OUDS registry

Keep the dependency versions under review in
[Package.swift](../Package.swift), the two XcodeGen specifications and Gemfile.
When upgrading OUDS iOS, use a tagged upstream release and verify public APIs,
the generated registry and curated component/token mappings. Follow the
[registry regeneration procedure](../Documentation/Registry.md) and update
the pinned upstream revision in the Tests workflow where necessary.

Re-run affected tests, app builds, localization checks and the SBOM scan.
Do not invent token values or component substitutions, copy upstream
implementation code into the registry, or silently claim compatibility with
an unsupported OUDS version. Do not modify the upstream repositories.

## CI/CD

GitHub Actions runs exclusively on macOS runners. Checks have separate
workflows and status badges in the main README:

- [Tests](workflows/tests.yml): unit tests, integration tests, registry
  reproducibility and independent unsigned macOS app builds.
- [Lint](workflows/lint.yml): SwiftLint, source headers and Fastfile syntax.
- [Format](workflows/format.yml): formatting and Git hook tests.
- [Localizations](workflows/swiftpolyglot.yml): English and French translations.
- [Dead code](workflows/dead-code.yml): advisory SwiftPM Periphery scan.
- [SBOM](workflows/sbom.yml): dependency inventory and vulnerability scan.
- [Build](workflows/build.yml): independent Release compilation for Apple
  silicon and Intel, without packaging or distribution signing.

Inspect the individual workflow results before considering a change validated.
The two app-specific Periphery lanes can be run locally. Report explicitly
which checks could not be run, especially those requiring Xcode or macOS.
CI does not package, distribution-sign, notarize or publish release artifacts; use the local
Fastlane packaging lanes described in [Prepare a release](#prepare-a-release).

## Use of GenAI

Generative artificial intelligence (GenAI) may assist with code,
documentation, tests, issue work and reviews, but should be used sparingly
and carefully, considering its environmental impact, provenance and licensing.

When a commit includes AI assistance, include a final trailer identifying the
actual large language model (LLM) and product used:

```text
Assisted-by: GPT-6.2 (OpenAI Codex)
```

Use the actual model and tool for each contribution; if the model is not
disclosed, say so and identify the tool rather than inventing a model.
Record the nature of the assistance in the body when useful. For example, an
AI-assisted contribution whose human contributor has certified the DCO might
look like this (illustrative identity only):

```text
test(core): cover an additional review rule (#123)

AI assistance was used to draft the tests; the contributor reviewed the
changes and checked the expected findings.

Signed-off-by: Contributor Name <contributor@example.com>
Assisted-by: GPT-6.2 (OpenAI Codex)
```

The human contributor remains responsible for reviewing the entire diff,
checking correctness, licenses and attribution, running relevant tests and
ensuring compliance with the DCO. An `Assisted-by` trailer is neither a
co-authorship claim nor a DCO sign-off. Never fabricate test results, reviewer
identities or signatures.

Do not provide confidential source code, secrets or personal data to external
AI services. The tools themselves must analyze application code locally,
without uploading it or making network requests at runtime. Verify OUDS APIs
against upstream sources rather than relying on generated guesses.

## Use of bots

Automation may assist with dependency updates, checks and review. Use genuine
bot identities in authorship or review trailers where applicable; do not
invent names, emails or sign-offs, or attribute unverified work to a bot.
Automated commits follow the same Conventional Commits format and quality
checks as other commits, without a dedicated emoji scope. Apply the GenAI
attribution rules if an AI model contributed.

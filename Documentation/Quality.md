# Quality and software composition analysis

The repository provides an independent Fastlane setup inspired by the established
[OUDS iOS Fastfile](https://github.com/Orange-OpenSource/ouds-ios/blob/develop/fastlane/Fastfile).
It runs checks on **this repository's own source and dependencies**, not on the
application projects developers analyze with OUDS Lint.

All quality and integration checks in GitHub Actions run on macOS. The
CLI and SwiftPM integration tests use a single SwiftUI consuming package
that targets macOS 13.

## Setup

On a Mac with Xcode 26.4 or newer (Swift 6.3 or newer for Inspector), Ruby 3.3 or
later, Bundler, Homebrew and Python 3:

```sh
brew bundle --file Brewfile
bundle install
git config --local core.hooksPath .git-hooks
bundle exec fastlane lanes
```

The Fastlane gem is pinned; Homebrew installs the current compatible tool
versions. CI logs the effective versions and publishes the resolved SwiftPM and
Ruby dependency files with the SBOM.

## Git hooks

Inspired by [OUDS iOS](https://github.com/Orange-OpenSource/ouds-ios/tree/develop/.git-hooks),
the repository includes two executable hooks under [`.git-hooks`](../.git-hooks).
Enable them once per local clone using the command in Setup.

- [`pre-commit`](../.git-hooks/pre-commit) runs SwiftFormat with the repository's
  configuration on staged Swift files. It updates the index without overwriting
  partially staged or unstaged work, keeps executable permissions and skips
  deleted files. If SwiftFormat is not installed, it warns and skips formatting;
  formatter failures abort the commit. The independent Format workflow still
  enforces formatting in CI.
- [`commit-msg`](../.git-hooks/commit-msg) checks the
  [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/) subject:
  `type(optional-scope)!: description`. Scope and breaking-change marker `!`
  are optional. The types are `feat`, `fix`, `docs`, `style`, `refactor`,
  `perf`, `test`, `build`, `ci`, `chore` and `revert`; scopes use lowercase
  ASCII identifiers. Example: `feat(lint): add a review rule`.
  Identity trailers use their exact casing and the format `Name <email>`.
  For AI assistance, include `Assisted-by: <actual model> (<actual tool>)`;
  the hook validates a non-empty value without requiring an email address.

The hooks are local to each clone; cloning does not activate them automatically.

## GitHub Actions

Each check runs in an independent macOS workflow on pushes, pull requests
and manual dispatches. Only the required Homebrew tools are installed for each
workflow; a failure in one does not prevent the others from reporting results.

| Workflow | Scope |
| --- | --- |
| [Tests](../.github/workflows/tests.yml) | Swift and Python unit tests (including packaging logic), CLI executable and plugin integration, actual analyzer-to-editor selection tests, standalone app builds and registry reproducibility. |
| [Build](../.github/workflows/build.yml) | Compile the three independent tools in Release configuration for Apple silicon and Intel without producing distribution artifacts. |
| [Lint](../.github/workflows/lint.yml) | SwiftLint, source headers and Fastfile syntax. |
| [Format](../.github/workflows/format.yml) | Read-only SwiftFormat check and Git hook tests. |
| [Localizations](../.github/workflows/swiftpolyglot.yml) | SwiftPolyglot verifies English and French translations in String Catalogs. |
| [Dead code](../.github/workflows/dead-code.yml) | Advisory Periphery scan of SwiftPM targets. |
| [SBOM](../.github/workflows/sbom.yml) | SPDX inventory generation, Grype vulnerability scan and artifact upload. |

The [documentation screenshots workflow](../.github/workflows/documentation-screenshots.yml)
is separate from the quality checks and remains available on demand.
It builds and launches the two application windows on a macOS runner. The
Inspector UI exercises the real project scan, search/rule filters and complete
JSON report export using the fixture package. For Assist, the host renders
its instructions and CI attempts PlugInKit registration of the embedded
extension. Registration is not proof of Xcode activation: enabling the
extension and invoking the editor command in an interactive Xcode session
still require a manual acceptance test.
Distribution packaging, signing and notarization are performed locally using
the [Fastlane packaging lanes](macOS.md#distribution), not by CI.

## Lanes

Run each independent lane from the repository root. There is no aggregate lane;
GitHub Actions invokes the checks individually.

| Command | Behavior |
| --- | --- |
| `bundle exec fastlane build` | Build the Swift package and CLI. |
| `bundle exec fastlane test_unit jobs:2` | Run Swift package unit tests. |
| `bundle exec fastlane test_registry` | Run Python registry generator unit tests. |
| `bundle exec fastlane test_packaging` | Run Python unit tests for packaging logic without credentials or distribution artifacts. |
| `bundle exec fastlane test_hooks` | Test the versioned Git hooks, including real SwiftFormat when installed. |
| `bundle exec fastlane check_headers` | Verify the mandatory source headers. |
| `bundle exec fastlane lint` | Strict SwiftLint; fails on reported violations. |
| `bundle exec fastlane format` | Apply the SwiftFormat baseline to Swift sources. |
| `bundle exec fastlane check_format` | Read-only formatting check; fails on differences. |
| `bundle exec fastlane check_localizables` | Check English and French String Catalog translations and fail on missing or untranslated entries. |
| `bundle exec fastlane check_dead_code` | Periphery scan of SwiftPM targets; advisory findings. |
| `bundle exec fastlane check_dead_code_inspector` | Generate and scan the Inspector project (macOS). |
| `bundle exec fastlane check_dead_code_assist` | Generate and scan the standalone Assist project (macOS). |
| `bundle exec fastlane update_sbom` | Resolve the Swift package and both standalone Xcode projects' dependencies; generate `SBOM.json` in SPDX JSON format with Syft (Xcode required). |
| `bundle exec fastlane check_vulnerabilities fail_on:high` | Run Grype against the SBOM and write `SBOM-vulnerabilities.json`. |

SwiftLint starts with a conservative set of correctness and hygiene rules.
SwiftFormat starts with explicitly selected formatting-only rules; it preserves
the required SPDX/copyright header and the special SwiftPM tools-version line.
These initial policies can be tightened as the project matures.

Periphery retains public API and Objective-C-accessible declarations because
external consumers and runtime-loaded XcodeKit classes may not be visible to a
static analysis. Findings are advisory; do not remove code automatically. Tool
execution failures still fail the lane. The package scan is used in CI; the
two app-specific scans are available locally and require Xcode.

## Localizations

Like OUDS iOS, DevTools uses [SwiftPolyglot](https://github.com/appdecostudio/SwiftPolyglot)
1.1.0 to check String Catalogs (`.xcstrings`). Run:

```sh
bundle exec fastlane check_localizables
```

All project catalogs must have explicit, translated entries for English (`en`)
and French (`fr`). The lane clones the pinned tool into a temporary directory,
builds it with Swift, and checks only tracked or non-ignored project catalogs.
Dependency checkouts and generated resources are excluded. The check fails if
no catalog is found, or if a catalog is invalid, empty, missing a translation
or contains an untranslated entry. SwiftPolyglot checks translation completeness,
not translation quality or whether every source string is localized.

The two macOS interfaces use Xcode-compiled catalogs. The CLI and shared
diagnostics load their bundled catalogs directly so command-line SwiftPM builds
do not need Xcode's String Catalog compiler. English is the fallback language;
JSON reports and rule identifiers are not translated.

## SBOM

Syft catalogs the root Swift package dependencies, both separately resolved
Xcode workspace dependency graphs (only Inspector includes OUDS iOS 4.0.0), and the
repository's Ruby tooling dependencies when the Bundler lockfile is available.
The lane skips build/dependency caches, fixture projects and generated reports.
It verifies that an SPDX document containing both SwiftSyntax and OUDS iOS
was generated before replacing the existing SBOM. The root and both Xcode project inventory lockfiles are uploaded with the SBOM in CI. For headless Xcode builds that do not
write a workspace lockfile, each app's inventory lockfile is exported from
SwiftPM's actual resolved checkout state. These are inventories, not committed
build lockfiles. The analyzer's bundled OUDS registry
remains source-derived metadata rather than a runtime dependency.

Grype uses its vulnerability database and returns a failing status when findings
meet the requested severity threshold or scanning fails. The default threshold
is `high` (configurable via `fail_on:` or `SBOM_FAIL_ON`); this is a policy choice,
not a guarantee that lower-severity findings are harmless. Network access is
needed for dependency resolution and vulnerability database updates, but no
user application code is sent to these tools. Generated reports are ignored by
Git and uploaded as CI artifacts, not pushed as volatile source changes.

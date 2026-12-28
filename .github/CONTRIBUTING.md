# Contributing to OUDS iOS DevTools

Looking to contribute to OUDS Lint, OUDS Assist, OUDS Inspector or the shared
analysis engine? Thank you! Please read these guidelines before submitting
an issue or change.

- [Using the issue tracker](#using-the-issue-tracker)
- [Issues and labels](#issues-and-labels)
- [Bug reports](#bug-reports)
- [Feature requests](#feature-requests)
- [Pull requests](#pull-requests)
- [Code guidelines](#code-guidelines)
- [Commit style](#commit-style)
- [Developer Certificate of Origin](#developer-certificate-of-origin)
- [Review workflow](#review-workflow)
- [LLMs, GitHub bot accounts and AI agents](#llms-github-bot-accounts-and-ai-agents)
- [Guidance regarding use of generative AI](#guidance-regarding-use-of-generative-ai)
- [Bringing evolutions](#bringing-evolutions)
- [License](#license)

> [!IMPORTANT]
> Respect the time and work of other contributors. Follow the
> [Code of Conduct](CODE_OF_CONDUCT.md) and [Code of Conflict](CODE_OF_CONFLICT.md)
> when collaborating. For security vulnerabilities, use the private reporting
> procedure in [SECURITY.md](SECURITY.md).

See the [developer guide](DEVELOP.md) for technical prerequisites, source
headers, Git hooks, commits, attribution, Fastlane lanes and CI workflows.

## Using the issue tracker

Use the [issue tracker](https://github.com/pylapp/ouds-ios-devkit/issues) for
actionable bug reports and feature requests. Search existing issues before
opening a new one, keep discussions on topic and use reactions rather than
posting comments that only express agreement.

Do not post confidential information or application source code that you do
not have permission to share. Keep internal or sensitive discussions in
appropriate private channels. If GitHub Discussions is enabled in the future,
use it for general questions and ideas rather than opening non-actionable issues.

## Issues and labels

Labels help contributors find relevant work:

- `bug`: a reproducible problem.
- `enhancement`: a new feature or improvement.
- `documentation`: changes to documentation.
- `accessibility`: accessibility barriers.
- `help wanted` and `good first issue`: opportunities to help.

See the [complete list of labels](https://github.com/pylapp/ouds-ios-devkit/labels).

## Bug reports

A useful bug report describes a reproducible problem in one of the DevTools.
Before reporting a problem, search existing issues and check whether it still
occurs on the latest `main`.

Include:

1. The affected tool and its version or commit, the OUDS iOS version, macOS
   version, and Xcode or Swift version where applicable.
2. A short description, expected behavior and actual behavior.
3. Steps to reproduce the problem, ideally with a minimal Swift example.
4. Relevant sanitized logs, screenshots or rule IDs.

For incorrect review findings, describe why the suggested token or component
is unsuitable and provide the relevant OUDS API reference if available.
Do not include proprietary source code, secrets or personal data.

## Feature requests

Describe the problem you want to solve, who would benefit, the affected tools,
and a concrete use case. Explain how your proposal fits the
[roadmap](../ROADMAP.md). Discuss substantial changes with maintainers before
investing time in an implementation.

## Pull requests

> [!IMPORTANT]
> Development requires an Apple environment. Follow [DEVELOP.md](DEVELOP.md)
> to install the toolchain and enable the versioned Git hooks.

External contributions normally use a fork and a focused topic branch. The
maintainer may explicitly authorize direct changes to the default branch.

1. Fork the repository, clone your fork and configure the original repository
   as the `upstream` remote:

   ```sh
   git clone https://github.com/<your-username>/ouds-ios-devkit.git
   cd ouds-ios-devkit
   git remote add upstream https://github.com/pylapp/ouds-ios-devkit.git
   git fetch upstream
   git switch -c <topic-branch-name> upstream/main
   git config --local core.hooksPath .git-hooks
   ```

2. Make small, coherent commits, following the [commit style](#commit-style)
   and [DCO](#developer-certificate-of-origin).
3. Update appropriate tests, tool READMEs and technical documentation.
4. Run relevant Fastlane checks and review the resulting diff before pushing.
5. Update your topic branch against the latest upstream `main` when needed,
   then push it to your fork:

   ```sh
   git fetch upstream
   git rebase upstream/main
   git push -u origin <topic-branch-name>
   ```

6. Open a pull request against `main` with a clear title, the motivation for the
   change, related issues, validation results, screenshots if relevant and a
   declaration of AI assistance if used.

The tools are built and distributed independently. Changes to one product
should not require installation of the others.

## Code guidelines

- Write code, comments, documentation and commit subjects in English.
- Preserve the required source headers, use SwiftFormat and run SwiftLint.
- Respect the [architecture](../Documentation/Architecture.md), including
  navigation, router, presentation, domain and repository boundaries.
- Keep shared analysis rules and registry logic in the core. Preserve the
  advisory nature of findings and stable rule IDs.
- Verify OUDS component and token names against the tagged upstream release.
  Do not invent API names or claim unsupported version compatibility.
- Add meaningful tests and keep English and French user-facing localizations
  complete. Ensure the CLI's machine-readable output remains stable.
- Analyze application source code locally; do not introduce runtime network
  access or source uploads.

The [quality guide](../Documentation/Quality.md) describes the configuration
and checks used by this project.

## Commit style

Follow [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/):
`type(optional-scope)!: description`. Use lowercase ASCII scopes, not emoji
scopes, and reference related issues when relevant.

Record genuine contributions using the identity trailers described in
[DEVELOP.md](DEVELOP.md#chain-of-responsibility). For example (illustrative
identities only):

```text
fix(assist): preserve the editor selection (#43)

Explain the issue and the reason for the change.

Tested-by: Tester Name <tester@example.com>
Reviewed-by: Reviewer Name <reviewer@example.com>
Co-authored-by: Coauthor Name <coauthor@example.com>
Signed-off-by: Contributor Name <contributor@example.com>
```

Credit co-authors and people who genuinely reported, suggested, tested,
reviewed or acknowledged a change. Do not invent identities, reviews or
sign-offs. Every AI-assisted commit must also include the required
`Assisted-by` trailer.

## Developer Certificate of Origin

Contributors must read and comply with the
[Developer Certificate of Origin (DCO), version 1.1](https://developercertificate.org/)
and sign off their own commits when they can certify the contribution:

```sh
git commit -s -m "fix(lint): improve a review rule"
```

The sign-off is a personal certification of the right to contribute under
the project's license. It is not a cryptographic signature. No AI assistant
may provide a sign-off on behalf of a person. See the
[developer guide](DEVELOP.md#developer-certificate-of-origin) for details.
There is currently no dedicated, blocking DCO check.

## Review workflow

Changes should be reviewed for correctness, maintainability, tests, privacy,
accessibility and consistency with existing OUDS APIs when relevant. Discuss
and address review feedback before merging.

The independent macOS GitHub Actions workflows check tests and builds, lint,
formatting and Git hooks, English/French localizations, dead code, and the
SBOM and vulnerability inventory. Inspect their results; the absence of an
automated failure is not proof of correct interactive behavior. Test affected
macOS tools on a Mac where appropriate.

Maintainers decide when a change is ready, including changes made directly
on `main`. Do not claim that checks or reviews have occurred when they have
not. Document any checks that could not be run.

## LLMs, GitHub bot accounts and AI agents

Contributions produced with large language models (LLMs) or AI agents must
have an accountable human contributor who reviews the changes. Unreviewed
autonomous submissions are not acceptable. Maintainers may use automation
for project work, provided it follows the same review, quality and
attribution requirements.

Every commit containing AI-assisted work must include a final trailer
identifying the LLM and product used, including documentation or tests:

```text
Assisted-by: GPT-6.2 (OpenAI Codex)
```

Use the actual model and product; if the model is not disclosed, say so rather
than guessing. Also disclose the assistance in the pull request description
if there is one. Attribute genuine bot contributions using the appropriate
trailers. AI attribution is distinct from human co-authorship and DCO
certification.

## Guidance regarding use of generative AI

AI-generated code and other content may be contributed, but require the same
careful human review as any other contribution.

- Make sure the tool's terms permit the contribution under the project's
  license and that any third-party material in its output may be used,
  modified and redistributed. Preserve required license notices and credits.
- Verify generated code, documentation, OUDS APIs and tests yourself. Report
  only checks that actually ran.
- Do not provide proprietary application code, credentials or personal data
  to external AI services. Consider the environmental cost and provenance of
  generated content, and use AI only when useful.

This guidance follows the
[developer guide](DEVELOP.md#use-of-genai) and the
[Linux Foundation's guidance regarding generative AI tools](https://www.linuxfoundation.org/legal/generative-ai).

## Bringing evolutions

OUDS iOS DevTools aims to help developers adopt the design system through
a consistent, maintainable set of tools. Proposals should benefit that
purpose rather than introducing application-specific rules or assumptions.
Discuss changes to the analyzer, registry, token/component suggestions or
tool interfaces with maintainers. Requests to change OUDS itself belong in
the [OUDS iOS upstream repository](https://github.com/Orange-OpenSource/ouds-ios).

## License

By contributing, you agree to license your contribution under the
[MIT License](../LICENSE), subject to any applicable third-party notices.

This guide is adapted from the
[OUDS iOS contribution guide](https://github.com/Orange-OpenSource/ouds-ios/blob/5d2350f7dfadf90be7f76198e6d8a91a4c64b2fd/.github/CONTRIBUTING.md).

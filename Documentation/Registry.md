# Versioned OUDS registry

The first bundled catalog describes the OUDS iOS 4.0.0 release, commit
[f14d9bc78b67922611e062ad3abb721f20ff174a](https://github.com/Orange-OpenSource/ouds-ios/tree/f14d9bc78b67922611e062ad3abb721f20ff174a).
It is generated from public SwiftUI view declarations, public theme types, the
theme contract, semantic token protocol properties, every public raw-token declaration in
the core and brand namespaces, and public extension members of recognized SwiftUI types
from Components, Foundations and ThemesContract. Upstream OUDS iOS is copyright Orange SA and distributed under the MIT
license ([upstream license](https://github.com/Orange-OpenSource/ouds-ios/blob/4.0.0/LICENSE)).

## Where the registry lives

The committed, generated resource is
[`Sources/OUDSDevToolsCore/Resources/registry-4.0.0.json`](../Sources/OUDSDevToolsCore/Resources/registry-4.0.0.json).
All three tools use this same catalog through the shared core.
[`Package.swift`](../Package.swift) declares it as a SwiftPM resource, and
[`Registry.bundled()`](../Sources/OUDSDevToolsCore/Repository/RegistryLoading.swift)
reads it from `Bundle.module` at runtime. It is not downloaded, regenerated or
modified when the user scans a project or opens an editor buffer.

### JSON schema

The top-level fields of the current catalog are:

| Field | Contents for OUDS iOS 4.0.0 |
| --- | --- |
| `schemaVersion` | Registry data-format version (4). |
| `oudsVersion` | Upstream release identifier (4.0.0). |
| `sourceCommit` | Exact upstream commit, so the inventory can be reproduced. |
| `components` | 64 discoverable public SwiftUI component declarations: name and upstream source path. |
| `themes` | 5 public theme types and their source paths. |
| `extensionMembers` | 89 public SwiftUI extension members, including individual overloads. |
| `rawTokenTypes` | 15 raw-token namespaces. |
| `rawTokens` | 726 raw-token declarations, with namespace, name, type, path and resolved value. |
| `tokens` | 1,239 semantic-token declarations, with category, name, type, protocol and source path. |
| `tokenValues` | Reference themes and resolved numeric, color, text and composite values, keyed by semantic token name, theme and context. |

For example, the following is the actual `extensionMembers` entry for the
OUDS `View.shadow` overload:

```json
{
  "extendedType": "View",
  "name": "shadow",
  "kind": "method",
  "signature": "shadow(_ elevation: MultipleElevationCompositeRawToken) -> some View",
  "isStatic": false,
  "parameters": [
    {
      "label": "_",
      "type": "MultipleElevationCompositeRawToken",
      "hasDefault": false
    }
  ],
  "tokenTypes": ["MultipleElevationCompositeRawToken"],
  "sourcePath": "OUDS/Core/Components/Sources/_/Public/Extensions/View+Shadow.swift"
}
```

This catalog is not a compiler symbol graph. It does not record every
declaration relationship or resolve calls in application code. The generator
can describe supported declarations and values without building OUDS; the
shared syntax analyzer consults the resulting inventory when making
version-specific suggestions.

The **registry JSON** (schema 4) is distinct from the **scan report JSON**
(schema 3) exported by Lint or Inspector, which contains findings, project
compatibility, `tokenMatches` and `modifierCandidates`. A project's
optional `.ouds-devtools.json` is a third file used for configuration,
not an API inventory or a report. Assist produces editor line selections
instead of JSON reports.

## Coverage and limits

Registry schema 4 includes 89 public SwiftUI extension members, 67 of them on
`View`. It preserves overloads as separate declaration records, including the
receiver, method/property/initializer kind, static flag, normalized signature,
parameter labels and types, default-argument presence, accepted token types and
source path. Other inventoried receivers are `Shape`, `Divider`, `Color`,
`Font`, `Font.Weight`, `DynamicTypeSize` and `EnvironmentValues`.
For example, the two `View.background` overloads remain distinct.

The extraction is intentionally source-based. It excludes internal directories,
documentation samples, non-public members and local declarations; it does not
resolve compiler types, availability, deprecations, platform conditions or all
possible Swift extension syntax. A public declaration is not proof that an API
is available for every platform or deployment target.

The registry stores names, categories, types, source paths and **resolved
default token values** for Orange, Orange Compact, Sosh and Wireframe.
WhiteLabel remains a discoverable API symbol, but its values are not used
to rank recommendations.

The 4.0.0 inventory contains 726 raw declarations across 15 namespaces and
1,239 semantic declarations across all 13 theme categories. Raw values include
brand palettes and font families, dimensions, borders, opacity, elevation,
effects, grids and color modes. All 726 raw values are resolved.

The semantic value index includes 433 numeric, 664 color, 75 text and 35
composite token names with at least one resolved reference-theme value.
It covers dimensions, spaces, sizes, borders, colors (including chart and
decorative colors), fonts, opacities, elevations, effects, grids and color
modes. Counts refer to distinct value keys, not declaration counts; a token
can be absent or forbidden in a particular theme. All declared getters in the
four reference themes resolve; 32 semantic declaration names have no usable
value in any reference theme (forbidden colors or absent providers). Sosh
and Wireframe do not provide the chart and decorative color getters.
Component-specific tokens
are outside this raw and semantic inventory.

The maintainer-only Python generator resolves simple generated Swift getters
and raw constants (numeric literals, references, base multiplication, strings,
RGBA colors and known typography/elevation constructors). It preserves
light/dark and compact/regular contexts, including composite fields. Unsupported or incomplete expressions are omitted, not inferred from
comments or token names. The values describe the stock upstream providers, not
arbitrary Swift evaluation or custom theme tuning. The registry does not
contain upstream implementation code, component initializers (outside the
recognized extension members), availability, deprecations or every public symbol.

## Regenerate (maintainer-only)

The generator runs independently of the apps and the Swift compiler. It
requires Git and Python 3 and a clean checkout of the upstream OUDS iOS
release. Run the following commands **from the OUDS DevTools repository
root**, not from the upstream OUDS iOS repository.

### 1. Obtain the exact upstream sources

Clone the release into an ignored directory. If this checkout already
exists, use it only after confirming its tag and commit and that it is
unmodified.

```sh
mkdir -p .cache
git clone --branch 4.0.0 --depth 1 \
  https://github.com/Orange-OpenSource/ouds-ios.git .cache/upstream-4.0.0

git -C .cache/upstream-4.0.0 rev-parse HEAD
test "$(git -C .cache/upstream-4.0.0 rev-parse HEAD)" = \
  f14d9bc78b67922611e062ad3abb721f20ff174a
test -z "$(git -C .cache/upstream-4.0.0 status --porcelain)"
```

### 2. Generate the catalog

The entry point is [`Scripts/generate_registry.py`](../Scripts/generate_registry.py).
It orchestrates declaration extraction and uses
[`Scripts/swiftui_extensions.py`](../Scripts/swiftui_extensions.py) for recognized
public SwiftUI extension members and
[`Scripts/resolve_token_values.py`](../Scripts/resolve_token_values.py) for
supported raw and semantic token values.

```sh
python3 Scripts/generate_registry.py .cache/upstream-4.0.0 \
  --version 4.0.0 \
  --output .cache/registry-4.0.0.json
```

The generator obtains `sourceCommit` from the checkout's Git HEAD. When using
an exported source tree instead of a checkout, pass the independently
verified full commit SHA with `--commit`. It writes a deterministic JSON file
and prints the inventory counts. No compilation or Swift toolchain is
required for this generation step.

### 3. Verify and bundle

Generate to a temporary path first, test the generator and compare the result
with the tracked resource:

```sh
python3 -m unittest discover -s Scripts -p test_registry.py
cmp .cache/registry-4.0.0.json \
  Sources/OUDSDevToolsCore/Resources/registry-4.0.0.json
```

For the unchanged release and generator, the two files must be identical.
The [Tests workflow](../.github/workflows/tests.yml) performs this same
byte-for-byte check on macOS against the pinned upstream commit. When a
catalog change is intentional, review the differences and replace the
tracked resource:

```sh
cp .cache/registry-4.0.0.json \
  Sources/OUDSDevToolsCore/Resources/registry-4.0.0.json
```

Rebuild Lint, Assist and Inspector so each product includes the updated
SwiftPM resource. For a local Lint build, for example:

```sh
swift build --product ouds-lint
swift run ouds-lint registry
```

The `registry` command displays the bundled catalog counts; it does not
perform a generation. For the two macOS apps, follow the
[standalone build instructions](macOS.md).

A future upstream release can be generated to a separate file with its own
release and commit, then tested with Lint using `--registry FILE`. Updating
the bundled release also requires updating the SwiftPM resource declaration,
the bundled loader, and the compatibility tests. Validate the curated API
mappings and rules against that release before shipping; merely supplying
a new JSON file does not establish semantic equivalence or complete API
coverage.

## Compatibility

The project scanner recognizes ordinary root and Xcode-workspace
`Package.resolved` locations (including the older nested pin format).
API candidates (including extension signatures) are available only when OUDS
version discovery or an explicit project configuration identifies an exact matching registry. Unversioned pins
and multiple conflicting versions are treated as a mismatch. Version inference
does not inspect arbitrary nested workspaces or resolve dependencies.

Value ranking uses **only the app's reference theme**. The project scanner
looks for stock OUDS theme constructors in the scanned Swift files, including
direct `OUDSThemeableView(theme: SoshTheme())` and simple same-file theme
bindings. It does not resolve arbitrary runtime expressions, custom providers,
or compiler types. If the theme cannot be uniquely identified, an explicit
`oudsTheme` setting can supply the stock reference when no detected theme
contradicts it. Multiple themes, custom providers, unsupported themes
(including WhiteLabel), or conflicting evidence suppress value suggestions
without suppressing findings. This also applies when the theme is outside the
scanned directory. The report records both the detected names and chosen reference.

The Xcode extension only analyzes an active buffer, so it deliberately does not
assert an OUDS version or offer API candidates.

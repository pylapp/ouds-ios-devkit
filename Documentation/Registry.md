# Versioned OUDS registry

The first bundled catalog describes the OUDS iOS 4.0.0 release, commit
[f14d9bc78b67922611e062ad3abb721f20ff174a](https://github.com/Orange-OpenSource/ouds-ios/tree/f14d9bc78b67922611e062ad3abb721f20ff174a).
It is generated from public SwiftUI view declarations, public theme types, the
theme contract, semantic token protocol properties, every public raw-token declaration in
the core and brand namespaces, and public extension members of recognized SwiftUI types
from Components, Foundations and ThemesContract. Upstream OUDS iOS is copyright Orange SA and distributed under the MIT
license ([upstream license](https://github.com/Orange-OpenSource/ouds-ios/blob/4.0.0/LICENSE)).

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

```sh
git clone --branch 4.0.0 --depth 1 https://github.com/Orange-OpenSource/ouds-ios.git /tmp/ouds-ios
python3 Scripts/generate_registry.py /tmp/ouds-ios \
  --version 4.0.0 \
  --output Sources/OUDSDevToolsCore/Resources/registry-4.0.0.json
```

Use a checked-out tag and record the full commit SHA. Rebuild the package to
bundle the result. A future release can be generated to a separate file and
passed to the CLI using `--registry`. Validate curated mappings and rules
with the design-system team before shipping.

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

# Rules (initial review set)

All rules are active and report only non-blocking advisory warnings. They operate on syntax in files that import SwiftUI
or an OUDS module. They are **not** compiler diagnostics or proof of non-compliance.
There is no type resolution, automatic refactoring, arbitrary numeric matching,
or accessibility certification.

| ID | Examples reviewed | Consider |
| --- | --- | --- |
| hardcoded_spacing | `.padding(16)`, `VStack(spacing: 8)`, `Spacer(minLength: 4)` | Semantic spacing |
| hardcoded_color | `.foregroundStyle(.red)`, `Color(red: 1, green: 0, blue: 0)` | Semantic color |
| hardcoded_typography | `.font(.system(size: 24))` | Typography tokens or components |
| hardcoded_border | `.cornerRadius(8)`, `.border(.black, width: 2)` | Border tokens |
| hardcoded_opacity | `.opacity(0.5)` | Opacity tokens |
| hardcoded_elevation | `.shadow(radius: 4)` | Elevation tokens |
| native_button | `Button(...)` | OUDSButton |
| native_toggle | `Toggle(...)` | OUDSSwitch, OUDSSwitchItem |
| native_text_input | `TextField`, `SecureField`, `TextEditor` | OUDSTextInput, OUDSPasswordInput, OUDSTextArea |
| raw_token_usage | `ColorRawTokens.someColor` | Theme semantic token |
| native_link | `Link`, `NavigationLink` | OUDSLink, OUDSNavigationLink |
| native_progress | `ProgressView(...)` | OUDSLinearProgressIndicator, OUDSCircularProgressIndicator |

These mappings were checked against OUDS 4.0.0 public declarations, not against
every overloaded initializer or usage context. A component name is a review
candidate, not a drop-in replacement. Native controls may be appropriate.
Token suggestions use two steps: select the eligible semantic family (for
example, inline padding versus column gap, or content color versus background)
and rank its known default values. Only the best equally relevant candidates
are reported. Numeric comparisons use absolute distance; explicit sRGB colors
use their 8-bit RGBA channel distance. When a token has several values,
ranking minimizes the worst difference across light/dark or compact/regular
contexts **of the detected or explicitly selected app theme**, then the
average difference. No other theme contributes to the score. An exact match
means the compared values agree in every reference context, not that the
token is semantically correct.

The report includes the source literal and the values used in the comparison;
the CLI and Inspector show the matched names and values. System-dependent
SwiftUI named colors (other than black, white and clear), unavailable values,
unsupported color spaces, and composite shadow effects are still reviewed,
but do not receive speculative value-ranked candidates. An explicit theme
selects stock defaults, not custom providers. Assist continues to select
findings in the active buffer without asserting project compatibility.

Known limits: framework names can be shadowed; computed constants, indirect
colors, custom modifiers, and code without a discoverable UI import may be
missed. A modifier with the same spelling on another type can be flagged.
The scanner parses source files, including inactive conditional branches.
Comments and string contents are not scanned as code.

## Configuration

Create `.ouds-devtools.json` in the project root:

```json
{
  "oudsVersion": "4.0.0",
  "oudsTheme": "OrangeTheme",
  "excludedDirectories": []
}
```

All fields are optional and only configure the scope, registry version and
default reference theme of analysis, not the rule set. All rules are always active for the analyzed Swift source.
Findings never cause a scan to fail. If a pinned OUDS version is detected, it must agree
with an explicit version. Conflicting or unknown versions disable API candidates,
but syntax-based review findings still appear. Supported reference themes are
`OrangeTheme`, `OrangeCompactTheme`, `SoshTheme` and `WireframeTheme`. When
`oudsTheme` is omitted, the scanner looks for a unique stock theme in the
scanned Swift source. If detection is ambiguous, unsupported, or conflicts
with the explicit reference, omit value-ranked candidates without disabling
any rule. WhiteLabel is not a reference theme.

Directory exclusions are names, not globs; common generated/dependency directories
and hidden directories are skipped during recursive traversal. Explicit file
inputs are analyzed as provided.

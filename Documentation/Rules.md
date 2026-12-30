# Rules

All rules are active and report only non-blocking advisory warnings. They operate on syntax in files that import SwiftUI, UIKit, AppKit
or an OUDS module. They are **not** compiler diagnostics or proof of non-compliance.
There is no type resolution, automatic refactoring, arbitrary numeric matching,
or accessibility certification.

| ID | Examples reviewed | Consider |
| --- | --- | --- |
| hardcoded_spacing | `.padding(16)`, `VStack(spacing: 8)`, `EdgeInsets(top: 8, ...)` | Semantic spacing |
| hardcoded_color | `.foregroundStyle(.red)`, `Color(red: 1, green: 0, blue: 0)`, `Color(hexadecimalCode: "#FF7900")`, `UIColor(hex: 0xFF7900)` | Semantic color |
| hardcoded_typography | `.font(.system(size: 24, weight: .bold))`, `.font(.title)`, `.font(.custom("Helvetica Neue", size: 16))`, `.tracking(-0.2)`, `.lineSpacing(4)` | Typography tokens or components |
| hardcoded_border | `.cornerRadius(8)`, `.border(.black, width: 2)`, `.stroke(lineWidth: 2)` | Border tokens |
| hardcoded_opacity | `.opacity(0.5)` | Opacity tokens |
| hardcoded_elevation | `.shadow(color: .black.opacity(0.24), radius: 2, x: 0, y: 1)` | Elevation tokens |
| hardcoded_size | `.frame(width: 64, height: 64)` | Size or dimension tokens |
| hardcoded_grid | `Grid(horizontalSpacing: 12)`, `GridItem(.flexible(), spacing: 8)` | Grid or spacing tokens |
| hardcoded_effect | `.blur(radius: 8)` | Effect tokens |
| hardcoded_color_mode | `.preferredColorScheme(.dark)` | Color-mode tokens |
| native_button | `Button(...)` | OUDSButton |
| native_toggle | `Toggle(...)` | OUDSSwitch, OUDSSwitchItem |
| native_text_input | `TextField`, `SecureField`, `TextEditor` | OUDSTextInput, OUDSPasswordInput, OUDSTextArea |
| raw_token_usage | `ColorRawTokens.someColor` | Theme semantic token |
| native_link | `Link`, `NavigationLink` | OUDSLink, OUDSNavigationLink |
| native_progress | `ProgressView(...)` | OUDSLinearProgressIndicator, OUDSCircularProgressIndicator |

In addition to token and component candidates, compatible projects receive
verified OUDS extension signatures when the native call has an applicable
syntax-level mapping. Color modifiers include `foregroundStyle`,
`foregroundColor`, `background` (including its shape overload), `tint`,
`accentColor` and `Shape.fill`. The analyzer also considers `View.shadow`,
`View.font` (including a matching named typography helper), and `View.border`.
The native border and OUDS border signatures differ: the latter also requires
style and radius. Shape-style drop and inner shadows are not equivalent to the
OUDS view elevation modifier. The `View.padding` overload accepts an adaptive
`MultipleSpaceSemanticToken`; it is not suggested alongside scalar fixed
spacing matches.

Modifier signatures and value-ranked tokens are separate review evidence
(`modifierCandidates` and `tokenMatches` in JSON report schema 3). A verified
signature can be suggested without a resolved stock theme; token ranking still
requires a unique supported theme. Overload labels, receiver family and token
parameter types are checked against the selected registry. Unsupported call
shapes (such as multi-style foregrounds and alignment-based backgrounds) are not
presented as drop-in OUDS equivalents. This is syntax-based advisory guidance,
not compiler overload resolution or a source rewrite.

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
unsupported color spaces, asset names and ambiguous eight-digit custom hex
conventions are not assigned invented RGBA values. Explicit six-digit RGB and
the official OUDS `Color(hexadecimalCode:)` RGB/RGBA forms can be compared.
Color-named bindings containing hex literals are also reviewed.

Shadows compare blur and offsets, plus literal color when interpretable;
type styles compare size and an explicit recognized font weight. Composite
matches are approximate if any field is unknown or differs in a reference
context. A line-spacing adjustment is not a line-height token. Generic frame
dimensions, grid spacing with ambiguous axes, forced color schemes, inner shadows and asset/font
names without a known semantic role receive review warnings rather than
arbitrary substitutions. An explicit theme
selects stock defaults, not custom providers. Assist continues to select
findings in the active buffer without asserting project compatibility.

Known limits: framework names can be shadowed; computed constants, indirect
colors, custom modifiers, and code without a discoverable UI import may be
missed. A modifier with the same spelling on another type can be flagged.
The scanner parses source files, including inactive conditional branches.
Comments and arbitrary text strings are not scanned as code; recognized
color literals and font names are inspected in relevant syntax.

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

Directory exclusions are names, not globs; common generated/dependency directories,
hidden directories and symbolic links are skipped during recursive traversal.

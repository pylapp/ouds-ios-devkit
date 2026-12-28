# Rules (initial review set)

All rules default to warnings. They operate on syntax in files that import SwiftUI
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
Token candidates are category examples, not ranked matches or equivalent values.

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
  "disabledRules": ["native_link"],
  "severities": {
    "hardcoded_color": "warning"
  },
  "excludedDirectories": ["Legacy"]
}
```

All fields are optional. Advisory warnings do not fail a scan. A consuming
project can explicitly configure an individual severity as `error` if needed;
there is no global warning escalation option. If a pinned OUDS version is detected, it must agree
with an explicit version. Conflicting or unknown versions disable API candidates,
but syntax-based review findings still appear.

Directory exclusions are names, not globs; common generated/dependency directories
and hidden directories are skipped during recursive traversal. Explicit file
inputs are analyzed as provided.

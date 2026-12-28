# Software: ouds-ios-devtools
# SPDX-License-Identifier: MIT
# SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
# ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

"""Resolve the simple generated default theme getters used in OUDS iOS 4.x.

This is deliberately not a Swift interpreter: unsupported expressions are
omitted. Numeric values and RGBA literals come from executable getter/raw
constant declarations, never from their comments or guessed token names.
"""
import json
import math
import re
from pathlib import Path

REFERENCE_THEMES = ("Orange", "OrangeCompact", "Sosh", "Wireframe")
CATEGORIES = {
    "Border": "borders", "ColorChart": "colorsCharts", "ColorDecorative": "colorsDecorative",
    "ColorMode": "colorModes", "Color": "colors", "Dimension": "dimensions",
    "Effect": "effects", "Elevation": "elevations", "Font": "fonts", "Grid": "grids",
    "Opacity": "opacities", "Size": "sizes", "Space": "spaces",
}
NUMBER = r"[+-]?(?:\d+(?:_\d+)*(?:\.\d+)?|\.\d+)"
IDENTIFIER = r"[A-Za-z_]\w*"
REFERENCE = rf"{IDENTIFIER}(?:\.{IDENTIFIER})?"
RAW = re.compile(r"^\s*(?:public |private |internal )?static let (\w+)\s*:\s*\w+\s*=\s*([^\n]+)", re.M)
PUBLIC_RAW = re.compile(r"^\s*public static let (\w+)\s*:\s*(\w+)\s*=", re.M)
GETTER = re.compile(r"^\s*(?:@objc\s+)?(?:public |open |final )+var (`?\w+`?)\s*:\s*\w+\s*\{\s*([^{}]+?)\s*\}", re.M)
PAIR = re.compile(r'Multiple\w+SemanticToken\((?:"[^"]+", )?(compact|light): (\w+), (regular|dark): (\w+)\)')
NUMERIC_TYPES = {
    "SpaceSemanticToken", "MultipleSpaceSemanticToken", "BorderRadiusSemanticToken", "BorderWidthSemanticToken",
    "OpacitySemanticToken", "FontSizeSemanticToken", "MultipleFontSizeSemanticToken", "FontWeightSemanticToken",
    "FontLineHeightSemanticToken", "MultipleFontLineHeightSemanticToken", "FontLetterSpacingSemanticToken",
    "MultipleFontLetterSpacingSemanticToken", "ElevationBlurSemanticToken", "ElevationXSemanticToken",
    "ElevationYSemanticToken", "SizeSemanticToken", "MultipleSizeSemanticToken", "DimensionSemanticToken",
    "GridSemanticToken", "EffectSemanticToken",
}
COLOR_TYPES = {"ColorSemanticToken", "MultipleColorSemanticToken", "ElevationColorSemanticToken",
               "ElevationMultipleColorSemanticToken"}
TEXT_TYPES = {"BorderStyleSemanticToken", "ColorModeSemanticToken", "MultipleColorModeSemanticToken",
              "FontFamilySemanticToken"}
COMPOSITE_TYPES = {"ElevationCompositeSemanticToken", "MultipleFontCompositeSemanticToken"}
RGBA = re.compile(r"#[a-fA-F0-9]{8}")


def number(expression):
    if re.fullmatch(NUMBER, expression):
        value = float(expression.replace("_", ""))
        return value if math.isfinite(value) else None
    return None


def literal(expression):
    value = number(expression)
    if value is not None:
        return value
    if re.fullmatch(r'"(?:[^"\\]|\\.)*"', expression):
        try:
            text = json.loads(expression)
            return text.upper() if RGBA.fullmatch(text) else text
        except ValueError:
            return None
    return None


def raw_constants(files):
    declarations = {}
    for path in files:
        match = re.fullmatch(r"(\w+RawTokens)\+Values", path.stem)
        if match:
            namespace = match[1]
            for name, expression in RAW.findall(path.read_text(encoding="utf-8")):
                declarations[f"{namespace}.{name}"] = expression.split("//", 1)[0].strip()

    def resolve(key, chain=()):
        if key in chain or key not in declarations:
            return None
        expression = declarations[key]
        value = literal(expression)
        if value is not None:
            return value
        namespace = key.rsplit(".", 1)[0]
        match = re.fullmatch(rf"({REFERENCE})\s*\*\s*({NUMBER})", expression)
        if match:
            base = resolve(match[1] if "." in match[1] else f"{namespace}.{match[1]}", (*chain, key))
            if isinstance(base, float):
                return base * float(match[2].replace("_", ""))
        if re.fullmatch(rf"{IDENTIFIER}(?:\.{IDENTIFIER})?", expression):
            target = expression if "." in expression else f"{namespace}.{expression}"
            return resolve(target, (*chain, key))
        return None

    return {key: value for key in sorted(declarations) if (value := resolve(key)) is not None}


def raw_inventory(root, files):
    values = raw_constants(files)
    result = []
    for path in sorted(files):
        namespace = path.stem.split("+", 1)[0]
        for name, kind in PUBLIC_RAW.findall(path.read_text(encoding="utf-8")):
            key = f"{namespace}.{name}"
            value = values.get(key)
            item = {"namespace": namespace, "name": name, "type": kind,
                    "sourcePath": path.relative_to(root).as_posix()}
            if value is not None:
                item["value"] = str(value)
            result.append(item)
    return sorted(result, key=lambda value: (value["namespace"], value["name"]))


def theme_getters(directory, theme):
    result = {}
    for path in sorted(directory.glob(f"{theme}Theme+*SemanticTokens.swift")):
        suffix = path.stem.split("+", 1)[1]
        category = next((value for key, value in CATEGORIES.items()
                         if suffix in (f"{key}SemanticTokens", f"{key}MultipleSemanticTokens", f"{key}CompositeSemanticTokens")), None)
        if category:
            for name, expression in GETTER.findall(path.read_text(encoding="utf-8")):
                key = f"{category}.{name.strip(chr(96))}"
                if key in result:
                    raise ValueError(f"Ambiguous getter in {theme}: {key}")
                result[key] = re.sub(r"\s+", " ", expression.strip())
    return result


def resolve_theme(getters, raw):
    def resolve(key, chain=()):
        if key in chain or key not in getters:
            return None
        expression = getters[key]
        category = key.split(".", 1)[0]
        value = literal(expression)
        if value is not None:
            return {"default": value}
        if expression in raw:
            return {"default": raw[expression]}
        if expression.startswith("dimensions.") and expression in getters:
            return resolve(expression, (*chain, key))
        if re.fullmatch(IDENTIFIER, expression):
            return resolve(f"{category}.{expression}", (*chain, key))
        pair = PAIR.fullmatch(expression)
        if pair and (pair[1], pair[3]) in (("compact", "regular"), ("light", "dark")):
            a = resolve(f"{category}.{pair[2]}", (*chain, key))
            b = resolve(f"{category}.{pair[4]}", (*chain, key))
            if a and b and set(a) == set(b) == {"default"}:
                return {pair[1]: a["default"], pair[3]: b["default"]}
        # Parse only the upstream composite constructor forms. Every field
        # must resolve to a scalar getter; unknown or forbidden values stay absent.
        if category in ("fonts", "elevations"):
            if category == "fonts":
                inner = r"CT\(size: (\w+), lineHeight: (\w+), weight: (\w+), letterSpacing: (\w+)\)"
                fields = ("size", "lineHeight", "weight", "letterSpacing")
                outer = "MCT"
                contexts = ("compact", "regular")
            else:
                inner = r"ElevationCompositeRawToken\(x: (\w+), y: (\w+), blur: (\w+), color: (\w+)\)"
                fields = ("x", "y", "blur", "color")
                outer = "MultipleElevationCompositeRawToken"
                contexts = ("light", "dark")
            single = re.fullmatch(rf"{outer}\({inner}\)", expression)
            multiple = re.fullmatch(rf"{outer}\({contexts[0]}: {inner}, {contexts[1]}: {inner}\)", expression)
            refs = {"default": single.groups()} if single else (
                dict(zip(contexts, (multiple.groups()[:4], multiple.groups()[4:]))) if multiple else {})
            if refs:
                composite = {}
                for context, members in refs.items():
                    values = {}
                    for field, member in zip(fields, members):
                        resolved = resolve(f"{category}.{member}", (*chain, key))
                        if not resolved or set(resolved) != {"default"}:
                            return None
                        value = resolved["default"]
                        if field == "color":
                            if not isinstance(value, str) or not RGBA.fullmatch(value):
                                return None
                        elif not isinstance(value, float):
                            return None
                        values[field] = str(value)
                    composite[context] = values
                return composite
        return None

    return {key: value for key in sorted(getters) if (value := resolve(key)) is not None}


def token_values(core: Path, tokens: list, theme_names: list):
    reference_themes = [theme for theme in REFERENCE_THEMES if f"{theme}Theme" in theme_names]
    result = {"referenceThemes": [f"{theme}Theme" for theme in reference_themes], "numeric": {}, "colors": {}, "text": {}, "composites": {}}
    base_files = sorted((core / "Tokens/RawTokens/Sources/Values").glob("*RawTokens+Values.swift"))
    for theme in reference_themes:
        root = core / "Themes" / theme / "Sources/Values"
        brand = "Orange" if theme == "OrangeCompact" else theme
        brand_files = sorted((core / "Themes" / brand / "Sources/Values/RawTokens").glob("*RawTokens+Values.swift"))
        resolved = resolve_theme(theme_getters(root / "SemanticTokens", theme), raw_constants(base_files + brand_files))
        for token in tokens:
            key = f"{token['category']}.{token['name']}"
            values = resolved.get(key)
            if not values:
                continue
            if token["type"] in NUMERIC_TYPES and all(isinstance(value, float) for value in values.values()):
                result["numeric"].setdefault(key, {})[f"{theme}Theme"] = values
            elif token["type"] in COLOR_TYPES and all(isinstance(value, str) and RGBA.fullmatch(value) for value in values.values()):
                result["colors"].setdefault(key, {})[f"{theme}Theme"] = values
            elif token["type"] in TEXT_TYPES and all(isinstance(value, str) for value in values.values()):
                result["text"].setdefault(key, {})[f"{theme}Theme"] = values
            elif token["type"] in COMPOSITE_TYPES and all(isinstance(value, dict) for value in values.values()):
                result["composites"].setdefault(key, {})[f"{theme}Theme"] = values
    return result

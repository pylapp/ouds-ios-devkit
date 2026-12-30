#!/usr/bin/env python3
# Software: ouds-ios-devtools
# SPDX-License-Identifier: MIT
# SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
# ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

"""Extract a conservative API inventory from a checked-out OUDS iOS release.

This maintainer-only tool recognizes the public declarations of the current
upstream source layout and resolves supported generated scalar/color getters.
It does not evaluate arbitrary Swift or claim to be a complete compiler symbol graph.
"""
import argparse
import json
from pathlib import Path
import re
import subprocess

from resolve_token_values import raw_inventory, token_values
from swiftui_extensions import extension_members

ROOT = Path("OUDS/Core")
CATEGORIES = {
    "Border": "borders", "ColorChart": "colorsCharts",
    "ColorDecorative": "colorsDecorative", "ColorMode": "colorModes",
    "Color": "colors", "Dimension": "dimensions", "Effect": "effects",
    "Elevation": "elevations", "Font": "fonts", "Grid": "grids",
    "Opacity": "opacities", "Size": "sizes", "Space": "spaces",
}
COMPONENT = re.compile(
    r"^public\s+struct\s+(OUDS\w+)(?:<[^\n]+?>)?\s*:\s*(?:SwiftUI\.)?View\b",
    re.MULTILINE,
)
TOKEN = re.compile(r"^\s*var\s+(`?\w+`?)\s*:\s*(\w+)\s*\{\s*get\s*\}", re.MULTILINE)
PROTOCOL = re.compile(r"^public\s+protocol\s+(\w+)", re.MULTILINE)
RAW = re.compile(r"^(?:@frozen\s+)?public\s+enum\s+(\w+RawTokens)\b", re.MULTILINE)
THEME = re.compile(r"^(?:public|open)\s+(?:final\s+)?class\s+(\w+Theme)\s*:", re.MULTILINE)


def inventory(root: Path, version: str, commit: str) -> dict:
    core = root / ROOT
    contract = core / "ThemesContract/Sources/OUDSTheme/OUDSTheme.swift"
    if not contract.is_file():
        raise ValueError(f"OUDS theme contract not found: {contract}")
    contract_text = contract.read_text(encoding="utf-8")
    components, themes, raw_types, tokens = {}, {}, set(), {}
    for path in sorted((core / "Components/Sources").rglob("OUDS*.swift")):
        if "Internal" in path.relative_to(core).parts:
            continue
        for match in COMPONENT.finditer(path.read_text(encoding="utf-8")):
            name = match[1]
            components[name] = {"name": name, "sourcePath": path.relative_to(root).as_posix()}
    for path in sorted((core / "Themes").glob("*/Sources/*Theme.swift")):
        for match in THEME.finditer(path.read_text(encoding="utf-8")):
            themes[match[1]] = {"name": match[1], "sourcePath": path.relative_to(root).as_posix()}
    raw_declarations = list((core / "Tokens/RawTokens/Sources/Declarations").glob("*.swift"))
    raw_declarations += list((core / "Themes").glob("*/Sources/Declarations/*RawTokens.swift"))
    for path in sorted(raw_declarations):
        raw_types.update(RAW.findall(path.read_text(encoding="utf-8")))
    raw_files = list((core / "Tokens/RawTokens/Sources/Values").glob("*RawTokens+Values.swift"))
    raw_files += list((core / "Themes").glob("*/Sources/Values/RawTokens/*RawTokens+Values.swift"))
    for path in sorted((core / "Tokens/SemanticTokens/Sources/Values").glob("*.swift")):
        source = path.read_text(encoding="utf-8")
        protocol = PROTOCOL.search(source)
        if not protocol:
            continue
        category = next((v for k, v in CATEGORIES.items() if protocol[1].startswith(k)), None)
        if not category or not re.search(r"\bpublic let " + category + r"\s*:", contract_text):
            continue
        for match in TOKEN.finditer(source):
            name, token_type = match.groups()
            name = name.strip("`")
            key = (category, name, token_type)
            tokens[key] = {"category": category, "name": name, "type": token_type,
                           "protocolName": protocol[1], "sourcePath": path.relative_to(root).as_posix()}
    if not all((components, themes, raw_types, tokens)):
        raise ValueError("Empty inventory; check upstream source layout before publishing")
    return {"schemaVersion": 4, "oudsVersion": version, "sourceCommit": commit,
            "components": [components[k] for k in sorted(components)],
            "themes": [themes[k] for k in sorted(themes)],
            "extensionMembers": extension_members(root),
            "rawTokenTypes": sorted(raw_types),
            "rawTokens": raw_inventory(root, raw_files),
            "tokens": [tokens[k] for k in sorted(tokens)],
            "tokenValues": token_values(core, list(tokens.values()), list(themes))}


def render(value, depth=0):
    """Keep record-shaped entries on one line; maintain readable map boundaries."""
    indent = "  " * depth
    if isinstance(value, list):
        if not value:
            return "[]"
        entries = [indent + "  " + json.dumps(item, ensure_ascii=False, separators=(",", ":")) for item in value]
        return "[\n" + ",\n".join(entries) + "\n" + indent + "]"
    if isinstance(value, dict) and value and depth < 3:
        entries = [indent + "  " + json.dumps(key) + ": " + render(item, depth + 1) for key, item in value.items()]
        return "{\n" + ",\n".join(entries) + "\n" + indent + "}"
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("checkout", type=Path, help="Local OUDS iOS repository checkout")
    parser.add_argument("--version", required=True, help="Exact upstream release, e.g. 4.0.0")
    parser.add_argument("--commit", help="Commit SHA for an exported source tree; default: git HEAD")
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    commit = args.commit or subprocess.check_output(
        ["git", "-C", str(args.checkout), "rev-parse", "HEAD"], text=True).strip()
    if not re.fullmatch(r"[a-f0-9]{40}", commit):
        parser.error("--commit must be a full lowercase Git SHA")
    if not re.fullmatch(r"\d+\.\d+\.\d+(?:[-+][\w.-]+)?", args.version):
        parser.error("--version must be an exact release version")
    result = inventory(args.checkout, args.version, commit)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    # Compact, deterministic output with one line per record category.
    args.output.write_text(render(result) + "\n", encoding="utf-8")
    print(f"{len(result['components'])} components, {len(result['tokens'])} semantic token declarations, "
          f"{len(result['themes'])} themes, {len(result['rawTokenTypes'])} raw-token types, "
          f"{len(result['extensionMembers'])} SwiftUI extension members")


if __name__ == "__main__":
    main()

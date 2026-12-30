# Software: ouds-ios-devtools
# SPDX-License-Identifier: MIT
# SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
# ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

"""Conservative source inventory of public SwiftUI extension members."""
import re
from pathlib import Path

# The recognized SwiftUI receivers in the upstream public source layout.
RECEIVERS = {"View", "Shape", "Divider", "Font", "Font.Weight", "Color",
             "DynamicTypeSize", "EnvironmentValues", "Text", "Image", "ViewModifier",
             "EdgeInsets", "Alignment", "Animation"}
EXTENSION = re.compile(
    r"^\s*(?:(public|private|fileprivate|internal|package)\s+)?extension\s+"
    r"((?:SwiftUI\.)?\w+(?:\.\w+)*)\b[^{}\n]*\{", re.MULTILINE)
MEMBER = re.compile(
    r"^[ \t]*(?:@\w+(?:\([^\n]*\))?[ \t]+)*"
    r"(?:(public|private|fileprivate|internal|package)\s+)?"
    r"(?:(static|class)\s+)?(func|init[?!]?|var|let)\b"
    r"(?:[ \t]+(`?\w+`?))?", re.MULTILINE)
TOKEN_TYPE = re.compile(r"\b\w+(?:SemanticToken|RawToken)\b")


def mask(source, strings=True):
    """Blank comments and (optionally) strings, preserving offsets and line breaks."""
    # Consume nested Swift block comments rather than treating a fake
    # declaration after their first closing marker as source.
    pattern = re.compile(r'//|/\*|"""|"(?:\\.|[^"\\])*"')
    parts, offset = [], 0
    while match := pattern.search(source, offset):
        start, end = match.span()
        parts.append(source[offset:start])
        marker = match[0]
        if marker == "//":
            newline = source.find("\n", end)
            end = len(source) if newline == -1 else newline
        elif marker == "/*":
            level = 1
            while level and end < len(source):
                boundary = re.search(r"/\*|\*/", source[end:])
                if not boundary:
                    end = len(source)
                    break
                level += 1 if boundary[0] == "/*" else -1
                end += boundary.end()
        elif marker == '"""':
            closing = source.find('"""', end)
            end = len(source) if closing == -1 else closing + 3
        fragment = source[start:end]
        parts.append(fragment if not strings and marker.startswith('"') else
                     "".join("\n" if c == "\n" else " " for c in fragment))
        offset = end
    parts.append(source[offset:])
    return "".join(parts)


def brace_depth(source):
    depths, depth = [], 0
    for char in source:
        depths.append(depth)
        if char == "{":
            depth += 1
        elif char == "}":
            depth -= 1
    return depths


def signature_end(source, start, property_member):
    """Stop at a declaration body, not at a closure default inside its arguments."""
    parentheses = brackets = 0
    for i in range(start, len(source)):
        char = source[i]
        if char == "(":
            parentheses += 1
        elif char == ")":
            parentheses -= 1
        elif char == "[":
            brackets += 1
        elif char == "]":
            brackets -= 1
        elif parentheses == brackets == 0:
            if char in "{}" or (property_member and char in "=\n"):
                return i
    return None


def normalize(text):
    return " ".join(text.split())



def split_parameters(signature):
    """Split declaration parameters at top-level commas, preserving closures and generics."""
    structural = mask(signature)
    start = structural.find("(")
    if start < 0:
        return []
    stack, pieces, begin = [], [], start + 1
    pairs = {")": "(", "]": "[", "}": "{", ">": "<"}
    for i in range(start + 1, len(structural)):
        char = structural[i]
        if char in "([{<":
            stack.append(char)
        elif char in pairs:
            if stack and stack[-1] == pairs[char]:
                stack.pop()
            elif char == ")" and not stack:
                pieces.append(signature[begin:i])
                break
        elif char == "," and not stack:
            pieces.append(signature[begin:i])
            begin = i + 1
    parameters = []
    for piece in pieces:
        if not piece.strip():
            continue
        header, colon, value = piece.partition(":")
        if not colon:
            return []
        # Builder attributes precede labels; normal Swift parameters have one
        # shared external/internal name or two separate names.
        header = re.sub(r"@\w+(?:\([^)]*\))?\s*", "", header)
        labels = header.split()
        if not labels:
            return []
        parameter_type, equals, _ = value.partition("=")
        parameters.append({"label": labels[0].strip("`"), "type": normalize(parameter_type),
                           "hasDefault": bool(equals)})
    return parameters

def extension_members(root: Path):
    paths = sorted((root / "OUDS/Core/Components/Sources").rglob("*.swift"))
    paths += sorted((root / "OUDS/Foundations/Sources").rglob("*.swift"))
    paths += sorted((root / "OUDS/Core/ThemesContract/Sources").rglob("*.swift"))
    records = {}
    for path in paths:
        if any(part == "Internal" or part.endswith(".docc") for part in path.relative_to(root).parts):
            continue
        source = path.read_text(encoding="utf-8")
        clean = mask(source, strings=False)
        structural = mask(source)
        depths = brace_depth(structural)
        for extension in EXTENSION.finditer(structural):
            access, receiver = extension.groups()
            receiver = receiver.removeprefix("SwiftUI.")
            if receiver not in RECEIVERS or access not in (None, "public") or depths[extension.start()] != 0:
                continue
            end = next((i for i in range(extension.end(), len(structural))
                        if structural[i] == "}" and depths[i] == 1), len(structural))
            for member in MEMBER.finditer(structural, extension.end(), end):
                visibility, static, kind, name = member.groups()
                if depths[member.start()] != 1 or (visibility or access) != "public":
                    continue
                property_member = kind in ("var", "let")
                if kind.startswith("init"):
                    name = "init"
                if not name:
                    continue
                finish = signature_end(structural, member.end(), property_member)
                if finish is None or finish > end:
                    continue
                declaration = normalize(clean[member.start(3):finish])
                declaration = re.sub(r"\(\s+", "(", declaration)
                declaration = re.sub(r"\s+\)", ")", declaration)
                # Keep the declaration without the func/var keyword in display signatures.
                signature = declaration if kind.startswith("init") else declaration[len(kind):].strip()
                if static:
                    signature = static + " " + signature
                parameters = [] if property_member else split_parameters(signature)
                record = {"extendedType": receiver, "name": name.strip("`"),
                          "kind": "property" if property_member else "initializer" if name == "init" else "method",
                          "signature": signature, "isStatic": bool(static),
                          "parameters": parameters,
                          "tokenTypes": sorted({token for p in parameters for token in TOKEN_TYPE.findall(p["type"])}),
                          "sourcePath": path.relative_to(root).as_posix()}
                # Keep conditional declarations from different files; deduplicate identical overloads.
                key = (receiver, signature, record["sourcePath"])
                records[key] = record
    return [records[key] for key in sorted(records)]

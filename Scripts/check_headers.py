# Software: ouds-ios-devtools
# SPDX-License-Identifier: MIT
# SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
# ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

"""Verify required headers in tracked Swift, Python, Ruby and shell sources."""
import subprocess
from pathlib import Path

HEADER = (
    "Software: ouds-ios-devtools",
    "SPDX-License-Identifier: MIT",
    "SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne",
    "✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一",
)


def main() -> int:
    root = Path(__file__).resolve().parents[1]
    paths = subprocess.check_output(
        ["git", "-C", str(root), "ls-files", "-z", "--", "*.swift", "*.py", "*.rb", "*.sh", "Gemfile", "Brewfile", "fastlane/Fastfile",
         ".git-hooks/pre-commit", ".git-hooks/commit-msg"]
    ).decode("utf-8").split("\0")
    count = 0
    failures = []
    for path in filter(None, paths):
        source = root / path
        content = source.read_text(encoding="utf-8").splitlines()
        prefix = "// " if source.suffix == ".swift" else "# "
        expected = [prefix + line for line in HEADER]
        offset = 0
        if source.name == "Package.swift":
            # SwiftPM requires the tools version directive on the first line.
            if not content or not content[0].startswith("// swift-tools-version:"):
                failures.append(f"{path}: missing first-line Swift tools version")
                continue
            offset = 1
        elif content and content[0].startswith("#!"):
            # Executable scripts require the shebang on the first line.
            offset = 1
        if content[offset:offset + len(expected)] != expected:
            failures.append(f"{path}: missing or incorrect source header")
        count += 1
    if failures:
        for failure in failures:
            print(failure)
        return 1
    print(f"Verified source headers in {count} Swift, Python, Ruby and shell files.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

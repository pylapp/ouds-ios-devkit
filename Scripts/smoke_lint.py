#!/usr/bin/env python3
# Software: ouds-ios-devtools
# SPDX-License-Identifier: MIT
# SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
# ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

"""Exercise the actual macOS Lint executable, not a mocked analyzer."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile


def main():
    binary = Path(sys.argv[1]).resolve()

    def run(*args, expected=0):
        result = subprocess.run(
            [str(binary), *map(str, args)], capture_output=True, text=True,
            env={**os.environ, "LC_ALL": "en_US.UTF-8"}, timeout=60)
        if result.returncode != expected:
            raise AssertionError(f"{args}: exit {result.returncode} instead of {expected}\n"
                                 f"{result.stdout}\n{result.stderr}")
        return result.stdout

    with tempfile.TemporaryDirectory(prefix="ouds-lint-smoke-") as directory:
        project = Path(directory)
        config = project / ".ouds-devtools.json"
        source = project / "Example.swift"
        source.write_text(
            'import SwiftUI\n'
            'Text("Foreground").foregroundStyle(.red)\n'
            'Text("Background").background(Color(red: 1, green: 0.4745098039, blue: 0))\n'
            'Text("Shadow").shadow(color: .black, radius: 2, x: 0, y: 1)\n'
            'Text("Native").foregroundStyle(.red, .blue)\n'
            'Text("Clean").foregroundStyle(theme.colors.contentDefault).shadow(theme.elevations.raised)\n',
            encoding="utf-8")
        config.write_text(json.dumps({"oudsVersion": "4.0.0", "oudsTheme": "OrangeTheme"}), encoding="utf-8")

        raw = run("scan", project, "--format", "json")
        report = json.loads(raw)
        assert report["schemaVersion"] == 3 and report["versionStatus"] == "compatible"
        assert report["referenceTheme"] == "OrangeTheme" and report["filesScanned"] == 1
        findings = report["findings"]
        assert {f["line"] for f in findings} == {2, 3, 4, 5}
        assert all(f["severity"] == "warning" for f in findings)

        def modifiers(line):
            return {candidate for f in findings if f["line"] == line for candidate in f["modifierCandidates"]}

        assert any(c.startswith("View.foregroundStyle(") for c in modifiers(2))
        assert any(c.startswith("View.background(") for c in modifiers(3))
        assert any(c.startswith("View.shadow(") for c in modifiers(4))
        assert not modifiers(5)
        assert any(m["name"] == "colors.surfaceBrandPrimary"
                   for f in findings if f["line"] == 3 for m in f["tokenMatches"])
        assert raw == run("scan", project, "--format", "json")
        assert "View.background(" in run("scan", project)
        assert "warning: [hardcoded_color]" in run("scan", project, "--format", "xcode")
        print("Lint: compatible project, modifiers, ranked token evidence, deterministic JSON and text diagnostics passed.")

        config.write_text(json.dumps({"oudsVersion": "3.0.0", "oudsTheme": "OrangeTheme"}), encoding="utf-8")
        mismatch = json.loads(run("scan", project, "--format", "json"))
        assert mismatch["versionStatus"] == "mismatch"
        assert [(f["rule"], f["line"]) for f in mismatch["findings"]] == [(f["rule"], f["line"]) for f in findings]
        assert all(not f["candidates"] and not f["tokenMatches"] and not f["modifierCandidates"]
                   for f in mismatch["findings"])
        print("Lint: incompatible version preserves advisory findings without API candidates.")

        source.write_text('import SwiftUI\nText("Clean").foregroundStyle(theme.colors.contentDefault)\n', encoding="utf-8")
        config.write_text(json.dumps({"oudsVersion": "4.0.0"}), encoding="utf-8")
        assert not json.loads(run("scan", project, "--format", "json"))["findings"]
        run("scan", project / "missing", expected=2)
        print("Lint: token-based code has no findings and missing-directory failure exits with status 2.")


if __name__ == "__main__":
    main()

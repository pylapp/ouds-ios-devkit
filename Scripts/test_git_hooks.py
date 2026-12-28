# Software: ouds-ios-devtools
# SPDX-License-Identifier: MIT
# SPDX-FileCopyrightText: Copyright (c) Pierre-Yves Lapersonne
# ✿✿✿✿ ʕ •ᴥ•ʔ/ ︻デ═一

"""Exercise installed Git hooks in temporary repositories."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


REPOSITORY = Path(__file__).resolve().parents[1]
REAL_FORMATTER = shutil.which("swiftformat")


class GitHooksTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory(prefix="ouds-hooks-test-")
        self.addCleanup(temporary.cleanup)
        self.directory = Path(temporary.name)
        self.root = self.directory / "repo"
        self.root.mkdir()
        self.env = {key: value for key, value in os.environ.items() if not key.startswith("GIT_")}
        self.env["GIT_CONFIG_NOSYSTEM"] = "1"
        self.env["GIT_CONFIG_GLOBAL"] = os.devnull
        self.env["TMPDIR"] = str(self.directory)
        self.git("init", "--quiet")
        self.git("config", "user.name", "Hook Tests")
        self.git("config", "user.email", "hooks@example.com")
        self.git("config", "core.filemode", "true")
        shutil.copytree(REPOSITORY / ".git-hooks", self.root / ".git-hooks")
        shutil.copy2(REPOSITORY / ".swiftformat", self.root / ".swiftformat")
        self.git("config", "--local", "core.hooksPath", ".git-hooks")

    def git(self, *args, check=True):
        return subprocess.run(
            ["git", *args], cwd=self.root, env=self.env, stdout=subprocess.PIPE,
            stderr=subprocess.PIPE, check=check
        )

    def hook(self, name, *args, path=None):
        env = self.env.copy()
        if path is not None:
            env["PATH"] = str(path) + os.pathsep + env["PATH"]
        return subprocess.run(
            [str(self.root / ".git-hooks" / name), *map(str, args)],
            cwd=self.root, env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE
        )

    def message(self, value):
        path = self.directory / "message.txt"
        path.write_text(value, encoding="utf-8")
        return self.hook("commit-msg", path)

    def formatter_double(self):
        """A deterministic formatter used to test Git index behavior and failures."""
        directory = self.directory / "bin"
        directory.mkdir(exist_ok=True)
        executable = directory / "swiftformat"
        executable.write_text(
            "#!/usr/bin/env python3\n"
            "from pathlib import Path\n"
            "import sys\n"
            "p = Path(sys.argv[1])\n"
            "assert sys.argv[2] == '--config' and Path(sys.argv[3]).is_file()\n"
            "if p.name == 'Z-fail.swift': sys.exit(7)\n"
            "p.write_bytes(b'\\n'.join(line.rstrip(b' \\t') for line in p.read_bytes().splitlines()) + b'\\n')\n",
            encoding="utf-8"
        )
        executable.chmod(0o755)
        return directory

    def test_conventional_commit_subjects_and_trailers(self):
        messages = [
            "feat(i18n): localize output\n\nAssisted-by: GPT-6.2 (OpenAI Codex)\n",
            "fix(security)!: remove an unsafe option\n\nBREAKING CHANGE: remove the option\n",
            "ci: split workflows\n\nSigned-off-by: Example Person <person@example.com>\n",
            "docs: update the README\n\nRefs: #12\n# template comment\n",
            "refactor(deprecated): mark an API as deprecated",
        ]
        for message in messages:
            with self.subTest(message=message):
                result = self.message(message)
                self.assertEqual(result.returncode, 0, result.stderr.decode())

    def test_reject_invalid_subjects_and_identity_trailers(self):
        messages = [
            "Update the README\n",
            "feat: \n",
            "chore(🤖): update\n",
            "fix(): update\n",
            "feat(i18n):no space\n",
            "feat: add a rule\n\nassisted-by: GPT-6.2 (OpenAI Codex)\n",
            "feat: add a rule\n\nAssisted-by:  \n",
            "feat: add a rule\n\nSigned-off-by: Example Person\n",
            "feat: add a rule\n\nAssisted-off-by: Example Person\n",
        ]
        for message in messages:
            with self.subTest(message=message):
                self.assertNotEqual(self.message(message).returncode, 0)

    def test_installed_commit_hook_rejects_bad_message(self):
        (self.root / "README.md").write_text("Example\n", encoding="utf-8")
        self.git("add", "README.md")
        self.assertNotEqual(self.git("commit", "-m", "Bad message", check=False).returncode, 0)
        self.git("commit", "-m", "docs: add fixture README")

    def check_staged_formatting(self, formatter_path=None):
        partial = self.root / "Name with space.swift"
        full = self.root / "Fully staged.swift"
        partial.write_bytes(b"let value = 1  \n")
        full.write_bytes(b"let other = 2  \n")
        full.chmod(0o755)
        self.git("add", partial.name, full.name)
        unstaged = b"let value = 3  \n"
        partial.write_bytes(unstaged)

        result = self.hook("pre-commit", path=formatter_path)
        self.assertEqual(result.returncode, 0, result.stderr.decode())
        self.assertEqual(self.git("show", ":" + partial.name).stdout, b"let value = 1\n")
        self.assertEqual(partial.read_bytes(), unstaged)
        self.assertEqual(self.git("show", ":" + full.name).stdout, b"let other = 2\n")
        self.assertEqual(full.read_bytes(), b"let other = 2\n")
        self.assertTrue(self.git("ls-files", "--stage", "--", full.name).stdout.startswith(b"100755 "))

    def test_formats_index_and_preserves_partial_staging(self):
        self.check_staged_formatting(self.formatter_double())

    @unittest.skipUnless(REAL_FORMATTER, "SwiftFormat is not installed")
    def test_real_swiftformat_with_repository_config(self):
        self.check_staged_formatting()

    def test_format_failure_leaves_index_and_working_tree_unchanged(self):
        original = b"let value = 1  \n"
        for name in ("A.swift", "Z-fail.swift"):
            (self.root / name).write_bytes(original)
        self.git("add", "A.swift", "Z-fail.swift")
        before = self.git("write-tree").stdout
        result = self.hook("pre-commit", path=self.formatter_double())
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(self.git("write-tree").stdout, before)
        self.assertEqual((self.root / "A.swift").read_bytes(), original)


if __name__ == "__main__":
    unittest.main()

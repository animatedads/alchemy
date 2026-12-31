"""dev36 (node specification 1.14): preferred.file.exists and write_text.

Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6), plan42-harvest chat,
31 Dec 2026.
"""
import json
import os
import subprocess
import sys
import unittest
from pathlib import Path

import test_plan42_dev33 as base


def write(path, text, *replace):
    args = [base.lit(path), base.lit(text)] + [base.lit(r) for r in replace]
    return {"op": "impl_use", "name": "preferred.file.write_text", "args": args}


def there(path):
    return {"op": "if", "cond": {"op": "impl_use", "name": "preferred.file.exists", "args": [base.lit(path)]},
            "body": [{"op": "output", "expr": base.lit("yes")}], "else_body": [{"op": "output", "expr": base.lit("no")}]}


class Write(base.StreamLines):
    """The folder of the stream_lines tests."""

    def test_new_file_unchanged_text(self):
        for target in base.TARGETS:
            for path, text in ((target + ".txt", "a\r\nb\n caf\u00e9"), ("sub/" + target, ""), (target + " o'b $x", "q")):
                with self.subTest(target=target, path=path):
                    done = base.run(base.spec(there(path), write(path, text), there(path)), target, self.tmp, self.folder)
                    self.assertEqual((done.returncode, done.stdout), (0, "no\nyes\n"), done.stderr)
                    self.assertEqual((self.folder / path).read_bytes(), text.encode())

    def test_replace_must_be_said(self):
        for target in base.TARGETS:
            kept = self.folder / "mixed.txt"
            before = kept.read_bytes()
            for extra in ((), (False,), ("yes",)):
                with self.subTest(target=target, extra=extra):
                    done = base.run(base.spec(write("mixed.txt", "new", *extra)), target, self.tmp, self.folder)
                    self.assertNotEqual(done.returncode, 0)
                    want = "replace is true or false" if extra == ("yes",) else "file exists: mixed.txt"
                    self.assertIn(want, done.stdout + done.stderr)
                    self.assertEqual(kept.read_bytes(), before)
            done = base.run(base.spec(write("mixed.txt", "new", True)), target, self.tmp, self.folder)
            self.assertEqual(done.returncode, 0, done.stderr)
            self.assertEqual(kept.read_bytes(), b"new")
            kept.write_bytes(before)

    def test_nothing_is_written_outside(self):
        os.symlink(Path(self.tmp) / "not_yet.txt", self.folder / "dangling")
        secret = Path(self.tmp) / "secret.txt"
        for path, message in (("../new.txt", "path leaves the folder"), (str(Path(self.tmp) / "new.txt"), "path leaves the folder"),
                              ("out_link", "path leaves the folder"), ("out_dir/new.txt", "path leaves the folder"),
                              ("dangling", "path leaves the folder"), ("none/new.txt", "folder not found: none/new.txt"),
                              ("sub", "file not writable: sub")):
            for target, done in self.both(base.spec(write(path, "x", True))).items():
                with self.subTest(target=target, path=path):
                    self.assertNotEqual(done.returncode, 0, done.stdout)
                    self.assertIn(message, done.stdout + done.stderr)
        self.assertEqual(secret.read_bytes(), b"secret\n")
        self.assertFalse((Path(self.tmp) / "new.txt").exists())
        self.assertFalse((Path(self.tmp) / "not_yet.txt").exists())

    def test_exists(self):
        for path, want in (("mixed.txt", "yes\n"), ("sub", "yes\n"), ("none", "no\n")):
            for target, done in self.both(base.spec(there(path))).items():
                with self.subTest(target=target, path=path):
                    self.assertEqual(done.stdout, want, done.stderr)
        for target, done in self.both(base.spec(there("../secret.txt"))).items():
            with self.subTest(target=target):
                self.assertIn("path leaves the folder", done.stdout + done.stderr)

    def test_validate_an_old_label(self):
        source = Path(self.tmp) / "s.json"
        source.write_text(json.dumps({"spec": "1.0", "module": "s", "nodes": [write("a", "b"), there("a")]}))
        done = subprocess.run([sys.executable, str(base.PLAN42C), str(source), "--validate"], capture_output=True, text=True, timeout=60)
        self.assertTrue(json.loads(done.stdout)["valid"], done.stdout)


def load_tests(loader, tests, pattern):
    return unittest.TestSuite(Write(n) for n in vars(Write) if n.startswith("test_"))


if __name__ == "__main__":
    unittest.main()

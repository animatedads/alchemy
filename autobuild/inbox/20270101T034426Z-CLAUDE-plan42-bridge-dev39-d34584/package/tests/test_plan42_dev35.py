"""dev35 (node specification 1.13): preferred.file.read_lines.

Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6), plan42-harvest chat,
31 Dec 2026.
"""
import json
import subprocess
import sys
import unittest
from pathlib import Path

import test_plan42_dev33 as base

NAME = "preferred.file.read_lines"
ROWS = {"op": "var", "name": "rows"}


def read(path):
    return {"op": "impl_use", "name": NAME, "args": [base.lit(path)], "result": "rows"}


COUNT = {"op": "output", "expr": {"op": "len", "value": ROWS}}


class ReadLines(base.StreamLines):
    """The folder of the stream_lines tests."""

    def test_a_list(self):
        for path, want in (("mixed.txt", "[one]\n[two]\n[]\n[  three ]\n[last]\n5\n"), ("empty.txt", "0\n"),
                           ("in_link", "[inner]\n1\n")):
            for target, done in self.both(base.spec(read(path), base.loop(ROWS), COUNT)).items():
                with self.subTest(target=target, path=path):
                    self.assertEqual((done.returncode, done.stdout), (0, want), done.stderr)

    def test_refusals(self):
        for path, message in (("../secret.txt", "path leaves the folder: ../secret.txt"),
                              ("out_link", "path leaves the folder: out_link"),
                              ("none.txt", "file not found: none.txt"),
                              ("sub", "file not readable: sub"),
                              ("bad.txt", "not UTF-8: bad.txt")):
            for target, done in self.both(base.spec(read(path), base.loop(ROWS))).items():
                with self.subTest(target=target, path=path):
                    self.assertNotEqual(done.returncode, 0, done.stdout)
                    self.assertIn(message, done.stdout + done.stderr)
                    self.assertNotIn("[good]", done.stdout)

    def test_validate_an_old_label(self):
        source = Path(self.tmp) / "s.json"
        source.write_text(json.dumps({"spec": "1.0", "module": "s", "nodes": [read("mixed.txt"), COUNT]}))
        done = subprocess.run([sys.executable, str(base.PLAN42C), str(source), "--validate"], capture_output=True, text=True, timeout=60)
        self.assertTrue(json.loads(done.stdout)["valid"], done.stdout)


def load_tests(loader, tests, pattern):
    return unittest.TestSuite(ReadLines(n) for n in vars(ReadLines) if n.startswith("test_"))


if __name__ == "__main__":
    unittest.main()

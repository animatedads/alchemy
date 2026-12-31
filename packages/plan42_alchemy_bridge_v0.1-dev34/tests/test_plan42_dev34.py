"""dev34 (node specification 1.12): preferred.file.read_text.

Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6), plan42-harvest chat,
31 Dec 2026.
"""
import json
import subprocess
import sys
import unittest
from pathlib import Path

import test_plan42_dev33 as base

NAME = "preferred.file.read_text"


def whole(path):
    return {"op": "impl_use", "name": NAME, "args": [base.lit(path)], "result": "text"}


SHOW = {"op": "output", "expr": {"op": "concat", "left": base.lit("["),
        "right": {"op": "concat", "left": {"op": "var", "name": "text"}, "right": base.lit("]")}}}


class ReadText(base.StreamLines):
    """The folder of the stream_lines tests; only the tests below are run."""

    def test_whole_text_unchanged(self):
        for path in ("mixed.txt", "empty.txt", "o'brien $x.txt", "in_link"):
            want = b"[" + (self.folder / path).read_bytes() + b"]\n"
            for target, done in self.both(base.spec(whole(path), SHOW)).items():
                with self.subTest(target=target, path=path):
                    self.assertEqual((done.returncode, done.stdout.encode()), (0, want), done.stderr)

    def test_refusals(self):
        for path, message in (("../secret.txt", "path leaves the folder: ../secret.txt"),
                              ("out_link", "path leaves the folder: out_link"),
                              ("none.txt", "file not found: none.txt"),
                              ("sub", "file not readable: sub"),
                              ("bad.txt", "not UTF-8: bad.txt")):
            for target, done in self.both(base.spec(whole(path), SHOW)).items():
                with self.subTest(target=target, path=path):
                    self.assertNotEqual(done.returncode, 0, done.stdout)
                    self.assertIn(message, done.stdout + done.stderr)
                    self.assertNotIn("[", done.stdout.split("Plan42")[0])

    def test_validate(self):
        source = Path(self.tmp) / "s.json"
        source.write_text(json.dumps({"spec": "1.0", "module": "s", "nodes": [whole("mixed.txt"), SHOW]}))
        done = subprocess.run([sys.executable, str(base.PLAN42C), str(source), "--validate"], capture_output=True, text=True, timeout=60)
        self.assertTrue(json.loads(done.stdout)["valid"], done.stdout)


def load_tests(loader, tests, pattern):
    own = [n for n in vars(ReadText) if n.startswith("test_")]
    return unittest.TestSuite(ReadText(n) for n in own)


if __name__ == "__main__":
    unittest.main()

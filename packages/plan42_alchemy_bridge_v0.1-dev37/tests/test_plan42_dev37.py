"""dev37 (node specification 1.15): preferred.file.write_tsv.

Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6), plan42-harvest chat,
31 Dec 2026.
"""
import json
import subprocess
import sys
import unittest
from pathlib import Path

import test_plan42_dev33 as base


def tsv(path, rows, *replace):
    args = [base.lit(path), base.lit(rows)] + [base.lit(r) for r in replace]
    return {"op": "impl_use", "name": "preferred.file.write_tsv", "args": args}


class Tsv(base.StreamLines):
    """The folder of the stream_lines tests."""

    def test_the_same_file_on_both(self):
        cases = (([["a", "b c"], ["d", ""], "one cell"], b"a\tb c\nd\t\none cell\n"),
                 ({"pear": "2", "apple": ["x", "y"]}, b"apple\tx y\npear\t2\n"),
                 ([], b""), ([[1, 2]], b"1\t2\n"))
        for n, (rows, want) in enumerate(cases):
            for target in base.TARGETS:
                with self.subTest(target=target, rows=rows):
                    path = f"{target}{n}.tsv"
                    done = base.run(base.spec(tsv(path, rows)), target, self.tmp, self.folder)
                    self.assertEqual(done.returncode, 0, done.stderr)
                    self.assertEqual((self.folder / path).read_bytes(), want)

    def test_refused_and_nothing_written(self):
        cases = (("new.tsv", "a text", "needs a list or a dict"), ("new.tsv", [["a\tb"]], "a tab or a line end"),
                 ("new.tsv", ["a\nb"], "a tab or a line end"), ("new.tsv", [[None]], "a cell is nil"),
                 ("new.tsv", [[["a"]]], "not a single value"), ("../new.tsv", [], "path leaves the folder"),
                 ("mixed.txt", [["x"]], "file exists: mixed.txt"))
        before = (self.folder / "mixed.txt").read_bytes()
        for path, rows, message in cases:
            for target, done in self.both(base.spec(tsv(path, rows))).items():
                with self.subTest(target=target, rows=rows, path=path):
                    self.assertNotEqual(done.returncode, 0, done.stdout)
                    self.assertIn(message, done.stdout + done.stderr)
        self.assertFalse((self.folder / "new.tsv").exists())
        self.assertFalse((Path(self.tmp) / "new.tsv").exists())
        self.assertEqual((self.folder / "mixed.txt").read_bytes(), before)

    def test_replace_when_said(self):
        for target in base.TARGETS:
            with self.subTest(target=target):
                (self.folder / "r.tsv").write_bytes(b"old")
                done = base.run(base.spec(tsv("r.tsv", [["n"]], True)), target, self.tmp, self.folder)
                self.assertEqual(done.returncode, 0, done.stderr)
                self.assertEqual((self.folder / "r.tsv").read_bytes(), b"n\n")

    def test_validate_the_stored_shape(self):
        source = Path(self.tmp) / "s.json"
        source.write_text(json.dumps({"spec": "1.0", "module": "s", "nodes": [
            {"op": "assign", "target": "run_path", "value": base.lit("x")}, {"op": "assign", "target": "lines", "value": base.lit([])},
            {"op": "impl_use", "name": "preferred.file.write_tsv", "args": ["run_path", "lines"]}]}))
        done = subprocess.run([sys.executable, str(base.PLAN42C), str(source), "--validate"], capture_output=True, text=True, timeout=60)
        self.assertTrue(json.loads(done.stdout)["valid"], done.stdout)


def load_tests(loader, tests, pattern):
    return unittest.TestSuite(Tsv(n) for n in vars(Tsv) if n.startswith("test_"))


if __name__ == "__main__":
    unittest.main()

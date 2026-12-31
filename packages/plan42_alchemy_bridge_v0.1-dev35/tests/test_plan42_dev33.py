"""dev33 (node specification 1.11): preferred.file.stream_lines.  The lines of
a UTF-8 file inside the folder the caller names in PLAN42_FILE_ROOT, on
python3 and ooRexx; every other target refuses it.

Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6), plan42-harvest chat,
31 Dec 2026.
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PLAN42C = ROOT / "tools" / "plan42c.py"
REXX = shutil.which("rexx")
NAME = "preferred.file.stream_lines"


def lit(value):
    return {"op": "literal", "value": value}


def use(path, result=None):
    node = {"op": "impl_use", "name": NAME, "args": [path]}
    if result:
        node["result"] = result
    return node


def out(name):
    return {"op": "output", "expr": {"op": "concat", "left": lit("["),
            "right": {"op": "concat", "left": {"op": "var", "name": name}, "right": lit("]")}}}


def loop(source):
    return {"op": "for_each", "var": "line", "in": source, "body": [out("line")]}


def spec(*nodes):
    return {"spec": "1.11", "module": "s", "nodes": list(nodes)}


def compile_(node_spec, target, tmp):
    source = Path(tmp) / "s.json"
    source.write_text(json.dumps(node_spec))
    program = Path(tmp) / ("p.py" if target == "python3" else "p.rex")
    done = subprocess.run([sys.executable, str(PLAN42C), str(source), "--target", target, "-o", str(program)],
                          capture_output=True, text=True, timeout=60)
    return program, done


def run(node_spec, target, tmp, folder):
    program, done = compile_(node_spec, target, tmp)
    if done.returncode:
        raise AssertionError(done.stderr)
    env = dict(os.environ)
    env.pop("PLAN42_FILE_ROOT", None)
    if folder is not None:
        env["PLAN42_FILE_ROOT"] = str(folder)
    command = [sys.executable, str(program)] if target == "python3" else [REXX, str(program)]
    done = subprocess.run(command, capture_output=True, timeout=60, env=env, cwd=tmp)
    done.stdout, done.stderr = done.stdout.decode("utf-8", "replace"), done.stderr.decode("utf-8", "replace")
    return done


TARGETS = ["python3"] + (["oorexx"] if REXX else [])


class StreamLines(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.tmp = self.temp.name
        self.folder = Path(self.tmp) / "data dir"
        (self.folder / "sub").mkdir(parents=True)
        (self.folder / "mixed.txt").write_bytes(b"one\r\ntwo\n\n  three \nlast")
        (self.folder / "empty.txt").write_bytes(b"")
        (self.folder / "o'brien $x.txt").write_bytes("caf\u00e9\n".encode())
        (self.folder / "bad.txt").write_bytes(b"good\nbad \xff\n")
        (self.folder / "sub" / "in.txt").write_bytes(b"inner\n")
        (Path(self.tmp) / "secret.txt").write_bytes(b"secret\n")
        os.symlink(Path(self.tmp) / "secret.txt", self.folder / "out_link")
        os.symlink(Path(self.tmp), self.folder / "out_dir")
        os.symlink("sub/in.txt", self.folder / "in_link")

    def both(self, node_spec, folder="default"):
        folder = self.folder if folder == "default" else folder
        return {t: run(node_spec, t, self.tmp, folder) for t in TARGETS}

    def test_lines(self):
        for path, want in (("mixed.txt", "[one]\n[two]\n[]\n[  three ]\n[last]\n"), ("empty.txt", ""),
                           ("o'brien $x.txt", "[caf\u00e9]\n"), ("sub/in.txt", "[inner]\n"), ("in_link", "[inner]\n")):
            for target, done in self.both(spec(loop(use(lit(path))))).items():
                with self.subTest(target=target, path=path):
                    self.assertEqual((done.returncode, done.stdout), (0, want), done.stderr)

    def test_shapes_of_the_stored_specs(self):
        # free-coder REQ-00018081: a bare string argument names a variable; the
        # call stands in a for_each, in an assign's "value", or has a "result"
        rows = {"op": "var", "name": "rows"}
        named = {"op": "assign", "target": "path", "value": lit("sub/in.txt")}
        shapes = {
            "bare name in for_each": [named, loop(use("path"))],
            "bare name with a result": [named, use("path", "rows"), loop(rows)],
            "as the value of an assign": [{"op": "assign", "target": "rows", "value": use(lit("sub/in.txt"))}, loop(rows)],
            "format": [named, loop(use({"op": "format", "template": "{p}", "args": {"p": {"op": "var", "name": "path"}}}))],
            "in a routine": [{"op": "routine", "name": "show", "params": ["path"], "body": [loop(use("path"))]},
                             {"op": "assign", "target": "done", "value": {"op": "call", "routine": "show", "args": [lit("sub/in.txt")]}}],
        }
        for label, nodes in shapes.items():
            for target, done in self.both(spec(*nodes)).items():
                with self.subTest(target=target, shape=label):
                    self.assertEqual(done.stdout, "[inner]\n", done.stderr)

    def test_a_stored_result_reads_the_same_on_both(self):
        rows = {"op": "var", "name": "rows"}
        node_spec = spec(use(lit("sub/in.txt"), "rows"), loop(rows), loop(rows))
        for target, done in self.both(node_spec).items():
            with self.subTest(target=target):
                self.assertEqual(done.stdout, "[inner]\n[inner]\n", done.stderr)

    def test_only_lf_ends_a_line(self):
        # a CR that no LF follows, a Ctrl-Z and a NUL are part of the line
        (self.folder / "odd.txt").write_bytes(b"a\rb\n\x1ac\x00d\ne\r")
        for target, done in self.both(spec(loop(use(lit("odd.txt"))))).items():
            with self.subTest(target=target):
                self.assertEqual(done.stdout.encode(), b"[a\rb]\n[\x1ac\x00d]\n[e\r]\n", done.stderr)

    def test_stored_then_looped(self):
        node_spec = spec(use(lit("mixed.txt"), "rows"), loop({"op": "var", "name": "rows"}))
        for target, done in self.both(node_spec).items():
            with self.subTest(target=target):
                self.assertEqual(done.stdout, "[one]\n[two]\n[]\n[  three ]\n[last]\n", done.stderr)

    def refused(self, path, message, folder="default"):
        for target, done in self.both(spec(loop(use(lit(path)))), folder).items():
            with self.subTest(target=target, path=path):
                self.assertNotEqual(done.returncode, 0, done.stdout)
                self.assertIn(message, done.stdout + done.stderr)
                self.assertNotIn("secret\n]", done.stdout)
                self.assertNotIn("[secret", done.stdout)

    def test_dot_dot(self):
        self.refused("../secret.txt", "path leaves the folder: ../secret.txt")
        self.refused("sub/../../secret.txt", "path leaves the folder: sub/../../secret.txt")

    def test_absolute(self):
        absolute = str(Path(self.tmp) / "secret.txt")
        self.refused(absolute, "path leaves the folder: " + absolute)

    def test_link_out(self):
        self.refused("out_link", "path leaves the folder: out_link")
        self.refused("out_dir/secret.txt", "path leaves the folder: out_dir/secret.txt")

    def test_no_folder(self):
        self.refused("mixed.txt", "no file folder: set PLAN42_FILE_ROOT", folder=None)

    def test_missing_unreadable_not_utf8(self):
        self.refused("none.txt", "file not found: none.txt")
        self.refused("sub", "file not readable: sub")
        self.refused("bad.txt", "not UTF-8: bad.txt")

    @unittest.skipIf(os.geteuid() == 0, "root reads a file without permission")
    def test_no_permission(self):
        (self.folder / "locked.txt").write_bytes(b"x\n")
        os.chmod(self.folder / "locked.txt", 0)
        self.refused("locked.txt", "file not readable: locked.txt")

    def test_validate_and_other_targets(self):
        source = Path(self.tmp) / "s.json"
        source.write_text(json.dumps(spec(loop(use(lit("mixed.txt"))))))
        done = subprocess.run([sys.executable, str(PLAN42C), str(source), "--validate"], capture_output=True, text=True, timeout=60)
        self.assertTrue(json.loads(done.stdout)["valid"], done.stdout)
        sys.path.insert(0, str(ROOT / "tools"))
        import plan42c
        for target in ("c", "rust", "bash", "classicrexx"):
            self.assertEqual(plan42c.preferred_capability_status(NAME, target), "refused", target)


if __name__ == "__main__":
    unittest.main()

"""Unit tests for csv_check; the module under test is CSV_CHECK_MODULE (a path)
or csv_check beside this file.  MIT licence.  Claude (Opus 5.5), 18 Dec 2026."""
import importlib.util
import os
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
_path = Path(os.environ.get("CSV_CHECK_MODULE", HERE / "csv_check.py"))
_spec = importlib.util.spec_from_file_location("csv_check_under_test", _path)
cc = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(cc)


def write(text):
    fh = tempfile.NamedTemporaryFile("w", suffix=".csv", delete=False, newline="")
    fh.write(text)
    fh.close()
    return fh.name


class CsvCheckTests(unittest.TestCase):
    def test_good_file_reports_ok(self):
        p = write("a,b\n1,2\n3,4\n")
        self.assertEqual(cc.report(p), f"OK {p}: 2 data rows")

    def test_short_row_is_reported_with_line_number(self):
        p = write("a,b,c\n1,2,3\n4,5\n")
        self.assertIn("line 3: 2 fields, header has 3", cc.report(p))

    def test_missing_required_column(self):
        p = write("a,b\n1,2\n")
        self.assertEqual(cc.check(cc.read_rows(p), ["a", "z"]), ["missing column z"])

    def test_empty_file_raises(self):
        p = write("")
        with self.assertRaises(cc.CheckError):
            cc.check(cc.read_rows(p))

    def test_other_delimiter(self):
        p = write("a;b\n1;2\n")
        self.assertEqual(cc.read_rows(p, delimiter=";"), [["a", "b"], ["1", "2"]])


if __name__ == "__main__":
    unittest.main()

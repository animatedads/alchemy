#!/usr/bin/env python3
"""Negative controls must reject broken, shifted or ungranted Grid JOBs."""
import tempfile
from pathlib import Path
from validate_scenario import validate_scenario

original = Path(__file__).with_name("columnar.scn").resolve()
source = original.read_text(encoding="utf-8")
line = next(x for x in source.splitlines() if x.startswith("JOB "))
assert validate_scenario(original) == (1, 1)
mutations = {
    "missing class": line.replace("ColumnarJob.cls ColumnarJob ", "ColumnarJob.cls "),
    "missing data": line.replace("columnar_observations.txt", "no-file.txt"),
    "wrong label": line.replace("UK-RESIDENT 2 5", "US-RESIDENT 2 5"),
    "missing grant": line.replace("grant=NoSQLServerColumnar.cls,NoSQLServer.cls,csvStream.cls,yaml.cls,json.cls,AlchemyObject.cls", "grant=NoSQLServer.cls"),
}
with tempfile.TemporaryDirectory(prefix="nosql-grid-preflight-") as tmp:
    root = Path(tmp)
    for filename in ("ColumnarJob.cls", "columnar_observations.txt"):
        (root / filename).write_bytes((original.parent / filename).read_bytes())
    for label, modified_line in mutations.items():
        path = root / "columnar.scn"
        path.write_text(source.replace(line, modified_line), encoding="utf-8")
        try:
            validate_scenario(path)
        except ValueError as exc:
            print(f"PASS reject {label}: {exc}")
        else:
            raise AssertionError(f"Invalid Grid scenario accepted: {label}")
print("PASS Grid scenario negative controls")

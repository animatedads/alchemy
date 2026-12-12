"""Host gate: verify the exact accepted Time release, not a submission claim."""
import hashlib
import json
import os
from pathlib import Path

root = Path(os.environ["ALCHEMY_REPO_ROOT"])
sid = "20261211T114700Z-CHATGPT-single-time-service-v0101-d44ab0"
receipt = json.loads((root / "autobuild" / "receipts" / (sid + ".json")).read_text())
assert receipt["submission_id"] == sid
assert receipt["status"] == "PASS"
assert receipt["source_commit"] == "82ae4088dfb08ac04a7080bb6afa1ec32650c6e3"
assert receipt["published_tree"] == "packages/single_time_service_v0.10.1"
assert receipt["tree_sha256"] == "4183eb54c23f00e20c37b45d14450f6bcda3e35db0368f760095bccd2b685941"
result = json.loads((root / receipt["result_path"]).read_text())
assert result["status"] == "PASS"
assert {t["name"] for t in result["tests"]} == {"native-core", "python-contracts", "snapshot-tool"}
assert all(t["status"] == "PASS" and t["returncode"] == 0 for t in result["tests"])
pkg = root / receipt["published_tree"]
expected = {
    "src/TimeValidityWindow.cls": "82c733925a3ebaf1123733f64d6dd1c55d7bc9c1115e1d17c419f326619aa693",
    "src/TimeServiceEndpoint.cls": "94163023e353cd12a4511ef1144d97e19462502f8ea15e1cfc8de6cfffb55861",
    "tests/validity_window.rex": "0c746118287244a7b436ff3a1b28fa628170bd5733eec87ffe222734596136b0"
}
for name, digest in expected.items():
    assert hashlib.sha256((pkg / name).read_bytes()).hexdigest() == digest, name
print("PASS accepted v0.10.1 receipt, all host test results, and three exact source/test pins")

"""The private NotNotes stage must match the accepted shared renderer."""
import hashlib
import json
import os
from pathlib import Path

R = Path(__file__).resolve().parents[1]
def test_renderer_exact_accepted_source():
    lock = json.loads((R / "contracts/renderer-lock.json").read_text())
    assert lock["schema"] == "notnotes.windows.renderer-lock/1"
    assert lock["package"] == "wire_ui_windows"
    assert lock["version"] == "0.1-dev14"
    assert len(lock["files"]) == 12
    for path, digest in lock["files"].items():
        assert hashlib.sha256((R / path).read_bytes()).hexdigest() == digest, path
    # The receiver must independently compare against its accepted estate source.
    root = os.environ.get("ALCHEMY_REPO_ROOT")
    assert root, "ALCHEMY_REPO_ROOT required for estate renderer parity"
    accepted = Path(root) / "packages" / (lock["package"] + "_v" + lock["version"])
    for path, digest in lock["files"].items():
        assert hashlib.sha256((accepted / path).read_bytes()).hexdigest() == digest, path
    receipt = Path(root) / "autobuild" / "receipts" / (lock["receipt"] + ".json")
    evidence = json.loads(receipt.read_text())
    assert evidence["status"] == "PASS"
    assert evidence["published_tree"] == "packages/" + accepted.name

def test_native_definition_materialization_validates_utf8():
    host = (R / "src/wire_windows_host.cpp").read_text()
    assert "!wire::validUtf8(line)" in host

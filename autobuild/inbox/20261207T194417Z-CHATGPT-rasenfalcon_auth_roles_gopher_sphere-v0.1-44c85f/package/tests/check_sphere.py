"""Validate article structure and verify actual accepted source provenance."""
import hashlib, json, os
from pathlib import Path

sphere = "rasenfalcon-auth-roles"
base = Path(__file__).resolve().parent.parent
repo = Path(os.environ.get("ALCHEMY_REPO_ROOT", base.parent.parent))
pack = base / "packs" / sphere
meta = json.loads((pack / "00-sphere.json").read_text())
articles = [json.loads(f.read_text()) for f in (pack / "articles").glob("*.json")]
assert meta["kind"] == "sphere" and meta["id"] == sphere
assert set(meta["start_here"]) == {a["id"] for a in articles}
assert len(articles) == 3
for a in articles:
    assert a["sphere"] == sphere and a["version"] == "0.1"
    assert a["invariants"] and a["procedure"] and a["provenance"]
    for p in a["provenance"]:
        f = repo / "packages" / p["artifact"] / p["member"]
        assert f.is_file(), f
        assert hashlib.sha256(f.read_bytes()).hexdigest() == p["sha256"], f
        print("PASS source provenance", p["artifact"], p["member"])
print("PASS canonical Rasen Falcon auth/roles sphere structure and source provenance")

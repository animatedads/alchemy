import json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
for p in root.rglob("*.json"):
    json.loads(p.read_text())
a=json.loads((root/"packs/wire-ui-swing/articles/ref.wire-ui-swing.continuation.json").read_text())
assert a["version"]=="0.3"
assert "Autobuild PASS 64/64" in a["summary"]
assert "Neither verified ResourceRef consumption" in a["summary"]
assert any("3a674f6aaa4d8df445c3b93b58a6e66468145a2a" in x for x in a["procedure"])
print("PASS sphere JSON, accepted renderer and remaining gates; Gopher live load not tested")

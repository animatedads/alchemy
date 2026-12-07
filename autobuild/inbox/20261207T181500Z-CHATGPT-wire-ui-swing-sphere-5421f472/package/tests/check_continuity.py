import json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
for p in root.rglob("*.json"):
    json.loads(p.read_text())
a=json.loads((root/"packs/wire-ui-swing/articles/ref.wire-ui-swing.continuation.json").read_text())
assert a["version"]=="0.2"
assert "unqualified Autobuild" in a["summary"]
assert any("2d6ede37f9c6d373e7037df721452104de749556" in x for x in a["procedure"])
print("PASS sphere JSON and candidate/accepted boundary; Gopher live load not tested")

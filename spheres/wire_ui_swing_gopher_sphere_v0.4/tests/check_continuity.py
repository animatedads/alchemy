import json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
for p in root.rglob("*.json"):
    json.loads(p.read_text())
a=json.loads((root/"packs/wire-ui-swing/articles/ref.wire-ui-swing.continuation.json").read_text())
assert a["version"]=="0.4"
assert "dev16 accepted 66/66" in a["summary"]
assert "actual estate Resource Editor" in a["summary"]
assert any("5cfc7f7095c334373ec2c3100fa0e1c6e1deae65" in x for x in a["procedure"])
print("PASS sphere JSON, renderer qualification boundary and integration gates")

import json
from pathlib import Path
paths=list(Path("packs").rglob("*.json"))+list(Path("profiles").rglob("*.json"))
objs=[json.loads(p.read_text()) for p in paths]
sphere=next(x for x in objs if x.get("kind")=="sphere")
ids={x.get("id") for x in objs}
assert sphere["id"]=="notnotes" and sphere["version"]=="0.5"
assert all(x in ids for x in sphere["start_here"])
assert {"notnotes.recovery","notnotes.security","notnotes.signing","notnotes.estate-service","notnotes.ui"} <= ids
print("NOTNOTES_SPHERE_UI_AND_ESTATE_JSON_PASS",len(paths))

"""Documentation schema and accepted version/provenance continuity."""
import json
from pathlib import Path

root = Path(__file__).resolve().parents[1]
pack = root / "packs/imap-server"
sphere = json.loads((pack / "00-sphere.json").read_text())
policy = json.loads((pack / "01-access-policy.json").read_text())
profile = json.loads((root / "profiles/imap-server.json").read_text())
articles = [json.loads(p.read_text()) for p in (pack / "articles").glob("*.json")]
by_id = {a["id"]: a for a in articles}
receipt = "autobuild/receipts/20261219T234042Z-CHATGPT-imap-dev19-crypto087.json"

assert len(by_id) == len(articles) == 5
assert sphere["version"] == profile["version"] == "0.3"
assert sphere["access_policy"] == policy["id"] and profile["id"] == sphere["id"]
assert all(a["sphere"] == sphere["id"] for a in articles)
assert set(sphere["start_here"]) == set(by_id)
for article in articles:
    assert article["invariants"] and article["implementation"] and article["provenance"]
    assert any("dev20" in p["member"] for p in article["provenance"])
assert any(p["member"] == receipt for p in by_id["imap-server.qualification"]["provenance"])
for article in articles:
    assert all(path.startswith(("packages/oorexx_imap_v0.1-dev19/",
                               "packages/oorexx_smtp_secure_stack_v0.1-dev7.7/","packages/oorexx_imap_v0.1-dev20/","packages/oorexx_smtp_secure_stack_v0.1-dev8.4/"))
               for path in article["implementation"])
qualification = by_id["imap-server.qualification"]
assert qualification["qualification"]["autobuilder"] == "PASS"
assert qualification["qualification"]["production_status"] == "SOURCE_READY_NOT_INSTALLED"
assert qualification["qualification"]["crypto"] == "oorexx_crypto 0.8.7"
assert qualification["qualification"]["mandatory_suites"] == 8
assert qualification["qualification"]["auth_native_failures"] == 0
assert qualification["qualification"]["writable_wire_native_failures"] == 0
assert any("no new RFC822 body" in item for item in by_id["imap-server.shared-membership"]["invariants"])
assert any("does not advertise IDLE" in item for item in by_id["imap-server.native-imaps"]["invariants"])
print("PASS IMAP sphere v0.3: dev20 service, dev19 provenance, native Crypto 0.8.7, auth/TLS and release boundaries")

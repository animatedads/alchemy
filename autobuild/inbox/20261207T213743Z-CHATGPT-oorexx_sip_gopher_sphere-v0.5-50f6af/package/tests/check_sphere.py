import json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
pack=root/'packs/oorexx-sip'
sphere=json.loads((pack/'00-sphere.json').read_text())
policy=json.loads((pack/'01-access-policy.json').read_text())
articles=[json.loads(p.read_text()) for p in (pack/'articles').glob('*.json')]
by_id={a['id']:a for a in articles}
assert len(by_id)==len(articles)
assert sphere['access_policy']==policy['id']
assert all(a['sphere']==sphere['id'] for a in articles)
assert set(sphere['start_here'])<=set(by_id)
assert 'dev20' in by_id['sip.current']['summary']
assert 'ops.sip.dev18-launch-gate' in by_id
print('PASS SIP continuity sphere',len(articles),'articles')

# Prevent a continuity update referring to the historical unversioned tree.
for article in articles:
    for source in article.get('provenance', []):
        member=source.get('member','')
        assert member != 'packages/oorexx_sip' and not member.startswith('packages/oorexx_sip/')
assert 'packages/oorexx_sip_v0.1-dev20/qualification/run_autobuild.sh' in by_id['qual.sip.current']['procedure'][0]
assert any(p['member'].startswith('autobuild/receipts/') for p in by_id['sip.current']['provenance'])
print('PASS versioned SIP provenance and receipt reference')

assert "qual.sip.java-interop" in sphere["start_here"]
assert "BSF4ooRexx" in by_id["qual.sip.java-interop"]["summary"]
assert any("run_java_interop.sh" in p for p in by_id["qual.sip.current"]["procedure"])
print("PASS independent Java test bed and local/remote evidence distinction")

assert any(p["member"] == "autobuild/receipts/20261207T213456Z-CHATGPT-oorexx_sip-v0.1-dev20-734992.json" for p in by_id["sip.current"]["provenance"])
assert "Autobuild-accepted" in by_id["sip.current"]["summary"]

assert "sip.crypto-acceleration" in sphere["start_here"]
assert "Crypto v0.8.5" in by_id["sip.crypto-acceleration"]["summary"]
assert "six" in by_id["qual.sip.java-interop"]["summary"]
print("PASS explicit accelerated backend provenance and Java matrix")

"""Documentation schema and accepted version/provenance continuity."""
import json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
pack=root/'packs/imap-server'
sphere=json.loads((pack/'00-sphere.json').read_text())
policy=json.loads((pack/'01-access-policy.json').read_text())
profile=json.loads((root/'profiles/imap-server.json').read_text())
articles=[json.loads(p.read_text()) for p in (pack/'articles').glob('*.json')]
by_id={a['id']:a for a in articles}
assert len(by_id)==len(articles)==4
assert sphere['access_policy']==policy['id'] and profile['id']==sphere['id']
assert all(a['sphere']==sphere['id'] for a in articles)
assert set(sphere['start_here'])==set(by_id)
for a in articles:
    assert a['invariants'] and a['implementation'] and a['provenance']
    assert any(p['member']=='autobuild/receipts/20261207T222600Z-CHATGPT-imap-dev18-durable-membership.json' for p in a['provenance'])
    assert all(path.startswith(('packages/oorexx_imap_v0.1-dev18/','packages/oorexx_smtp_secure_stack_v0.1-dev7.7/')) for path in a['implementation'])
assert by_id['imap-server.qualification']['qualification']['autobuilder']=='PASS'
assert by_id['imap-server.qualification']['qualification']['production_status']=='SOURCE_READY_NOT_INSTALLED'
assert any('no new RFC822 body' in item for item in by_id['imap-server.shared-membership']['invariants'])
assert any('does not advertise IDLE' in item for item in by_id['imap-server.native-imaps']['invariants'])
print('PASS IMAP sphere: versioned provenance, native auth/TLS, shared body, flags/expunge, production limits')

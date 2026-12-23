import json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
pack=root/'packs/smtp-secure-stack'
sphere=json.loads((pack/'00-sphere.json').read_text())
policy=json.loads((pack/'01-access-policy.json').read_text())
articles=[json.loads(p.read_text()) for p in (pack/'articles').glob('*.json')]
by_id={a['id']:a for a in articles}
assert len(by_id)==len(articles)
assert sphere['access_policy']==policy['id']
assert all(a['sphere']==sphere['id'] for a in articles)
assert set(sphere['start_here'])<=set(by_id)
assert 'Autobuild-accepted SMTP Secure Stack v0.1-dev7.9' in by_id['qual.smtp-secure-stack.current']['summary']
assert any(p['member']=='autobuild/receipts/20261209T195800Z-CHATGPT-oorexx_smtp_secure_stack-v0.1-dev7.9-9e141b.json' for p in by_id['qual.smtp-secure-stack.current']['provenance'])
assert sphere['start_here'][0]=='smtp-secure-stack.mail-duality'
assert sphere['start_here'][1]=='smtp-secure-stack.sending'
assert 'Current: dev9.1' in by_id['qual.smtp-secure-stack.current']['summary']
assert 'dev8.2' in by_id['qual.smtp-secure-stack.current']['summary']
assert 'smtp-secure-stack.internet-delivery' in sphere['start_here']
assert 'smtp-secure-stack.zonal-egress' in sphere['start_here']
assert 'GLOBAL-only' in by_id['smtp-secure-stack.zonal-egress']['summary']
assert 'No actual Gmail' in ' '.join(by_id['smtp-secure-stack.internet-delivery']['invariants'])
assert 'smtp-secure-stack.named-service-demo' in sphere['start_here']
assert any(p['member']=='autobuild/receipts/20261209T232000Z-CHATGPT-oorexx_smtp_grid_demo-v0.1-dev6-520ae3.json' for p in by_id['smtp-secure-stack.named-service-demo']['provenance'])
for a in articles:
    for path in a.get('implementation',[]):
        assert not path.startswith('packages/oorexx_smtp_secure_stack/')
print('PASS SMTP continuity sphere: accepted versioned source, receipt, authority and deployment boundaries')

#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
python3 - "$ROOT" <<'PYCODE'
import hashlib,json,pathlib,sys
root=pathlib.Path(sys.argv[1]); pack=root/'packs'/'photo-survey-world'
s=json.loads((pack/'00-sphere.json').read_text()); assert s['id']=='photo-survey-world' and s['version']=='0.2'
articles={p.stem:json.loads(p.read_text()) for p in (pack/'articles').glob('*.json')}
assert set(s['start_here']) == set(articles)
assert all(a['id']==k and a['sphere']=='photo-survey-world' and a['provenance'] for k,a in articles.items())
b=articles['ref.photo.current-baselines']['baselines']; assert b['photo_world']['development_candidate']=='0.1-dev25'
assert b['maths']['current_estate_source']=='0.21' and b['grid_emulator']['current_estate']=='0.1-dev17'
q=articles['ref.photo.dev25-estate-job']['qualification']; assert 'LOCAL_PASS' in q['native'] and '19' in q['native']
assert q['grid_process_failover'].startswith('PENDING') and q['host_native'].startswith('PENDING')
manifest=root/'qualification'/'MANIFEST.sha256'; seen=set()
for line in manifest.read_text().splitlines():
    digest,rel=line.split(None,1); rel=rel.strip(); assert rel not in seen; seen.add(rel)
    assert hashlib.sha256((root/rel).read_bytes()).hexdigest()==digest,rel
assert seen=={str(p.relative_to(root)) for p in root.rglob('*') if p.is_file() and p!=manifest}, 'manifest must cover all files'
print('PASS photo-survey-world sphere v0.2 continuity and manifest')
PYCODE

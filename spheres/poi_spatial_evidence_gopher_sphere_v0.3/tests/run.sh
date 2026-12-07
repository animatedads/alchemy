#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
python3 - "$ROOT" <<'PY'
import json,hashlib,pathlib,sys
r=pathlib.Path(sys.argv[1]); p=r/'packs/poi-spatial-evidence'
s=json.loads((p/'00-sphere.json').read_text())
assert s['id']=='poi-spatial-evidence' and s['version']=='0.3'
policy=json.loads((p/'01-access-policy.json').read_text()); assert s['access_policy']==policy['id']
profile=json.loads((r/'profiles/poi-spatial-evidence.json').read_text()); assert profile['packs']==['packs/core','packs/poi-spatial-evidence']
articles={f.stem:json.loads(f.read_text()) for f in (p/'articles').glob('*.json')}
assert set(s['start_here'])==set(articles)
for k, a in articles.items():
 assert k==a['id'] and a['kind']=='article' and a['sphere']==s['id'] and a['provenance'] and a['invariants']
 for e in a['provenance']:
  assert len(e['sha256'])==64
  source=r.parents[1]/e['artifact']
  assert source.is_file(), source
  assert hashlib.sha256(source.read_bytes()).hexdigest()==e['sha256'],source
for line in (r/'qualification/MANIFEST.sha256').read_text().splitlines():
 digest,rel=line.split(None,1)
 assert hashlib.sha256((r/rel.strip()).read_bytes()).hexdigest()==digest, rel
print('PASS POI sphere structure, source provenance and manifest')
PY

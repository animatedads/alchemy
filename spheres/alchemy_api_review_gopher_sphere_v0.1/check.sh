set -eu
sha256sum -c MANIFEST.sha256
grep -Fx 'GRID SCENARIO PASS' evidence.txt
python3 - <<'PY'
import json,pathlib
def load(p): return json.loads(pathlib.Path(p).read_text())
profile=load('profiles/alchemy-api-review.json')
root=pathlib.Path(profile['packs'][1])
s=load(root/'00-sphere.json')
assert s['id']==profile['id'] and s['access_policy']==load(root/'01-access-policy.json')['id']
for key in s['start_here']:
 a=load(root/'articles'/(key+'.json'))
 assert a['id']==key and a['sphere']==s['id']
PY

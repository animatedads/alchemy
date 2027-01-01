set -eu
sha256sum -c MANIFEST.sha256
python3 - <<'PY'
import json,pathlib
def load(p): return json.loads(pathlib.Path(p).read_text())
profile=load('profiles/game-mobile.json')
root=pathlib.Path(profile['packs'][1])
s=load(root/'00-sphere.json')
assert s['id']==profile['id'] and s['access_policy']==load(root/'01-access-policy.json')['id']
for key in s['start_here']:
 a=load(root/'articles'/(key+'.json'))
 assert a['id']==key and a['sphere']==s['id']
 assert a['version']==s['version']==profile['version'], key+' is of version '+a['version']
print('SPHERE PASS')
PY

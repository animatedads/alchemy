#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
python3 - "$ROOT" <<'PY'
import hashlib,json,pathlib,sys
root=pathlib.Path(sys.argv[1]); pack=root/'packs'/'photo-survey-world'
sp=json.load(open(pack/'00-sphere.json'))
assert sp['id']=='photo-survey-world'
assert sp['version']=='0.1'
required={'ops.photo.start','arch.photo.authority-map','arch.photo.evidence-model','arch.photo.foreign-providers','arch.photo.indoor-room','ref.photo.current-baselines','ref.photo.source-compatibility-2026-10-29','ref.photo.dev22-camera-translation','ref.photo.qualification','ops.photo.next-work'}
assert required <= set(sp['start_here'])
arts={p.stem:json.load(open(p)) for p in (pack/'articles').glob('*.json')}
# This source-tree test sees only the changed/new articles materialized by git checkout plus existing article set.
assert 'ref.photo.dev22-camera-translation' in arts
start=arts['ops.photo.start']
assert start['current_development_candidate']['sha256']=='bb8242c85da6ff39378b73a640da1401a9e1bcb0832e19899082bf897cd87787'
assert start['last_native_qualified_baseline']['sha256']=='ab63a8fcd453623cc371ccfda71f60588256260251d6f71deb338a6e85b97707'
base=arts['ref.photo.current-baselines']['baselines']
assert base['photo_world']['development_candidate']=='0.1-dev22'
assert base['photo_world']['last_native_qualified']=='0.1-dev21'
assert base['maths']['current_source']=='0.20-candidate'
assert base['maths']['last_canonical_qualified']=='0.19'
assert base['physics_world']['current_canonical']=='0.1-dev50.2'
assert base['python_bridge']['current_adapter']=='alchemy_oorexxpython_upstream_adapter_v0.2'
assert base['grid_emulator']['dev22_applicability'].startswith('NOT_APPLICABLE')
dev22=arts['ref.photo.dev22-camera-translation']
assert dev22['status']=='DEVELOPMENT_CANDIDATE_STATIC_PASS_NATIVE_NOT_RUN'
assert dev22['qualification']['native_oorexx'].startswith('NOT_RUN')
manifest=root/'qualification'/'MANIFEST.sha256'
for line in manifest.read_text().splitlines():
    if not line.strip(): continue
    digest, rel=line.split(None,1); rel=rel.strip()
    assert rel!='qualification/MANIFEST.sha256'
    p=root/rel
    assert p.is_file(), rel
    assert hashlib.sha256(p.read_bytes()).hexdigest()==digest, rel
print('PASS photo-survey-world sphere dev22 continuity contract')
PY

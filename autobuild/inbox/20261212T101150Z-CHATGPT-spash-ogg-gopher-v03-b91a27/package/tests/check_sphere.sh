#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
for f in packs/spash-ogg-seek/00-sphere.json \
         packs/spash-ogg-seek/01-access-policy.json \
         packs/spash-ogg-seek/02-article-ogg.seek.start.json \
         packs/spash-ogg-seek/03-article-ogg.seek.storage.json \
         packs/spash-ogg-seek/04-article-ogg.index.waypoints.json \
         packs/spash-ogg-seek/05-article-ogg.index.snapshot.json \
         profiles/spash-ogg-seek.json; do
  python3 -m json.tool "$f" >/dev/null
done
python3 - <<'PY'
import json
from pathlib import Path
root=Path('packs/spash-ogg-seek')
manifest=json.loads((root/'00-sphere.json').read_text())
articles={}
for p in root.glob('*-article-*.json'):
    a=json.loads(p.read_text())
    if a['id'] in articles: raise SystemExit('FAIL duplicate article id')
    if a['sphere']!='spash-ogg-seek' or a['version']!='0.3': raise SystemExit('FAIL article authority/version')
    articles[a['id']]=a
if set(manifest['start_here']) != set(articles):
    raise SystemExit('FAIL unresolved Gopher start reference')
print('PASS Gopher v0.3 article references and JSON')
PY

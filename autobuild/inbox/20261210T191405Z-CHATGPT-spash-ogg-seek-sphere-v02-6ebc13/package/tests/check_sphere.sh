#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
for f in packs/spash-ogg-seek/00-sphere.json \
         packs/spash-ogg-seek/01-access-policy.json \
         packs/spash-ogg-seek/02-article-ogg.seek.start.json \
         packs/spash-ogg-seek/03-article-ogg.seek.storage.json \
         packs/spash-ogg-seek/04-article-ogg.index.waypoints.json \
         profiles/spash-ogg-seek.json; do
    python3 -m json.tool "$f" >/dev/null
done
echo 'PASS Gopher v0.2 sphere JSON parse'

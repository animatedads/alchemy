#!/bin/sh
# Reuse the tested v0.25 head-parented hair overlay; keep previous versions intact.
set -eu
cd "$(dirname "$0")"
[ ! -e player ] || { echo 'Prepared v0.27 player exists; refusing overwrite'; exit 2; }
base=../performance_slam_v0.25
[ -f "$base/player/body_player.js" ] || { echo "Prepare v0.25 first with the authorised hair pack"; exit 2; }
[ -s tracks/ph.json ] || { echo "Run rebuild.sh first"; exit 2; }
tmp=$(mktemp -d .player.XXXXXX)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
cp -a "$base/player/." "$tmp/"
cp tracks/ph.json "$tmp/ph.json"
cp ../performance_slam_v0.23/performance_slam_v0.23_gesture_preparation/tracks/ph.json "$tmp/ph_before.json"
node - "$tmp/body_player.js" <<'NODE'
const fs=require('fs'),p=process.argv[2];
let s=fs.readFileSync(p,'utf8');
for(const [a,b] of [
 ["auditBefore?'DIAGNOSTIC UNSAFE: Adventures and Naps':track.characterParameters?.name||'Trajectory-qualified'","profile==='an'?(auditBefore?'DIAGNOSTIC UNSAFE: Measured Presenter':'Measured Presenter'):'Expressive Presenter'"],
 ["id==='an'?'Adventures and Naps':'Phoebe'","id==='an'?'Measured Presenter':'Expressive Presenter'"]
]){if(!s.includes(a))throw Error('Unexpected v0.25 overlay');s=s.replace(a,b)}
fs.writeFileSync(p,s);
NODE
mv "$tmp" player
trap - EXIT HUP INT TERM
echo 'Run rexx serve.rex in player; profile=ph, trial=before compares v0.23.'

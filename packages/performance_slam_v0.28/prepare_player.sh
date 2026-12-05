#!/bin/sh
# Compare against v0.27, with exactly the same test character and hair.
set -eu
cd "$(dirname "$0")"
[ ! -e player ] || { echo 'Prepared v0.28 player exists; refusing overwrite'; exit 2; }
[ -s tracks/ph.json ] || { echo 'Rebuild v0.28 first'; exit 2; }
[ -s ../performance_slam_v0.27/tracks/ph.json ] || { echo 'Rebuild v0.27 baseline first'; exit 2; }
base=../performance_slam_v0.25
[ -f "$base/player/body_player.js" ] || { echo 'Prepare v0.25 with authorised local assets first'; exit 2; }
tmp=$(mktemp -d .player.XXXXXX)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
cp -a "$base/player/." "$tmp/"
cp tracks/ph.json "$tmp/ph.json"
cp ../performance_slam_v0.27/tracks/ph.json "$tmp/ph_before.json"
node - "$tmp/body_player.js" <<'NODE'
const fs=require('fs'),p=process.argv[2];let s=fs.readFileSync(p,'utf8');
for(const [a,b] of [
 ["auditBefore?'DIAGNOSTIC UNSAFE: Adventures and Naps':track.characterParameters?.name||'Trajectory-qualified'","profile==='an'?(auditBefore?'DIAGNOSTIC UNSAFE: Measured Presenter':'Measured Presenter'):'Expressive Presenter'"],
 ["id==='an'?'Adventures and Naps':'Phoebe'","id==='an'?'Measured Presenter':'Expressive Presenter'"]
]){if(!s.includes(a))throw Error('Unexpected v0.25 overlay');s=s.replace(a,b)}
fs.writeFileSync(p,s);
NODE
mv "$tmp" player
trap - EXIT HUP INT TERM
echo 'Run rexx serve.rex in player; trial=before compares v0.27.'

#!/bin/sh
# Compare a feedback-qualified candidate with the exact prior cohort trial.
set -eu
[ "$#" -eq 1 ] || { echo 'Usage: prepare_player.sh selected-qualified-track'; exit 2; }
track=$(realpath "$1")
cd "$(dirname "$0")"
base=../performance_slam_v0.25
[ ! -e player ] || { echo 'Refusing overwrite of prepared player'; exit 2; }
[ -f "$base/player/body_player.js" ] || { echo 'Prepare v0.25 with locally authorised rig and hair'; exit 2; }
tmp=$(mktemp -d .player.XXXXXX)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
cp -a "$base/player/." "$tmp/"
cp "$track" "$tmp/ph.json"
cp ../performance_slam_v0.28/tracks/ph.json "$tmp/ph_before.json"
node - "$tmp/body_player.js" <<'NODE'
const fs=require('fs'),p=process.argv[2];let s=fs.readFileSync(p,'utf8');
for(const [a,b] of [
 ["auditBefore?'DIAGNOSTIC UNSAFE: Adventures and Naps':track.characterParameters?.name||'Trajectory-qualified'","profile==='an'?'Measured Presenter':'Expressive Presenter'"],
 ["id==='an'?'Adventures and Naps':'Phoebe'","id==='an'?'Measured Presenter':'Expressive Presenter'"]
]){if(!s.includes(a))throw Error('Unexpected v0.25 overlay');s=s.replace(a,b)}
fs.writeFileSync(p,s);
NODE
mv "$tmp" player
trap - EXIT HUP INT TERM
echo 'A/B player ready: ?profile=ph&trial=before (v0.28) or ?profile=ph (v0.30)'

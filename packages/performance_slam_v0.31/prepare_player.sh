#!/bin/sh
set -eu
[ "$#" -eq 3 ] || { echo 'Usage: prepare_player.sh baseline learned aligned-audio'; exit 2; }
before=$(realpath "$1");after=$(realpath "$2");wave=$(realpath "$3")
cd "$(dirname "$0")"
[ ! -e player ] || { echo 'Refusing to overwrite prepared player';exit 2; }
base=../performance_slam_v0.25/player
[ -f "$base/body_player.js" ] || { echo 'Prepare v0.25 using authorised local assets';exit 2; }
tmp=$(mktemp -d .player.XXXXXX)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
cp -a "$base/." "$tmp/"
cp "$before" "$tmp/ph_before.json";cp "$after" "$tmp/ph.json";cp "$wave" "$tmp/audio.wav"
# Do not expose reference performer identities in a character's display label.
node - "$tmp/body_player.js" <<'NODE'
const fs=require('fs'),p=process.argv[2];let s=fs.readFileSync(p,'utf8');
for(const [a,b] of [
 ["auditBefore?'DIAGNOSTIC UNSAFE: Adventures and Naps':track.characterParameters?.name||'Trajectory-qualified'","'Expressive Presenter'"],
 ["id==='an'?'Adventures and Naps':'Phoebe'","id==='an'?'Measured Presenter':'Expressive Presenter'"]
]){if(!s.includes(a))throw Error('Unexpected v0.25 overlay');s=s.replace(a,b)}
fs.writeFileSync(p,s);
NODE
mv "$tmp" player
trap - EXIT HUP INT TERM
echo 'A/B ready: same captured motion, separately qualified learned articulation'

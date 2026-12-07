#!/bin/sh
# All paths must be local, with no whitespace (the ooRexx command's arg contract).
# Keep data in an access-controlled local directory, never the public repo.
set -eu
[ "$#" -eq 10 ] || { echo 'Usage: apply_articulation.sh track library evaluation engine-evaluation alignment profile audio16k transcript output evidence'; exit 2; }
track=$1;library=$2;evaluation=$3;engine=$4;alignment=$5;profile=$6;wave=$7;text=$8;output=$9;evidence=${10}
node - "$alignment" "$wave" "$text" "$engine" "$library" <<'NODE'
const fs=require('node:fs'),crypto=require('node:crypto');
const [a,w,t,e,l]=process.argv.slice(2),p=JSON.parse(fs.readFileSync(a));
const hash=f=>crypto.createHash('sha256').update(fs.readFileSync(f)).digest('hex');
if(JSON.parse(fs.readFileSync(e)).librarySha256!==hash(l))throw Error('Engine evidence is not attached to this library');
if(p.audioSha256!==hash(w)||p.transcriptSha256!==hash(t))throw Error('Alignment is not for this target audio/transcript');
NODE
root=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
export REXX_PATH="$root/code:${REXX_PATH:-}"
rexx "$root/code/apply_articulation.rex" "$track" "$library" "$evaluation" "$engine" "$alignment" "$profile" auto 0.65 "$output" "$evidence"

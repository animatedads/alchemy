#!/bin/sh
# Local only: test a new recording using previously frozen packs. Extract
# captions only AFTER every prediction is closed and hashed.
# Usage: rolling_test.sh source.mkv fresh_test_dir packroot packnames...
set -eu
[ "$#" -ge 4 ]
src=$1; out=$2; root=$3; shift 3
mkdir "$out"
sha256sum "$src" > "$out/original.sha256"
ffmpeg -hide_banner -loglevel error -nostdin -i "$src" -map 0:a:0 -ac 1 -ar 16000 -f s16le "$out/audio.s16le"
sha256sum "$out/audio.s16le" > "$out/pcm.sha256"
test ! -e "$out/captions.vtt"
pids=""
for k do
  [ -f "$root/$k/freeze.tsv" ]
  rexx bin/decode_captioned.rex "$root/$k" "$out/audio.s16le" "$out/$k.tsv" 12000 > "$out/$k.log" 2>&1 &
  pids="$pids $!"
done
s=0; for pid in $pids; do wait "$pid" || s=1; done
[ "$s" -eq 0 ]
(cd "$out"; sha256sum *.tsv > predictions-before-reference.sha256)
ffmpeg -hide_banner -loglevel error -nostdin -i "$src" -map 0:s:0 -c:s webvtt "$out/captions.vtt"
ms=$(($(stat -c%s "$out/audio.s16le")/32))
for k do
  rexx bin/score_captioned.rex "$out/captions.vtt" "$out/$k.tsv" "$root/$k" "$ms" > "$out/$k.score"
  echo "$k"; cat "$out/$k.score"
done

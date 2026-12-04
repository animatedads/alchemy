#!/bin/sh
set -eu
cd "$(dirname "$0")"
old=../performance_slam_v0.22_semantic_performer
mkdir -p work/author-tests
r=work/author-tests
rexx code/author_cues.rex examples/poem_author_events.jsonl config/affect_presets.json - "$r/draft.json" "$r/tts.txt"
cmp "$r/tts.txt" "$old/audio/transcript.txt"
rexx code/author_cues.rex examples/poem_author_events.jsonl config/affect_presets.json "$old/audio/words.json" "$r/compiled.json" "$r/verified.txt"
cmp "$r/verified.txt" "$old/audio/transcript.txt"
# Use jq to compare numbers semantically and create independent fault cases.
jq -e --slurpfile x "$old/config/semantic_cues.json" '.cues == $x[0].cues' "$r/compiled.json" >/dev/null
echo 'PASS: pre / post TTS extraction byte-identical, all 14 cue objects exactly equivalent'
test_bad() {
 label=$1;query=$2
 jq -c "$query" examples/poem_author_events.jsonl > "$r/$label.jsonl"
 if rexx code/author_cues.rex "$r/$label.jsonl" config/affect_presets.json "$old/audio/words.json" "$r/$label-out.json" "$r/$label-text.txt"; then echo "FAIL: $label accepted"; exit 1; fi
 test ! -e "$r/$label-out.json"
 echo "PASS: $label rejected"
}
test_bad order 'if .seq==2 then .seq=3 else . end'
test_bad accent 'if .seq==10 then .delivery.accentWord=99 else . end'
test_bad energy 'if .seq==2 then .delivery.energy=1.2 else . end'
test_bad shape 'if .seq==1 then .delivery.shape="unrecognised" else . end'
test_bad affect 'if .seq==1 then .delivery.affect="unknown" else . end'
test_bad truncated 'select(.type!="end")'
test_bad mismatch 'if .seq==1 then .text="Mock "+.text else . end'
test_bad markup 'if .seq==2 then .text="<speak>"+.text else . end'

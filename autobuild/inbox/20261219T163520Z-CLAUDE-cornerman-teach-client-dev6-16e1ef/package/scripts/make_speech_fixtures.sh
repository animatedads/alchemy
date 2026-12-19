#!/usr/bin/env bash
# Synthetic speech for the TT27 check: each command phrase and a few narration lines, spoken by
# espeak-ng voices, converted to 16 kHz 16-bit mono raw PCM. Synthetic voices only: no real person.
# Usage: bash scripts/make_speech_fixtures.sh OUTDIR   Needs espeak-ng and ffmpeg.
# Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
set -euo pipefail
OUT="$1"
for tool in espeak-ng ffmpeg; do command -v "$tool" >/dev/null || { echo "FAIL environment: $tool not found"; exit 1; }; done
mkdir -p "$OUT"
VOICES="en-us en-gb en-gb-x-rp en-gb-scotland"
PHRASES=("start teaching" "stop teaching" "interested in this" "check this" "summarise this" "never do this here" "this is secret" "mute")
NARRATION=("always use the work address on this form" "check the cancellation clause before paying" "my card number is four one one one two two two two three three three three")
for v in $VOICES; do
  i=0
  for p in "${PHRASES[@]}"; do
    espeak-ng -v "$v" -s 140 -w "$OUT/tmp.wav" "$p"
    ffmpeg -loglevel error -y -i "$OUT/tmp.wav" -ar 16000 -ac 1 -f s16le "$OUT/cmd_${v}_${i}.pcm"
    echo "$p" > "$OUT/cmd_${v}_${i}.txt"
    i=$((i+1))
  done
  i=0
  for p in "${NARRATION[@]}"; do
    espeak-ng -v "$v" -s 140 -w "$OUT/tmp.wav" "$p"
    ffmpeg -loglevel error -y -i "$OUT/tmp.wav" -ar 16000 -ac 1 -f s16le "$OUT/say_${v}_${i}.pcm"
    echo "$p" > "$OUT/say_${v}_${i}.txt"
    i=$((i+1))
  done
done
rm -f "$OUT/tmp.wav"
echo "fixtures: $(ls "$OUT"/*.pcm | wc -l) recordings in $OUT"

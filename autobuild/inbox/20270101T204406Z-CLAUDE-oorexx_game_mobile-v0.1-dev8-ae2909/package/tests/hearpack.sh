#!/bin/bash
# hearpack.sh PACK SECONDS OUT [QUIET] -- records musicgame.rex from a PulseAudio null sink "test" and measures it.  ooDialog, its libraries and DISPLAY come from
# the environment.  Needs oorexx_game_music's src on REXX_PATH.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.
set -u; D=$(dirname "$0")
# (a sink that was idle loses up to two seconds of its first recording: silence keeps it awake, and the recorder is asked for small pieces)
pacat -d test --format=s16le --rate=44100 --channels=2 --latency-msec=50 < /dev/zero & Z=$!
sleep 2; parec -d test.monitor --format=s16le --rate=44100 --channels=2 --latency-msec=20 > "$3.raw" & P=$!
sleep 0.5; timeout $(($2 + 60)) rexx "$D/musicgame.rex" "$1" "$2" "$3.log" ${4:-} 2>&1 | grep -v 'Picked up'; sleep 0.5; kill $P $Z
python3 "$D/hearpack.py" "$3.raw" "$1" "$3.log"

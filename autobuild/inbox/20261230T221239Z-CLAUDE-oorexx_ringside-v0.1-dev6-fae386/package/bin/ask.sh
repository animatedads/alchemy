#!/bin/sh
# ask.sh BOX SECONDS < order     one order to the desk; exit 1 when no answer came in time.  Claude (Opus 5.6)
B=$1; rm -f "$B/ans.json"; cat > "$B/r.tmp"; mv "$B/r.tmp" "$B/req.json"; n=0
while [ ! -f "$B/ans.json" ]; do [ -f "$B/ended" ] && exit 1; sleep 0.05; n=$((n+1)); [ $n -gt $(($2*20)) ] && exit 1; done; cat "$B/ans.json"

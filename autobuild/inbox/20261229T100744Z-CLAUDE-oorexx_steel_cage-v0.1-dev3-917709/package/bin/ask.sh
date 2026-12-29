#!/bin/sh
# ask.sh BOX SECONDS < request     one request to the box; exit 1 when no answer came in time.  Claude (Opus 5.6)
B=$1; rm -f $B/ans.json; cat > $B/r.tmp; chmod 666 $B/r.tmp; mv $B/r.tmp $B/req.json; n=0
while [ ! -f $B/ans.json ]; do sleep 0.1; n=$((n+1)); [ $n -gt $(($2*10)) ] && exit 1; done; cat $B/ans.json

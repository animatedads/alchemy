#!/bin/sh
# cagerun.sh FOLDER KEEPERFILE MINUTES - one network from its beginning to its end.  Architecture: Tom Dyer.  Claude (Opus 5.6)
here=$(cd "$(dirname "$0")" && pwd); chmod 777 "$1"; chmod 644 "$1/model"; mkdir -m 777 "$1/disk"; umask 0
ulimit -t 3600 2>/dev/null; ulimit -f 2000000 2>/dev/null; ulimit -c 0
nice -n 10 sh "$here/sealed.sh" rexx "$here/cagehost.rex" "$1" "$2" "$3" > "$1/log.txt" 2>&1 & p=$!
# it ends by itself when the file "stop" is there; if it is busy, it is ended two seconds later
while kill -0 $p 2>/dev/null; do if [ -f "$1/stop" ]; then sleep 2; kill -9 $p 2>/dev/null; break; fi; sleep 0.3; done; wait $p 2>/dev/null
[ -f "$1/state.json" ] || echo '{"state":"FAILED","why":"the network ended before it stood"}' > "$1/state.json"
: > "$1/over"

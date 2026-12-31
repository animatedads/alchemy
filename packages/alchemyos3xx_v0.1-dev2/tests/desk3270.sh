#!/bin/sh
# Needs aos.sh plex first. TEST=deskweb: the web server instead of terminals.   desk3270.sh VOLUMES WORK       The desk runs beside it and takes its orders from a pipe; what it said is in WORK/desk.log
H=$(cd "$(dirname "$0")" && pwd); W=$(cd "$2" && pwd) || exit 2; P="$W/desk.orders"; rm -f "$P" "$W/plex/"desk.plex*; mkfifo "$P" || exit 2
sh "$H/../aos.sh" desk "$1" "$2" <> "$P" > "$W/desk.log" 2>&1 & D=$!
n=0; until grep -q 'press CLEAR' "$W/desk.log"; do sleep 1; n=$((n+1)); [ $n -gt 90 ] && { cat "$W/desk.log"; kill $D; exit 1; }; done
AOS_PROGRAM="$H/${TEST:-desk3270}.rex" sh "$H/../aos.sh" client "$1" "$2" "$P"; r=$?; [ $r = 0 ] && wait $D || { touch "$W/plex/desk.stop"; wait $D; }; rm -f "$P"; exit $r

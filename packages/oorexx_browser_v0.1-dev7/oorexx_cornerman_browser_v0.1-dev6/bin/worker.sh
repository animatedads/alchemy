#!/bin/sh
# worker.sh SPOOLDIR RULESFILE MEMORYKB - starts one worker with its limits.
# Only the settings it needs are kept: no key or token of the host reaches a page's process.
umask 077
printf %s "$$" > "$1/pid.tmp" && mv "$1/pid.tmp" "$1/pid"
ulimit -v "$3" -c 0 -f 200000 2>/dev/null
here=$(cd "$(dirname "$0")" && pwd)
cd "$1" || exit 1
exec env -i PATH="$PATH" REXX_PATH="$REXX_PATH" LD_LIBRARY_PATH="$LD_LIBRARY_PATH" LANG=C.UTF-8 \
  REXXMAS_HEAP_ROOM_MB="${REXXMAS_HEAP_ROOM_MB:-}" REXXMAS_FOREIGN_DIR="${REXXMAS_FOREIGN_DIR:-}" WEB_TRANSPORT_CA_FILE="${WEB_TRANSPORT_CA_FILE:-}" \
  "${REXX:-rexx}" "$here/worker.rex" "$1" "$2" > "$1/worker.out" 2>&1

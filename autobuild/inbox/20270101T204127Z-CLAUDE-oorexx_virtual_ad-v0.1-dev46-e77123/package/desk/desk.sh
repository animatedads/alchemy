#!/bin/sh
# desk.sh VERB WORDS. Architecture: Tom Dyer. Code: Claude (Opus 5.6).
H=${DESK_HOME:-/home/claude}; P=$H/alchemy/packages; D=$(cd "$(dirname "$0")" && pwd)
export PATH=/opt/oorexx/bin:$PATH LD_LIBRARY_PATH=/opt/oorexx/lib
J=$(dirname "$(find /opt/oorexx /usr/local -name json.cls 2>/dev/null | head -1)")
REXX_PATH=$P/oorexx_logging_v0.7/src:$J; export REXX_PATH
exec rexx "$D/desk.rex" "$@"

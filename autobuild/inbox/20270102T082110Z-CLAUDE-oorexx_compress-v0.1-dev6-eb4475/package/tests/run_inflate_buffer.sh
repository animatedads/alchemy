#!/bin/sh
set -eu
: "${REXX:=rexx}"
cd "$(dirname "$0")"
"$REXX" ./test_inflate_buffer.rex

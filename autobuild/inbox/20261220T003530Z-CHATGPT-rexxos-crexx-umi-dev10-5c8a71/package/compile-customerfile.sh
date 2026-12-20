#!/usr/bin/env bash
# CREXX_BIN must contain the pinned compiler, assembler, linker and library.rxbin.
set -euo pipefail
D=$(cd "$(dirname "$0")" && pwd)
T=$(realpath "${1:?pass the pinned cREXX build bin directory}")
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
cp "$D/sources/customerfile.crexx" "$W/"
(cd "$W"
 "$T/rxc" --no-autoload -o customerfile.rxas customerfile.crexx
 "$T/rxas" -o customerfile.rxbin customerfile.rxas
 "$T/rxlink" -s -o linked.rxbin customerfile.rxbin "$T/library.rxbin")
cmp "$W/linked.rxbin" "$D/fixtures/customerfile.rxbin"
echo 'PASS CustomerFile source compilation matches packaged linked RXBIN'

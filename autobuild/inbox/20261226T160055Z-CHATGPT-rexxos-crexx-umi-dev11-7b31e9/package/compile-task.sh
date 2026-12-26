#!/usr/bin/env bash
set -euo pipefail
D=$(cd "$(dirname "$0")" && pwd)
T=$(realpath "$1")
grep -qx 'commit=cdeee3f830c87912593ebd64722d1f5ca2a93895' "$T/../BUILDINFO"
grep -qx 'dirty=0' "$T/../BUILDINFO"
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
cp "$D/sources/umitask.crexx" "$W/"
(cd "$W"
 "$T/rxc" --no-autoload -o umitask.rxas umitask.crexx
 "$T/rxas" -o umitask.rxbin umitask.rxas
 "$T/rxlink" -o linked.rxbin umitask.rxbin)
cmp "$W/linked.rxbin" "$D/fixtures/umitask.rxbin"
echo 'PASS cREXX source compilation matches packaged RXBIN'

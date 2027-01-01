#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
rexx=${REXX_BIN:-$root/runtime/usr/local/bin/rexx}
export LD_LIBRARY_PATH=${LD_LIBRARY_PATH:-$root/runtime/usr/local/lib}
export REXX_PATH=${REXX_PATH:-$root/source}
for scene in camera2 original; do
 d="$root/$scene"; hash=$(sed -n 's/^SHA256=//p' "$d/source.txt")
 "$rexx" "$root/source/verify_tripwire_receipts.rex" "$d/frames.nodes.psv" "$d/follow.psv" "$d/gates.psv" "$hash" >/dev/null
 tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
 for case in promoted_status forged_source incorrect_target duplicate_event; do
  cp "$d/follow.psv" "$tmp/events.psv"
  case $case in
    promoted_status) sed -i '2s/OBSERVED_UNTESTED$/TESTED/' "$tmp/events.psv" ;;
    forged_source) sed -i "2s/sha256:$hash/sha256:0000000000000000000000000000000000000000000000000000000000000000/" "$tmp/events.psv" ;;
    incorrect_target) sed -i '/LOCAL_SEARCH_REQUESTED/{s/|NEXT_SOURCE_FRAME_BOUNDED/|BAD_NEXT_FRAME_BOUNDED/;}' "$tmp/events.psv" ;;
    duplicate_event) sed -n '2p' "$d/follow.psv" >> "$tmp/events.psv" ;;
  esac
  if "$rexx" "$root/source/verify_tripwire_receipts.rex" "$d/frames.nodes.psv" "$tmp/events.psv" "$d/gates.psv" "$hash" >"$tmp/out" 2>&1; then echo "NEGATIVE FAIL $scene $case"; exit 4; fi
  if ! grep -q 'V5V_GATE_RECEIPTS_FAIL' "$tmp/out"; then cat "$tmp/out"; echo "WRONG FAILURE $scene $case"; exit 5; fi
  echo "NEGATIVE PASS $scene $case"
 done
 rm -rf "$tmp";trap - EXIT
done

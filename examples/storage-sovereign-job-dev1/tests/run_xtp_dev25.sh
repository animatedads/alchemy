#!/usr/bin/env bash
# Host test supervisor, not application or resident storage logic.
set -euo pipefail
D=$(cd "$(dirname "$0")/.." && pwd)
: "${REPO_ROOT:?}" "${REXX_BIN:?}"
P=$REPO_ROOT/packages
export REXX_PATH="$D/src:$D/tests:$P/oorexx_storage_fabric_v0.1-dev24-zoning2/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
X=$P/oorexx_xtp_v0.1-dev25
export LD_LIBRARY_PATH="$X/lib:$LD_LIBRARY_PATH"
work=$(mktemp -d); chmod 700 "$work"
pids=(); cleanup(){ for p in "${pids[@]}"; do kill -KILL "$p" 2>/dev/null || true; done; wait || true; rm -rf "$work"; }; trap cleanup EXIT
waitfile(){ for i in $(seq 1 400); do [[ -s $1 ]] && return 0; sleep .05; done; echo "FAIL barrier $1"; return 1; }
for mode in survive loss; do
  w=$work/$mode; mkdir "$w"
  export XTP_ROUTE_FILE="$w/routes.tsv" XTP_HEALTH_FILE="$w/health.tsv"
  "$X/bin/xtp-admin" route add MIJOB --layer 4 --carrier udp --to 127.0.0.1:46281 >/dev/null
  "$X/bin/xtp-admin" route add ED209F --layer 4 --carrier udp --to 127.0.0.1:46282 >/dev/null
  "$X/bin/xtp-admin" route add ED209A --layer 4 --carrier udp --to 127.0.0.1:46283 >/dev/null
  head -c 81920 /dev/urandom > "$w/ED209F.dat"; cp "$w/ED209F.dat" "$w/ED209A.dat"
  digest=$(sha256sum "$w/ED209F.dat" | cut -d' ' -f1)
  "$REXX_BIN" "$D/tests/xtp-dev25-job.rex" "$w" "$digest" 81920 "$mode" > "$D/evidence/xtp25-$mode.job.log" 2>&1 & j=$!; pids+=("$j")
  waitfile "$w/job.ready"
  "$REXX_BIN" "$D/tests/xtp-dev25-node.rex" "$w" ED209F "$digest" 81920 > "$D/evidence/xtp25-$mode.F.log" 2>&1 & f=$!; pids+=("$f")
  "$REXX_BIN" "$D/tests/xtp-dev25-node.rex" "$w" ED209A "$digest" 81920 > "$D/evidence/xtp25-$mode.A.log" 2>&1 & a=$!; pids+=("$a")
  waitfile "$w/barrier.4096"; test "$(cat "$w/barrier.4096")" = ED209F
  kill -KILL "$f"; wait "$f" 2>/dev/null || true; ! kill -0 "$f" 2>/dev/null
  echo "KILL $mode ED209F pid=$f after 8192 bytes"
  printf 'ok\n' > "$w/barrier.4096.release"
  if [[ $mode == loss ]]; then
    waitfile "$w/barrier.8192"; test "$(cat "$w/barrier.8192")" = ED209A
    kill -KILL "$a"; wait "$a" 2>/dev/null || true; ! kill -0 "$a" 2>/dev/null
    echo "KILL $mode ED209A pid=$a after additional 4096 bytes"
    printf 'ok\n' > "$w/barrier.8192.release"
  fi
  rc=0; wait "$j" || rc=$?; cat "$D/evidence/xtp25-$mode.job.log"; test "$rc" = 0
  kill -KILL "$a" 2>/dev/null || true; wait "$a" 2>/dev/null || true
  grep -q '^PASS inbound US READ denied before payload' "$D/evidence/xtp25-$mode.F.log"
  grep -q '^PASS inbound US READ denied before payload' "$D/evidence/xtp25-$mode.A.log"
  test "$(grep -c '^SERVED ED209F' "$D/evidence/xtp25-$mode.F.log")" = 2
  if [[ $mode == survive ]]; then test "$(grep -c '^SERVED ED209A' "$D/evidence/xtp25-$mode.A.log")" = 18; else test "$(grep -c '^SERVED ED209A' "$D/evidence/xtp25-$mode.A.log")" = 1; fi
  pids=()
done
echo 'PASS local independent Storage service process failure witness (native XTP dev25 named messages, synthetic loopback, NOT protected sessions)'

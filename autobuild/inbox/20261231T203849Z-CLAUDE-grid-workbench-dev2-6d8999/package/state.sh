#!/bin/bash
# state.sh VERSION -- a scratch Cornerman node made by that version's own test (for example: state.sh 0.1-dev29).  Claude (Opus 5.6)
#   Result: $BENCH/scratch/node-VERSION/pl with state, secrets (scratch keys), logs, plugins, role.   . env.sh first.
set -euo pipefail
: "${BENCH:?. env.sh first}"; V=$1; P=$ALCHEMY_REPO_ROOT/packages; C=$P/oorexx_cornerman_v$V; [ -d "$C" ] || { echo "no $C"; exit 1; }
W=$BENCH/scratch/node-$V; [ ! -f "$W/ok" ] || { echo "$W/pl"; exit 0; }; rm -rf "${W:?}"; mkdir -p "$W"
N=$BENCH/scratch/native; [ -d "$N" ] || { mkdir -p "$N"; (cd "$N" && cpio -idm --quiet < "$BENCH/layers/cornerman-native.cpio"); }
paths() { python3 -c "
import re,sys
print(':'.join(sys.argv[2]+'/'+m for m in dict.fromkeys(re.findall(r'packages/[A-Za-z0-9_.\-]+(?:/[A-Za-z0-9_.\-]+)*',open(sys.argv[1]).read()))))" "$C/integration.json" "$ALCHEMY_REPO_ROOT"; }
export REXX_PATH="$C:$(paths):$REXX_PATH" LD_LIBRARY_PATH="$N/usr/local/lib:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.5/native:$LD_LIBRARY_PATH"
cd "$C"; rexx tests/with_crypto.rex tests/unit_listener.rex "$W" "$P/oorexx_slam_sleeperhold_v0.3" "$P/oorexx_crypto_v0.8.5/native/openssl_direct.bridge.json" > "$W.log" 2>&1 || true
[ -f "$W/pl/state/SCHEMA" ] && [ -f "$W/pl/secrets/zone.key" ] || { tail -15 "$W.log"; echo "FAIL no node was made: $W.log"; exit 1; }
! grep -q " FAIL" "$W.log" || echo "NOTE some of that version's own checks failed: $W.log"
touch "$W/ok"; echo "$W/pl"

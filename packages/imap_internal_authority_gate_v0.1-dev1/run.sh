#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
P="${ALCHEMY_REPO_ROOT:?}/packages"
export REXX_PATH="$HERE${REXX_PATH:+:$REXX_PATH}"
rexx -v
rexx "$HERE/test_gate.rex"
WORK="$(mktemp -d)"; SPID=
trap 'if [[ -n "$SPID" ]]; then kill "$SPID" 2>/dev/null || true; wait "$SPID" 2>/dev/null || true; fi; rm -rf "$WORK"' EXIT
cp -a "$P/oorexx_xtp_v0.1-dev38" "$WORK/xtp"
# Exact accepted planner path comes from XTP's own integration environment.
PLANNER="$(find "$P" -maxdepth 1 -type d -name 'oorexx_operational_planner_v0.1-dev5' -print -quit)"
if [[ -z "$PLANNER" ]]; then PLANNER="$(find "$P" -maxdepth 1 -type d -name '*operational*planner*dev5' -print -quit)"; fi
test -d "$PLANNER"
make -s -C "$WORK/xtp" -j2 OPERATIONAL_PLANNER_DIR="$PLANNER" REXX_BIN="$(command -v rexx)" native
make -s -C "$WORK/xtp" OPERATIONAL_PLANNER_DIR="$PLANNER" bin/xtp-admin
export REXX_PATH="$HERE:$WORK/xtp/rexx:$P/oorexx_socket_provider/src"
export LD_LIBRARY_PATH="$WORK/xtp/lib:${LD_LIBRARY_PATH:-}"
export XTP_ROUTE_FILE="$WORK/routes.tsv"
PORT="$((56400 + RANDOM % 400))"
"$WORK/xtp/bin/xtp-admin" route add MAILMI --layer 4 --carrier udp --to "127.0.0.1:$PORT" >/dev/null
umask 077
SECRET="$(head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n')"
printf 'imap.membership 000000000000abc1 encrypt aes256gcm %s mail-mi 0 0 active\n' "$SECRET" >"$WORK/keys"
rexx "$HERE/test_native.rex" server MAILMI "$WORK/keys" >"$WORK/server.log" 2>&1 & SPID=$!
for _ in $(seq 1 200); do grep -Fq READY "$WORK/server.log" && break; kill -0 "$SPID" 2>/dev/null || break; sleep .05; done
if ! grep -Fq READY "$WORK/server.log"; then cat "$WORK/server.log"; exit 1; fi
rc=0
rexx "$HERE/test_native.rex" client MAILMI "$WORK/keys" || rc=$?
wait "$SPID" || rc=$?; SPID=
cat "$WORK/server.log"
test "$rc" = 0
grep -Fq 'PASS native XTP server' "$WORK/server.log"
echo 'PASS direct protected native session and fail-closed authority boundary (not cross-MU forwarding)'

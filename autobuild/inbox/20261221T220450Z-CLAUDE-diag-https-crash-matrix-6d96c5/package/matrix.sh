#!/bin/sh
# Diagnostic only: which HTTPS server / Foreign Runtime pair crashes under 16 concurrent clients.
# Claude (Opus 5.6), 21 Dec 2026. Always exits 1, so Autobuild publishes nothing.
here=$(cd "$(dirname "$0")" && pwd); P="$ALCHEMY_REPO_ROOT/packages"
unset HTTPS_PROXY https_proxy; export NO_PROXY='*' no_proxy='*'
rexx -v | head -3; openssl version; uname -r; nproc; ulimit -c; which gdb coredumpctl curl
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
openssl req -x509 -newkey rsa:2048 -nodes -keyout "$W/k" -out "$W/c" -days 1 -subj /CN=localhost >/dev/null 2>&1
BASE_LD="$LD_LIBRARY_PATH"
one() { # label serverdir frrexx frbuild workers
  crashes=0; bad=0; n=0
  for r in $(seq 1 8); do
    n=$((n+1)); port=$((20000 + ($$ + r * 37 + n) % 20000)); log="$W/log"
    LD_LIBRARY_PATH="$4:$BASE_LD" REXX_PATH="$2/rexx:$3" rexx "$2/bin/https_server.rex" "--cert $W/c --key $W/k --bind 127.0.0.1 --port $port --quiet --workers $5" > "$log" 2>&1 &
    pid=$!
    for i in $(seq 1 80); do grep -q OOREXX_HTTPS_READY "$log" && break; sleep 0.1; done
    if [ "$r" = 1 ]; then grep OOREXX_HTTPS_READY "$log" | tr ' ' '\n' | grep -E 'foreign=|provider=|workers=' | tr '\n' ' '; echo; fi
    for wave in 1 2 3 4 5; do
      ps=""
      for c in $(seq 1 16); do curl -ks -m 8 "https://127.0.0.1:$port/healthz" > "$W/o.$c" 2>/dev/null & ps="$ps $!"; done
      wait $ps 2>/dev/null
      for c in $(seq 1 16); do grep -q '"status":"ok"' "$W/o.$c" || bad=$((bad+1)); done
      kill -0 $pid 2>/dev/null || break
    done
    if kill -0 $pid 2>/dev/null; then kill -9 $pid; wait $pid 2>/dev/null; else wait $pid; rc=$?; crashes=$((crashes+1)); echo "  $1 run $r died rc=$rc wave=$wave"; tail -2 "$log" | cut -c1-200; fi
  done
  echo "RESULT $1 crashes=$crashes of 8 badAnswers=$bad"
}
one "v0.4.4 fr0.17.1 w16" "$P/oorexx_https_server_v0.4.4" "$here/fr0171/rexx" "$here/fr0171/build" 16
one "v0.4.4 fr0.22.6 w16" "$P/oorexx_https_server_v0.4.4" "$P/oorexx_foreign_runtime_v0.22.6/rexx" "$P/oorexx_foreign_runtime_v0.22.6/build" 16
one "v0.4.5 fr0.17.1 w16" "$here/v45" "$here/fr0171/rexx" "$here/fr0171/build" 16
one "v0.4.5 fr0.22.6 w16" "$here/v45" "$P/oorexx_foreign_runtime_v0.22.6/rexx" "$P/oorexx_foreign_runtime_v0.22.6/build" 16
one "v0.4.5 fr0.22.6 w1" "$here/v45" "$P/oorexx_foreign_runtime_v0.22.6/rexx" "$P/oorexx_foreign_runtime_v0.22.6/build" 1
if command -v coredumpctl >/dev/null; then coredumpctl --no-pager list 2>/dev/null | tail -4; coredumpctl --no-pager info 2>/dev/null | grep -E 'Signal|#[0-9]+ ' | head -30; fi
echo "DIAGNOSTIC COMPLETE (exits 1 on purpose)"; exit 1

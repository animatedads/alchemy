#!/bin/sh
# live_listener.sh -- LV01: the operator's listen and unlisten commands as a process of their own,
# on the node unit_listener.rex made. Prints "LV01 PASS" or "LV01 FAIL <why>".
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 21 Dec 2026.
# Usage: sh tests/live_listener.sh NODEDIR HOLDPKG BRIDGE CERT KEY   (in the package folder, kit on REXX_PATH)
N=$1; HOLD=$2; BR=$3; CRT=$4; KEY=$5; HOST=cornerman.rasenfalcon.com
unset HTTPS_PROXY https_proxy; why=""
base() { printf 'root=%s\nsecrets=%s\nlogs=%s\nrolefile=%s\nplugins=%s\nnode=newyork1\nzone=US\nholdpkg=%s\nservicepkg=%s\nbridge=%s\nlistenport=0\n' "$N/state" "$N/secrets" "$N/logs" "$N/role" "$N/plugins" "$HOLD" "$PWD/" "$BR"; }
refuse() { # name word: the config in $N/c.conf must be refused with exit 1
  timeout 60 rexx cornerman.rex listen --config "$N/c.conf" > "$N/r.out" 2>&1; rc=$?
  { [ $rc -eq 1 ] && grep -q "^listen REFUSED $2" "$N/r.out" && ! grep -q OOREXX_HTTPS_READY "$N/r.out"; } || why="$why [$1 rc=$rc $(tail -1 "$N/r.out")]"
}
base > "$N/c.conf"; refuse nocert NO_TLSCERT
{ base; echo "tlscert=$CRT"; echo "tlskey=$N/absent.key"; } > "$N/c.conf"; refuse nokey NO_TLSKEY
cp "$KEY" "$N/open.key"; chmod 640 "$N/open.key"
{ base; echo "tlscert=$CRT"; echo "tlskey=$N/open.key"; } > "$N/c.conf"; refuse openkey KEY_MODE
{ base; echo "tlscert=$CRT"; echo "tlskey=$KEY"; echo "listenworkers=16"; } > "$N/c.conf"
rexx cornerman.rex listen --config "$N/c.conf" > "$N/l.out" 2>&1 &
pid=$!
for i in $(seq 1 200); do grep -q '^listen ' "$N/l.out" && break; kill -0 $pid 2>/dev/null || break; sleep 0.1; done
port=$(sed -n 's/^listen ACCEPTING port //p' "$N/l.out")
if [ -z "$port" ]; then why="$why [not accepting: $(tail -2 "$N/l.out" | tr '\n' ' ')]"; else
  # 20 waves of 16 at once: the peer-address race this listener avoids killed a server at such a wave
  bad=0
  for w in $(seq 1 20); do
    ps=""
    for c in $(seq 1 16); do curl --noproxy '*' -s -m 20 --cacert "$CRT" --resolve "$HOST:$port:127.0.0.1" "https://$HOST:$port/health" > "$N/o.$c" 2>/dev/null & ps="$ps $!"; done
    wait $ps
    for c in $(seq 1 16); do grep -q '"status":"ok"' "$N/o.$c" || bad=$((bad+1)); done
  done
  [ $bad -eq 0 ] || why="$why [$bad of 320 answers missing]"
  kill -0 $pid 2>/dev/null || why="$why [the listener died]"
  rexx cornerman.rex unlisten --config "$N/c.conf" > "$N/u.out" 2>&1 || why="$why [unlisten]"
  for i in $(seq 1 300); do kill -0 $pid 2>/dev/null || break; sleep 0.1; done
  if kill -0 $pid 2>/dev/null; then why="$why [did not stop]"; kill -9 $pid; else wait $pid; rc=$?; { [ $rc -eq 0 ] && grep -q '^listen STOPPED' "$N/l.out"; } || why="$why [stop rc=$rc]"; fi
fi
if [ -z "$why" ]; then echo "LV01 PASS"; else echo "LV01 FAIL$why"; tail -5 "$N/l.out"; fi

#!/bin/bash
# boot.sh - the proxy's MI, booted under QEMU: the RexxOS kernel, the grid MI's own init, the layer that the deployer's
# service_layer.sh makes, and the proxy as its only service. Its node is a network namespace: the grid's receiver, the
# bundle's xtpd with our hook, and a web server with HTTP and HTTPS. A PC asks by XTP over UDP on loopback.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 January 2027, after tests/boot.sh of oorexx_cornerman_bench_mi and the
# grid chat's tests/qualify (Claude (Opus 5.6)). Needs root and the workbench (packages/rexxos_grid_workbench):
#   . /home/claude/bench/env.sh; PROXY_HOME= XTP_HOME= bash tests/boot.sh        [PACKAGES=<folder of packages not yet on main>]
set -u; here=$(cd "$(dirname "$0")/.." && pwd); : "${BENCH:?. env.sh of the workbench first}" "${PROXY_HOME:?}" "${XTP_HOME:?}"
KIT=$BENCH/kit/grid; REXX_BIN=$BUNDLE/runtime/oorexx/bin/rexx; KERNEL=$BENCH/rexxos-bzImage; export BUNDLE KIT REXX_BIN
id rexxos-mi1 >/dev/null 2>&1 || useradd -r -M -s /usr/sbin/nologin rexxos-mi1
T=$(mktemp -d /var/tmp/proxymi.XXXXXX); readonly T; chmod 0755 "$T"; NS="pmi$$"; PIDS=""; N=MN1-ED209A; bad=0; QP=
ok() { if [ "$1" = 0 ]; then echo "PASS $2"; else echo "FAIL $2: ${3:-}" | head -c 900; echo; bad=1; fi; }
cleanup() { for p in $QP $PIDS; do kill "$p" 2>/dev/null; done; sleep 1; for p in $QP $PIDS; do kill -9 "$p" 2>/dev/null; done; ip netns del "$NS" 2>/dev/null; if [ -n "${KEEP:-}" ]; then echo "kept $T"; else rm -rf "$T"; fi; }
trap cleanup EXIT; I="ip -n $NS"; in_() { ip netns exec "$NS" "$@"; }; bg() { ip netns exec "$NS" "$@" & PIDS="$PIDS $!"; }
# the packages: main's, and ours in front
mkdir -p "$T/alc/packages"; for d in "$ALCHEMY_REPO_ROOT"/packages/*; do ln -s "$d" "$T/alc/packages/"; done
for d in "$here" "$PROXY_HOME"; do ln -sfn "$d" "$T/alc/packages/$(basename "$d")"; done
NODEDEPLOY_STATE="$T/nd" sh "$BUNDLE/service_layer.sh" --alchemy "$T/alc" --work "$T/w" --net 1 --resolver 10.209.1.1 --node newyork1 --zone US build "$here/services/proxy.service" > "$T/layer.out" 2>&1
L=$(ls "$T"/w/layers/*.cpio 2>/dev/null); [ -s "${L:-}" ]; ok $? "layer $(basename "${L:-none}") $(stat -c %s "${L:-/dev/null}") bytes" "$(tail -5 "$T/layer.out")"; [ $bad = 0 ] || exit 1
# an image as the grid makes it, with scratch keys
M=$here/../oorexx_cornerman_bench_mi_v0.1-dev5/tests/image.sh; [ -f "$M" ] || M=$ALCHEMY_REPO_ROOT/packages/oorexx_cornerman_bench_mi_v0.1-dev5/tests/image.sh
bash "$M" "$T/base" > "$T/img.out" 2>&1; ok $? "grid MI image" "$(tail -5 "$T/img.out")"; A="$T/base.auth"; mkdir "$T/img"
sh "$BUNDLE/mi_build.sh" --work "$T/mw" assemble "$T/base" "$T/img/$N.cpio" "$BENCH/layers/cornerman-native.cpio" "$BENCH/layers/libffi.cpio" "$L" > "$T/asm.out" 2>&1; ok $? "layers appended" "$(tail -5 "$T/asm.out")"; [ $bad = 0 ] || exit 1
# the node
ip netns add "$NS"; $I link set lo up; $I link add rexxos-xtp0 type bridge; $I link set rexxos-xtp0 address 02:52:00:01:00:01; $I link set rexxos-xtp0 up
$I tuntap add dev xtp0001 mode tap; $I link set xtp0001 master rexxos-xtp0; $I link set xtp0001 up
$I tuntap add dev svc0001 mode tap; $I addr add 10.209.1.1/30 dev svc0001; $I link set svc0001 address 02:52:53:01:00:01 up; $I addr add 198.51.100.7/32 dev lo
( set -a; source "$A/mus/MU-ED209A/mu.env"; set +a
  export GRID_ROOT="$T/mu" GRID_MU_ADMISSION_MANIFEST="$A/mus/MU-ED209A/admission.manifest" XTP_ROUTE_FILE="$A/mus/MU-ED209A/xtp.routes.tsv" XTP_HEALTH_FILE="$T/mu/h.tsv" QF_XTP_PACKAGE_ROOT="$KIT" REXX="$REXX_BIN"
  export LD_LIBRARY_PATH="$KIT/xtp/dev38/lib:$KIT/xtp/upstream-dev18/lib:$KIT/deps/fast:$KIT/deps/fast/native"
  export REXX_PATH="$KIT/xtp/dev38/rexx:$KIT/deps/socket-provider-dev14/src:$KIT/deps/qf:$KIT/deps:$KIT/deps/fast/lib:$KIT/deps/alchemy:$KIT/grid:$KIT/rto2:$KIT/host:$(dirname "$REXX_BIN")"
  mkdir -p "$T/mu"; exec ip netns exec "$NS" bash "$KIT/scripts/grid_mu_xtp_server.sh" ) >"$T/mu.out" 2>"$T/mu.err" & PIDS="$PIDS $!"
openssl req -x509 -newkey rsa:2048 -keyout "$T/k" -out "$T/c" -days 2 -nodes -subj /CN=localhost -addext "subjectAltName=DNS:localhost,IP:198.51.100.7" >/dev/null 2>&1
sed 's/("127.0.0.1", /("198.51.100.7", /g' "$PROXY_HOME/tests/origin.py" > "$T/origin.py"; : > "$T/web"; bg python3 "$T/origin.py" 80 "$T/web" 443 "$T/c" "$T/k"
hex() { od -An -N32 -tx1 /dev/urandom | tr -d ' \n'; }; TOKEN=$(hex | head -c 32); h() { printf '%s:%s' "$1" "$TOKEN" | sha256sum | cut -d' ' -f1; }
umask 077; mkdir -p "$T/xk" "$T/x" "$T/mi/state" "$T/mi/secrets"; tar -xzf "$BUNDLE/xtpd/xtpd-field-kit.tar.gz" -C "$T/xk" --strip-components=1; X=$T/xk/bin/kit-rexx; XP=$(ls -d "$T"/xk/pkg/oorexx_xtpd_v* | sort -V | tail -1)
printf 'web.proxy\t00000000000000a1\tencrypt\tchacha20poly1305\t%s\n' "$(hex)" > "$T/x/keys"; cp "$T/x/keys" "$T/mi/secrets/xtp.keys"
printf 'user tom %s\nprivate 198.51.100.7:80\nprivate 198.51.100.7:443\nkey-wait 20\n' "$(h tom)" > "$T/mi/secrets/owner.rules"
echo "web.proxy service encrypt exec $X $here/bin/web-hook.rex $T/x/sock web.proxy mi-proxy" > "$T/x/services"; printf 'mi-proxy 2 l2 02:52:53:00:00:01@svc0001\npc 4 udp 127.0.0.1:47222\n' > "$T/x/peers"
printf 'socket %s\nservices %s\npeers %s\nkeys %s\nroutes %s\nlog %s\nlisten 4 udp 127.0.0.1:47111\n' "$T/x/sock" "$T/x/services" "$T/x/peers" "$T/x/keys" "$T/x/routes" "$T/x/log" > "$T/x/conf"
bg "$X" "$XP/bin/xtpd.rex" "$T/x/conf" > "$T/x/out" 2>&1
boot() { ( export GRID_AUTHORITY="$A" GRID_KERNEL="$KERNEL" GRID_IMAGE_ROOT="$T/img" GRID_MU_ID=MU-ED209A GRID_MI_MEMORY="${MEMORY:-512}M" GRID_SERVICE_SHARES="state=$T/mi/state:rw secrets=$T/mi/secrets:ro" GRID_SERVICE_TAP=svc0001 GRID_SERVICE_MAC=02:52:53:00:00:01 GRID_SERVICE_SHARE_TRANSPORT=virtiofs GRID_SERVICE_SOCKETS="$T/sock"
    exec ip netns exec "$NS" bash "$KIT/installer/run_mi_foreground.sh" "$N" ) > "$T/con$1" 2> "$T/qemu$1" < /dev/null & QP=$!
  t=$(date +%s); for _ in $(seq "${WAIT:-900}"); do grep -aq 'READY newyork1-web\|PROXY CHECK FAIL\|SERVICE proxy NOT STARTED' "$T/con$1" && break; kill -0 $QP 2>/dev/null || break; sleep 1; done
  grep -aq 'READY newyork1-web' "$T/con$1"; ok $? "boot $1: the proxy is up after $(($(date +%s)-t)) s" "$(tr -d '\r' < "$T/con$1" | grep -av 'GRID LINK\|MI PROFILE\|NODE LINKS' | tail -25 | cut -c1-180; tail -3 "$T/qemu$1")"; }
boot 1; tr -d '\r' < "$T/con1" | grep -a 'PROXY CHECK' | sed 's/.*PROXY CHECK/  mi:/'; [ $bad = 0 ] || exit 1
# the PC's side: the browser's comms, over XTP to the node and on into the MI
. "$PROXY_HOME/env.sh"; export B=$T TOKEN XTP_ROUTE_FILE=$T/pc.tsv
"$XTP_HOME/bin/xtp-admin" route add NEWYORK1 --layer 4 --carrier udp --to 127.0.0.1:47111 >/dev/null
in_ "${REXX:-rexx}" "$here/tests/mi_client.rex" "$T" one > "$T/one" 2>&1; ok $? "the Cornerman browser through the booted MI" "$(tail -20 "$T/one")"; sed 's/^/  /' "$T/one"
grep -q 'accepted: web.proxy .*encrypt' "$T/x/log"; ok $? "over XTP, encrypted, by xtpd and the hook" "$(tail -5 "$T/x/log")"
s=$(tr -d '\r' < "$T/con1" | grep -ac 'HEARTBEAT-ACK'); [ "$s" -gt 0 ]; ok $? "the MI is on the grid: $s heartbeats" ""
[ -s "$T/mi/state/proxy.log" ]; ok $? "the log is on the node's share"; ! grep -rq "$TOKEN" "$T/mi/state" "$T/con1"; ok $? "the token is in no log"
kill $QP; for _ in $(seq 30); do kill -0 $QP 2>/dev/null || break; sleep 1; done; kill -9 $QP 2>/dev/null
boot 2; in_ "${REXX:-rexx}" "$here/tests/mi_client.rex" "$T" two > "$T/two" 2>&1; ok $? "after a power cut it serves again, and holds nothing of before" "$(tail -20 "$T/two")"; sed 's/^/  /' "$T/two"
[ $bad = 0 ] && echo "PASS boot" || echo "FAIL boot"; exit $bad

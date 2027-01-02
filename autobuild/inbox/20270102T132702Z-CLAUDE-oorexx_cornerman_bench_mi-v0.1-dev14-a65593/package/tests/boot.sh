#!/bin/bash
# boot.sh - the Bench MI, booted: the RexxOS kernel, the MI's own init, the layer that service_layer.sh makes, and Bench as its only
# service.  On the management unit's side: Cornerman (the bench package's tests/test_cornerman.rex, by MCP over HTTPS) over the link on the
# service NIC, and the bundle's xtpd and µMI starter.  A customer's program goes Cornerman -> MI -> XTP -> µMI and back.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 28 Dec 2026, after the grid chat's tests/qualify/it_boot_umi.sh (Claude (Opus 5.6)).
# Needs root, QEMU, cpio and the user rexxos-mi1 that the deployer makes (useradd -r -M -s /usr/sbin/nologin rexxos-mi1).  Changes nothing outside its network namespace and its scratch folder.  Scratch keys only.
#   BUNDLE= KIT=<grid kit, native XTP built> REXX_BIN= IMAGE=<by image.sh> KERNEL=<rexxos-bzImage> PACKAGES="<folder> ..." [LIBS=<folder>] ALCHEMY_REPO_ROOT= REXXSQL_LIB= bash boot.sh
set -u; here=$(cd "$(dirname "$0")/.." && pwd); : "${BUNDLE:?}" "${KIT:?}" "${REXX_BIN:?}" "${IMAGE:?}" "${KERNEL:?}" "${PACKAGES:?}" "${ALCHEMY_REPO_ROOT:?}"
T=$(mktemp -d /var/tmp/benchmi.XXXXXX); NS="benchmi$$"; PIDS=""; N=MN1-ED209A; rc=0
pass() { echo "PASS $*"; }; fail() { echo "FAIL $*"; rc=1; }; log() { echo "$(date -u +%H:%M:%S) $*"; }
cleanup() { [ -f "$T/qpid" ] && kill "$(cat "$T/qpid")" 2>/dev/null; for p in $PIDS; do kill "$p" 2>/dev/null; done; sleep .5; for p in $PIDS; do kill -9 "$p" 2>/dev/null; done; ip netns del "$NS" 2>/dev/null; [ -n "${KEEP:-}" ] && echo "kept $T" || rm -rf "$T"; }
id rexxos-mi1 >/dev/null 2>&1 || { echo "there is no user rexxos-mi1"; exit 77; }
trap cleanup EXIT
BP=$(sed -n 's/^conf.line=plugins=@P@\/\([^/]*\).*/\1/p' "$here/services/bench.service")
for d in $PACKAGES; do [ -d "$d/$BP" ] && BENCH="$d/$BP" && break; done
# the MU: bridge, the MI's grid TAP and its service TAP
ip netns add "$NS"; I="ip -n $NS"; $I link set lo up; $I link add rexxos-xtp0 type bridge; $I link set rexxos-xtp0 address 02:52:00:01:00:01; $I link set rexxos-xtp0 up
$I tuntap add dev xtp0001 mode tap; $I link set xtp0001 master rexxos-xtp0; $I link set xtp0001 up
$I tuntap add dev svc0001 mode tap; $I addr add 10.209.1.1/30 dev svc0001; $I link set svc0001 address 02:52:53:01:00:01 up
A="$IMAGE.auth"; mkdir -p "$T/mu" "$T/xk" "$T/uk" "$T/x" "$T/u/state" "$T/mi/state" "$T/mi/secrets" "$T/alc/packages"; chmod 0755 "$T"
( set -a; source "$A/mus/MU-ED209A/mu.env"; set +a
  export GRID_ROOT="$T/mu" GRID_MU_ADMISSION_MANIFEST="$A/mus/MU-ED209A/admission.manifest" XTP_ROUTE_FILE="$A/mus/MU-ED209A/xtp.routes.tsv" XTP_HEALTH_FILE="$T/mu/h.tsv" QF_XTP_PACKAGE_ROOT="$KIT" REXX="$REXX_BIN"
  export LD_LIBRARY_PATH="$KIT/xtp/dev38/lib:$KIT/xtp/upstream-dev18/lib:$KIT/deps/fast:$KIT/deps/fast/native"
  export REXX_PATH="$KIT/xtp/dev38/rexx:$KIT/deps/socket-provider-dev14/src:$KIT/deps/qf:$KIT/deps:$KIT/deps/fast/lib:$KIT/deps/alchemy:$KIT/grid:$KIT/rto2:$KIT/host:$(dirname "$REXX_BIN")"
  exec ip netns exec "$NS" bash "$KIT/scripts/grid_mu_xtp_server.sh" ) >"$T/mu.out" 2>"$T/mu.err" & PIDS="$PIDS $!"
for _ in $(seq 200); do grep -q 'SESSION SERVICE READY' "$T/mu.err" && break; sleep .1; done; grep -q 'SESSION SERVICE READY' "$T/mu.err" && pass "the grid's receiver" || { fail receiver; tail -5 "$T/mu.err"; }
# xtpd and the starter, from the bundle
tar -xzf "$BUNDLE/xtpd/xtpd-field-kit.tar.gz" -C "$T/xk" --strip-components=1; tar -xzf "$BUNDLE/umistarter/umi-starter-kit.tar.gz" -C "$T/uk" --strip-components=1; cp -rL "$(cd "$(dirname "$REXX_BIN")/.." && pwd)" "$T/oorexx"
SP=$(basename "$(ls -d "$T"/uk/packages/rexxos_umi_starter_v*)"); XP=$(ls -d "$T"/xk/pkg/oorexx_xtpd_v* | sort -V | tail -1)
(umask 077; hex() { od -An -tx1 -N32 /dev/urandom | tr -d ' \n'; }; printf 'umi.run.bench\t00000000000000b1\tencrypt\tchacha20poly1305\t%s\n' "$(hex)" > "$T/x/service.keys"; cp "$T/x/service.keys" "$T/mi/secrets/umi.keys"; hex > "$T/mi/secrets/link.key")
echo "umi.run.bench management encrypt exec $T/xk/bin/kit-rexx $T/uk/packages/$SP/bin/umi-xtp-hook.rex bench $T/u/xtp.sock" > "$T/x/services.txt"; echo "bench 2 l2 02:52:53:00:00:01@svc0001" > "$T/x/peers.txt"
printf 'socket %s\nservices %s\npeers %s\nkeys %s\nroutes %s\nlog %s\nlisten 2 l2 svc0001 umi.run.bench\n' "$T/x/xtpd.sock" "$T/x/services.txt" "$T/x/peers.txt" "$T/x/service.keys" "$T/x/routes" "$T/x/log" > "$T/x/xtpd.conf"
printf 'STARTER name=newyork1-umi zones=US most=2 heap=192\nXTP door=%s\nCALLER name=MI-BENCH zones=US most=2 heap=192 seconds=60\nLINK caller=MI-BENCH xtp=bench\n' "$T/u/xtp.sock" > "$T/u/starter.conf"; chown -R 65534 "$T/u"
ip netns exec "$NS" "$T/xk/bin/kit-rexx" "$XP/bin/xtpd.rex" "$T/x/xtpd.conf" >"$T/x/out" 2>&1 & PIDS="$PIDS $!"
ip netns exec "$NS" setpriv --reuid 65534 --regid 65534 --clear-groups --no-new-privs env -i PATH=/usr/sbin:/usr/bin:/bin UMI_REXX="$T/oorexx" "$T/uk/bin/umi-starter" run "$T/u/starter.conf" "$T/u/state" >"$T/u.out" 2>&1 & PIDS="$PIDS $!"
for _ in $(seq 300); do grep -q READY "$T/u.out" && grep -q 'listening on xtpd.listen.1 svc0001' "$T/x/log" 2>/dev/null && break; sleep .1; done
grep -q READY "$T/u.out" && grep -q 'listening on xtpd.listen.1 svc0001' "$T/x/log" && pass "xtpd on the MI's wire, and the starter" || { fail "xtpd or starter"; tail -5 "$T/u.out" "$T/x/log" "$T/x/out"; exit 1; }
# the layer, and the image with it
ln -s "$here" "$T/alc/packages/$(basename "$here")"
for p in $(NODEDEPLOY_STATE="$T/nd" sh "$BUNDLE/service_layer.sh" --alchemy "$T/alc" --work "$T/w" needs "$here/services/bench.service" | sed 's#packages/##'); do
  for d in $PACKAGES; do [ -e "$T/alc/packages/$p" ] || { [ -d "$d/$p" ] && ln -s "$d/$p" "$T/alc/packages/$p"; }; done; done
NODEDEPLOY_STATE="$T/nd" sh "$BUNDLE/service_layer.sh" --alchemy "$T/alc" --work "$T/w" --net 1 --resolver 10.209.1.1 --node newyork1 --zone US --conf to=10.209.1.1:7462 build "$here/services/bench.service" >"$T/layer.out" 2>&1
L=$(ls "$T"/w/layers/*.cpio 2>/dev/null); [ -s "$L" ] && pass "layer $(basename "$L")" || { fail layer; tail -5 "$T/layer.out"; exit 1; }
if [ -n "${LIBS:-}" ]; then mkdir -p "$T/l/usr/local/lib"; cp -a "$LIBS"/. "$T/l/usr/local/lib/"; (cd "$T/l" && find . | cpio -o -H newc --quiet > "$T/libs.cpio"); L="$T/libs.cpio $L"; fi
mkdir -p "$T/img"; sh "$BUNDLE/mi_build.sh" --work "$T/mw" assemble "$IMAGE" "$T/img/$N.cpio" $L >"$T/asm.out" 2>&1 || { fail assemble; tail -5 "$T/asm.out"; exit 1; }
# starts and stops the MI when the test asks for it
( while :; do
    if [ -f "$T/mi/boot" ]; then rm -f "$T/mi/boot"; log "MI starts"
      ( export GRID_AUTHORITY="$A" GRID_KERNEL="$KERNEL" GRID_IMAGE_ROOT="$T/img" GRID_MU_ID=MU-ED209A GRID_MI_MEMORY=${MEMORY:-512}M GRID_SERVICE_SHARES="state=$T/mi/state:rw secrets=$T/mi/secrets:ro" GRID_SERVICE_TAP=svc0001 GRID_SERVICE_MAC=02:52:53:00:00:01
        exec ip netns exec "$NS" bash "$KIT/installer/run_mi_foreground.sh" "$N" ) >"$T/mi/console" 2>"$T/qemu.err" </dev/null & echo $! > "$T/qpid"; fi
    if [ -f "$T/mi/halt" ]; then cp "$T/mi/console" "$T/console.$(date +%s)"; kill "$(cat "$T/qpid")" 2>/dev/null; sleep 1; rm -f "$T/mi/halt"; log "MI off"; fi
    sleep .3; done ) & PIDS="$PIDS $!"
BENCH_MI="$T/mi 10.209.1.2:7461 10.209.1.1:7462" ip netns exec "$NS" env PATH="$(dirname "$REXX_BIN"):$PATH" timeout "${WAIT:-3000}" sh "$BENCH/run_cornerman.sh" >"$T/test" 2>&1; r=$?
grep -v "^PASS$\|^FAIL$" "$T/test" | tail -30 | sed 's/^/  /'; [ $r = 0 ] && pass "Cornerman, the booted Bench MI and the µMIs" || { fail "the test"; grep -a -v "GRID LINK" "$T/mi/console" | tail -15 | cut -c1-200; tail -3 "$T/qemu.err"; }
grep -a -h 'BENCH CHECK\|SERVICE bench' "$T"/console.* "$T/mi/console" 2>/dev/null | tr -d '\r' | cut -c1-160 | sort -u | sed 's/^/  mi: /'
k=$(grep -c 'MI-BENCH .* OK zone US' "$T/u/state/starter.log" 2>/dev/null); [ "${k:-0}" -gt 10 ] && pass "$k runs in µMIs outside the MI" || fail "runs at the starter: ${k:-0}"
grep -q 'accepted: umi.run.bench from bench .* protection encrypt' "$T/x/log" && pass "over XTP level 2, encrypted" || fail "no encrypted session"
grep -aq 'GRID MI HEARTBEAT-ACK' "$T"/console.* "$T/mi/console" && pass "the MI is on the grid" || fail "no heartbeat"
[ $rc = 0 ] && echo PASS || echo FAIL; exit $rc

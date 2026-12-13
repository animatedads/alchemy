#!/usr/bin/env bash
# One MU and N MIs that BOOT: the RexxOS kernel and each MI's own initramfs under QEMU, init-grid.c as PID 1, each
# MI on a TAP of the MU's bridge in a network namespace, the MU's receiver as run_mu_foreground.sh starts it.
# What it_image_grid.sh cannot test (it chroots into the images): the kernel, init-grid.c, the platform check run by
# init before any agent, the MI's own registration over its virtio NIC.
# Needs root, QEMU, the RexxOS kernel.  KVM if the host has it (Tom's PC), TCG otherwise (slow: allow WAIT).
# Changes nothing outside its namespace and its temporary folder; removes both on exit.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 13 Dec 2026 (G7.1; dev32: names the kernel it booted).
#   KIT=<grid kit dir, native XTP built> REXX_BIN=<rexx> BUSYBOX=<static busybox> GRID_KERNEL=<rexxos-bzImage>
#   [G54_HOME=<rexxos-node-deploy bundle>] [MIS=1..3] [WAIT=seconds] bash tests/qualify/it_boot_grid.sh
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
: "${KIT:?}" "${REXX_BIN:?}" "${BUSYBOX:?}" "${GRID_KERNEL:?}"
MIS=${MIS:-1}; WAIT=${WAIT:-600}
[[ $MIS =~ ^[1-3]$ ]] || { echo "MIS must be 1, 2 or 3"; exit 64; }
[[ $(id -u) == 0 ]] || { echo "needs root (network namespace, TAP)"; exit 77; }
QEMU=$(GRID_GUEST_ARCH=x86_64 bash "$KIT/installer/resolve_qemu.sh") || { echo "FAIL no QEMU"; exit 66; }
T=$(mktemp -d); NS="g7boot$$"; PIDS=""
log() { printf '%s %s\n' "$(date -u +%H:%M:%S)" "$*"; }
cleanup() { for p in $PIDS; do kill "$p" 2>/dev/null; done; sleep .5; for p in $PIDS; do kill -9 "$p" 2>/dev/null; done
  ip netns del "${NS}mu" 2>/dev/null; [[ -n ${KEEP:-} ]] && echo "kept $T" || rm -rf "$T"; }
trap cleanup EXIT
rc=0; pass() { echo "PASS $*"; }; fail() { echo "FAIL $*"; rc=1; }
accel=tcg; cpu=max; [[ $(uname -m) == x86_64 && -r /dev/kvm && -w /dev/kvm ]] && { accel=kvm; cpu=host; }
KVER=$(strings "$GRID_KERNEL" | grep -m1 -E '^[0-9]+\.[0-9]+\.[0-9]+ \(' | cut -d' ' -f1-2)   # dev32: say which kernel booted
log "QEMU $QEMU accel=$accel MIs=$MIS wait=${WAIT}s kernel=$KVER sha256 $(sha256sum "$GRID_KERNEL" | cut -c1-16)"
# --- commissioning and images, as it_image_grid.sh and build_host.sh make them ---
GRID_XTP_UDP_PORT=39336 bash "$KIT/scripts/generate_grid_commissioning.sh" "$KIT/config/grid-minimum-8x2-xtp.txt" "$T/auth" >/dev/null
if [[ -n ${G54_HOME:-} ]]; then mkdir -p "$T/nshkit"; tar -xzf "$G54_HOME/newshell/newshell-kit.tar.gz" -C "$T/nshkit"; ln -s "$T/nshkit/opt/newshell" "$T/nsh"
else echo "FAIL G54_HOME is needed: the image carries the bundle's NewShell kit (the platform check loads ShellPlatform.cls)"; exit 64; fi
DK="$T/estate-decider-keys"; args=()
for i in $(seq 1 "$MIS"); do args+=("MN$i-ED209A=$T/auth/keys/MN$i-ED209A.lease.key"); done
REXX_PATH="$KIT/deps:$KIT/deps/alchemy:$(dirname "$REXX_BIN")" "$REXX_BIN" "$KIT/installer/estate_decider_keys.rex" "$DK" "${args[@]}" >"$T/dk.out" 2>&1 || { echo "FAIL estate decider keys"; cat "$T/dk.out"; exit 1; }
chmod 0644 "$DK"
for i in $(seq 1 "$MIS"); do
  N=MN$i-ED209A; ( source "$T/auth/nodes/$N/node.env"; umask 077; printf '%s\n' "$GRID_MU_KEY_HEX" > "$T/mukey$i"
  GRID_GUEST_NEWSHELL="$T/nsh" GRID_GUEST_BUSYBOX="$BUSYBOX" GRID_GUEST_MUKEY_FILE="$T/mukey$i" GRID_GUEST_LEASE_KEY_FILE="$T/auth/keys/$N.lease.key" GRID_GUEST_DECIDER_KEYS_FILE="$DK" \
    GRID_GUEST_SITE=uk-london bash "$KIT/scripts/build_grid_mn_initramfs.sh" "$KIT/deps/rexxos-dev5-base-initramfs.cpio" "$T/$N.cpio" REXXOS-GRID-1 "$N" MU-ED209A t @file \
    "$GRID_ROUTE_ID" "$GRID_MU_MAC" "$T/auth/nodes/$N/peers.manifest" "$T/auth/nodes/$N/peers-connect" "$T/auth/nodes/$N/xtp.routes.tsv" >"$T/img$i.out" 2>&1 ) \
    && pass "MI image $N built ($(stat -c %s "$T/$N.cpio") bytes)" || { fail "image $N"; tail -5 "$T/img$i.out"; exit 1; }
done
# --- the MU: bridge with its commissioned MAC, a TAP per MI (QEMU holds it), the receiver ---
ip netns add "${NS}mu"; ip -n "${NS}mu" link set lo up
ip -n "${NS}mu" link add rexxos-xtp0 type bridge; ip -n "${NS}mu" link set rexxos-xtp0 address 02:52:00:01:00:01; ip -n "${NS}mu" link set rexxos-xtp0 up
for i in $(seq 1 "$MIS"); do
  ip -n "${NS}mu" tuntap add dev "xtp000$i" mode tap; ip -n "${NS}mu" link set "xtp000$i" master rexxos-xtp0; ip -n "${NS}mu" link set "xtp000$i" up
done
MUD="$T/mu"; mkdir -p "$MUD"
( set -a; source "$T/auth/mus/MU-ED209A/mu.env"; set +a
  export GRID_ROOT="$MUD" GRID_MU_ADMISSION_MANIFEST="$T/auth/mus/MU-ED209A/admission.manifest" XTP_ROUTE_FILE="$T/auth/mus/MU-ED209A/xtp.routes.tsv"
  export XTP_HEALTH_FILE="$MUD/xtp-path-health.tsv" QF_XTP_PACKAGE_ROOT="$KIT" REXX="$REXX_BIN"
  export LD_LIBRARY_PATH="$KIT/xtp/dev38/lib:$KIT/xtp/upstream-dev18/lib:$KIT/deps/fast:$KIT/deps/fast/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
  export REXX_PATH="$KIT/xtp/dev38/rexx:$KIT/deps/socket-provider-dev14/src:$KIT/deps/qf:$KIT/deps:$KIT/deps/fast/lib:$KIT/deps/alchemy:$KIT/grid:$KIT/rto2:$KIT/host:$(dirname "$REXX_BIN")"
  exec ip netns exec "${NS}mu" bash "$KIT/scripts/grid_mu_xtp_server.sh" ) >"$T/mu.out" 2>"$T/mu.err" & PIDS="$PIDS $!"
for _ in $(seq 1 200); do grep -q 'SESSION SERVICE READY' "$T/mu.err" 2>/dev/null && break; sleep .1; done
grep -q 'SESSION SERVICE READY' "$T/mu.err" && pass "MU receiver started" || { fail "MU receiver did not start"; tail -5 "$T/mu.err"; exit 1; }
# --- each MI boots: the kernel, its initramfs, init-grid.c as PID 1, as run_mi_foreground.sh starts it ---
for i in $(seq 1 "$MIS"); do
  N=MN$i-ED209A; mac=$(source "$T/auth/nodes/$N/node.env"; echo "$GRID_NODE_MAC")
  ip netns exec "${NS}mu" "$QEMU" -machine "q35,accel=$accel" -cpu "$cpu" -m 256M -smp 1 -nodefaults -no-reboot -display none \
    -kernel "$GRID_KERNEL" -initrd "$T/$N.cpio" -append 'console=hvc0 rdinit=/init panic=-1' \
    -chardev "file,id=console,path=$T/$N.console" -device virtio-serial-pci -device virtconsole,chardev=console \
    -netdev "tap,id=n,ifname=xtp000$i,script=no,downscript=no" -device "virtio-net-pci,netdev=n,mac=$mac" -device virtio-rng-pci \
    >"$T/$N.qemu" 2>&1 & PIDS="$PIDS $!"
  log "booting $N mac=$mac"
done
# --- watch: every MI's console and the MU, until every MI is registered and acknowledged, or WAIT ---
start=$(date +%s); seen=""
while :; do
  done_all=1
  for i in $(seq 1 "$MIS"); do N=MN$i-ED209A
    for ev in "XTP L2 READY" "PLATFORM READY" "PLATFORM FAIL" "GRID MI REGISTER-ACK" "GRID MI HEARTBEAT-ACK"; do
      k="$N:$ev"; [[ $seen == *"|$k|"* ]] && continue
      if grep -q "$ev" "$T/$N.console" 2>/dev/null; then seen="$seen|$k|"; log "$N console: $(grep -m1 "$ev" "$T/$N.console" | tr -d '\r' | cut -c1-180)"; fi
    done
    grep -q "GRID PLATFORM node=$N " "$T/mu.err" && [[ $seen != *"|$N:mu|"* ]] && { seen="$seen|$N:mu|"; log "MU: $(grep -m1 "GRID PLATFORM node=$N " "$T/mu.err" | cut -c1-200)"; }
    [[ $seen == *"|$N:PLATFORM FAIL|"* ]] && done_all=1 && break 2
    [[ $seen == *"|$N:GRID MI HEARTBEAT-ACK|"* && $seen == *"|$N:mu|"* ]] || done_all=0
  done
  (( done_all )) && break
  (( $(date +%s) - start > WAIT )) && { log "WAIT ${WAIT}s over"; break; }
  sleep 5
done
# --- verdicts ---
for i in $(seq 1 "$MIS"); do N=MN$i-ED209A; C="$T/$N.console"
  # the kernel's own messages do not reach hvc0 (it registers after them); init-grid.c's first line proves the kernel
  # booted this image and ran its /init as PID 1
  grep -q 'RexxOS GRID MI: XTP L2 READY interface=eth0' "$C" && pass "$N the RexxOS kernel booted the image and ran init-grid.c: $(grep -m1 -o 'XTP L2 READY.*' "$C" | tr -d '\r')" \
    || fail "$N no line from init-grid.c (console: $(tail -c 300 "$C" 2>/dev/null | tr '\n' ' '))"
  grep -q 'PLATFORM READY platform=rexxos-mi-qemu-linux version=1.0 slots=1 arch=x86_64 zone=UK site=uk-london contract=1' "$C" \
    && pass "$N init-grid.c ran the platform check before its agents: $(grep -m1 -o 'PLATFORM READY.*' "$C" | tr -d '\r')" \
    || fail "$N no PLATFORM READY from init ($(grep -E 'PLATFORM (SLOT|FAIL)' "$C" | head -5 | tr '\n' ' '))"
  ! grep -q 'PLATFORM SLOT MISSING' "$C" && pass "$N no slot missing" || fail "$N slots missing: $(grep 'PLATFORM SLOT MISSING' "$C" | head -5 | tr '\n' ' ')"
  grep -q "GRID PLATFORM node=$N platform=rexxos-mi-qemu-linux version=1.0 slots=1 arch=x86_64 zone=UK site=uk-london" "$T/mu.err" \
    && pass "MU registered $N with its platform" || fail "MU has no GRID PLATFORM line for $N"
  grep -q 'GRID MI HEARTBEAT-ACK' "$C" && pass "$N heartbeat acknowledged by the MU over its virtio NIC" || fail "$N no heartbeat ack"
  [[ -f $MUD/registrations/$N.json ]] && pass "$N registration on the MU" || fail "$N no registration file on the MU"
done
if (( MIS > 1 )); then grep -q 'GRID LINK UP from=MN1-ED209A to=MN2-ED209A' "$T/MN1-ED209A.console" && pass "MI to MI: GRID LINK UP MN1-ED209A to MN2-ED209A through the MU bridge" || fail "no MI-to-MI link"; fi
! grep -q 'GRID PLATFORM REFUSED' "$T/mu.err" && pass "MU refused no MI" || fail "MU refused: $(grep 'GRID PLATFORM REFUSED' "$T/mu.err" | head -2)"
mkdir -p "${EVIDENCE:-$T/evidence}"; for f in "$T"/*.console "$T/mu.err"; do [[ -f $f ]] && tail -c 20000 "$f" > "${EVIDENCE:-$T/evidence}/$(basename "$f")"; done
log "consoles and the MU log copied to ${EVIDENCE:-$T/evidence (removed on exit unless KEEP=1)}"
[[ $rc == 0 ]] && echo "PASS G7.1 booted grid: one MU, $MIS MI(s), kernel $KVER and init-grid.c, accel=$accel" || echo "FAIL G7.1 booted grid (accel=$accel, kernel $KVER)"
exit $rc

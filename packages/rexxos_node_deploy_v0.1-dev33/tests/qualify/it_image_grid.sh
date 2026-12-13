#!/usr/bin/env bash
# One MU and two MIs from real G6 MI images, in network namespaces, with the commissioning's own MACs, routes,
# manifests and keys.  The MU bridge has a TAP per MI, held by tap_guest_relay.py in QEMU's place.  Each MI runs
# its image's own programs (chroot into the extracted initramfs) as init-grid.c starts them: the session server,
# the registration agent, the mesh probe and the job runner.  A job is submitted on the MU.
# Needs root.  Does not boot a kernel: the MI kernel, init and QEMU are not tested here.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 9 Dec 2026; G7 (13 Dec 2026): the platform, its slots, its version.
#   KIT=<G6 kit grid dir, native XTP built> REXX_BIN=<rexx> BUSYBOX=<static busybox> bash tests/it_image_grid.sh [SECONDS]
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
: "${KIT:?}" "${REXX_BIN:?}" "${BUSYBOX:?}"
RUN=${1:-75}
T=$(mktemp -d); NS="g6it$$"; PIDS=""
cleanup() { for p in $PIDS; do kill "$p" 2>/dev/null; done; sleep .3; for p in $PIDS; do kill -9 "$p" 2>/dev/null; done
  for i in 1 2; do umount "$T/mi$i/proc" "$T/mi$i/dev" 2>/dev/null; done
  for x in mu mi1 mi2; do ip netns del "$NS$x" 2>/dev/null; done; rm -rf "$T"; }
trap cleanup EXIT
PV=$(awk '/^platform_version /{print $2}' "$KIT/PLATFORM")   # dev33: the kit's own platform version (G7.2: 1.1)
CHROOT=$(command -v chroot); rc=0; pass() { echo "PASS $*"; }; fail() { echo "FAIL $*"; rc=1; }
# --- commissioning and images (build_host.sh's per-MI steps, without kernel or stage) ---
GRID_XTP_UDP_PORT=39336 bash "$KIT/scripts/generate_grid_commissioning.sh" "$KIT/config/grid-minimum-8x2-xtp.txt" "$T/auth" >/dev/null
mkdir -p "$T/nsh/src" "$T/nsh/bin" "$T/nsh/etc"; : > "$T/nsh/src/ShellSystem.cls"; : > "$T/nsh/bin/nsh_xtp.rex"; : > "$T/nsh/etc/newshell.policy"
# G7: a kit without the MI profile is refused by the image build; the real kit (G54_HOME) is needed for the platform check
: > "$T/nsh/src/ShellPlatform.cls"; : > "$T/nsh/src/ShellMi.cls"
# G54_HOME=<rexxos-node-deploy bundle>: the images carry the bundle's real NewShell kit and the test also runs the
# G5.4 split job (examples/g54) over the two MIs: Storage Fabric, Memory Fabric, partial results, NewShell reducer.
if [[ -n ${G54_HOME:-} ]]; then rm -rf "$T/nsh"; mkdir -p "$T/nshkit"; tar -xzf "$G54_HOME/newshell/newshell-kit.tar.gz" -C "$T/nshkit"; ln -s "$T/nshkit/opt/newshell" "$T/nsh"; fi
# G6: the Estate Jobs decider public keys of both MIs, derived as build_host.sh derives them (REQ-00009531)
DK="$T/estate-decider-keys"
REXX_PATH="$KIT/deps:$KIT/deps/alchemy:$(dirname "$REXX_BIN")" "$REXX_BIN" "$KIT/installer/estate_decider_keys.rex" "$DK" \
  MN1-ED209A="$T/auth/keys/MN1-ED209A.lease.key" MN2-ED209A="$T/auth/keys/MN2-ED209A.lease.key" >"$T/dk.out" 2>&1 || { echo "FAIL estate decider keys"; cat "$T/dk.out"; exit 1; }
chmod 0644 "$DK"
for i in 1 2; do
  N=MN$i-ED209A; ( source "$T/auth/nodes/$N/node.env"; umask 077; printf '%s\n' "$GRID_MU_KEY_HEX" > "$T/mukey$i"
  GRID_GUEST_NEWSHELL="$T/nsh" GRID_GUEST_BUSYBOX="$BUSYBOX" GRID_GUEST_MUKEY_FILE="$T/mukey$i" GRID_GUEST_LEASE_KEY_FILE="$T/auth/keys/$N.lease.key" GRID_GUEST_DECIDER_KEYS_FILE="$DK" \
    GRID_GUEST_SITE=uk-london bash "$KIT/scripts/build_grid_mn_initramfs.sh" "$KIT/deps/rexxos-dev5-base-initramfs.cpio" "$T/mi$i.cpio" REXXOS-GRID-1 "$N" MU-ED209A t @file \
    "$GRID_ROUTE_ID" "$GRID_MU_MAC" "$T/auth/nodes/$N/peers.manifest" "$T/auth/nodes/$N/peers-connect" "$T/auth/nodes/$N/xtp.routes.tsv" >/dev/null ) || { echo "FAIL image $N"; exit 1; }
  mkdir -p "$T/mi$i"; (cd "$T/mi$i" && cpio -idmu --quiet < "$T/mi$i.cpio")
  mkdir -p "$T/mi$i/proc" "$T/mi$i/dev" "$T/mi$i/tmp" "$T/mi$i/var/grid"; mount -t proc proc "$T/mi$i/proc"; mount --bind /dev "$T/mi$i/dev"
done
grep -q 'RFC 8032' "$T/dk.out" && cmp -s "$DK" "$T/mi1/etc/grid/estate-decider-keys" && cmp -s "$DK" "$T/mi2/etc/grid/estate-decider-keys" \
  && [[ $(stat -c %a "$T/mi1/etc/grid/estate-decider-keys") == 644 && $(grep -c '^MN[12]-ED209A [0-9a-f]\{64\}$' "$DK") == 2 ]] \
  && pass "both images carry the same Estate Jobs decider keys, one per MI, public, mode 644" || fail "estate decider keys in the images"
[[ ! -e $T/mi1/usr/local/bin/qf-xtp-rpc ]] && pass "image has no qf-xtp-rpc" || fail "image still has qf-xtp-rpc"
# G7: every image carries its versioned platform, its site and zone, and the label table in both forms
for i in 1 2; do R="$T/mi$i"
  grep -q '^platform rexxos-mi-qemu-linux$' "$R/etc/grid/platform" && grep -q '^slots 1$' "$R/etc/grid/platform" && grep -q "^node MN$i-ED209A$" "$R/etc/grid/platform" \
    && grep -q '^arch x86_64$' "$R/etc/grid/platform" && grep -q '^newshell ' "$R/etc/grid/platform" && [[ $(cat "$R/etc/grid/site") == uk-london && $(cat "$R/etc/grid/zone") == UK ]] \
    && grep -q '^FVEY=UK US CA AU NZ$' <(tr ';' '\n' < "$R/etc/grid/labels.env") \
    && pass "MN$i image: platform $(awk '$1=="platform_version"{print $2}' "$R/etc/grid/platform"), slot contract 1, x86_64, site uk-london, zone UK, label table" \
    || fail "MN$i image platform files: $(tr '\n' ' ' < "$R/etc/grid/platform" | cut -c1-200)"
done
# G7: an image cannot be built without a site, nor from a NewShell kit without the MI profile
( N=MN1-ED209A; source "$T/auth/nodes/$N/node.env"
  GRID_GUEST_NEWSHELL="$T/nsh" GRID_GUEST_BUSYBOX="$BUSYBOX" GRID_GUEST_MUKEY_FILE="$T/mukey1" GRID_GUEST_LEASE_KEY_FILE="$T/auth/keys/$N.lease.key" GRID_GUEST_DECIDER_KEYS_FILE="$DK" \
    bash "$KIT/scripts/build_grid_mn_initramfs.sh" "$KIT/deps/rexxos-dev5-base-initramfs.cpio" "$T/nosite.cpio" REXXOS-GRID-1 "$N" MU-ED209A t @file \
    "$GRID_ROUTE_ID" "$GRID_MU_MAC" "$T/auth/nodes/$N/peers.manifest" "$T/auth/nodes/$N/peers-connect" "$T/auth/nodes/$N/xtp.routes.tsv" ) >"$T/nosite.out" 2>&1 \
  && fail "an image was built without GRID_GUEST_SITE" || { grep -q 'GRID_GUEST_SITE' "$T/nosite.out" && pass "no image without a site (GRID_GUEST_SITE)" || fail "no-site refusal: $(tail -1 "$T/nosite.out")"; }
mkdir -p "$T/nsh-old/src" "$T/nsh-old/bin" "$T/nsh-old/etc"; : > "$T/nsh-old/src/ShellSystem.cls"; : > "$T/nsh-old/bin/nsh_xtp.rex"; : > "$T/nsh-old/etc/newshell.policy"
( N=MN1-ED209A; source "$T/auth/nodes/$N/node.env"
  GRID_GUEST_SITE=uk-london GRID_GUEST_NEWSHELL="$T/nsh-old" GRID_GUEST_BUSYBOX="$BUSYBOX" GRID_GUEST_MUKEY_FILE="$T/mukey1" GRID_GUEST_LEASE_KEY_FILE="$T/auth/keys/$N.lease.key" GRID_GUEST_DECIDER_KEYS_FILE="$DK" \
    bash "$KIT/scripts/build_grid_mn_initramfs.sh" "$KIT/deps/rexxos-dev5-base-initramfs.cpio" "$T/oldnsh.cpio" REXXOS-GRID-1 "$N" MU-ED209A t @file \
    "$GRID_ROUTE_ID" "$GRID_MU_MAC" "$T/auth/nodes/$N/peers.manifest" "$T/auth/nodes/$N/peers-connect" "$T/auth/nodes/$N/xtp.routes.tsv" ) >"$T/oldnsh.out" 2>&1 \
  && fail "an image was built from a NewShell kit without the MI profile" || { grep -q 'no MI profile' "$T/oldnsh.out" && pass "no image from a NewShell kit without the MI profile" || fail "old-kit refusal: $(tail -1 "$T/oldnsh.out")"; }
for i in 1 2; do k="$T/mi$i/etc/grid/lease-signing.key"
  [[ $(stat -c %a "$k") == 600 && $(cat "$k") == "$(cat "$T/auth/keys/MN$i-ED209A.lease.key")" ]] && pass "MN$i lease-signing key issued by the authority, in the image at mode 600" || fail "MN$i lease-signing key"; done
[[ $(cat "$T/mi1/etc/grid/lease-signing.key") != "$(cat "$T/mi2/etc/grid/lease-signing.key")" ]] && pass "each MI has its own lease-signing key" || fail "MIs share a lease-signing key"
# --- network: the MU bridge (its commissioned MAC), a TAP per MI, MIs with their commissioned MACs ---
for x in mu mi1 mi2; do ip netns add "$NS$x"; ip -n "$NS$x" link set lo up; done
ip -n "${NS}mu" link add rexxos-xtp0 type bridge; ip -n "${NS}mu" link set rexxos-xtp0 address 02:52:00:01:00:01; ip -n "${NS}mu" link set rexxos-xtp0 up
for i in 1 2; do
  ip link add "g${i}a$$" type veth peer name "g${i}b$$"
  ip link set "g${i}a$$" netns "${NS}mi$i"; ip -n "${NS}mi$i" link set "g${i}a$$" name eth0
  ip -n "${NS}mi$i" link set eth0 address "02:52:00:01:0$i:01"; ip -n "${NS}mi$i" link set eth0 up
  ip link set "g${i}b$$" netns "${NS}mu"; ip -n "${NS}mu" link set "g${i}b$$" up
  ip -n "${NS}mu" tuntap add dev "xtp000$i" mode tap; ip -n "${NS}mu" link set "xtp000$i" master rexxos-xtp0; ip -n "${NS}mu" link set "xtp000$i" up
  ip netns exec "${NS}mu" python3 "$HERE/tap_guest_relay.py" "xtp000$i" "g${i}b$$" >"$T/relay$i.out" 2>"$T/relay$i.err" & PIDS="$PIDS $!"
done
sleep 1
# --- the MU's receiver, as run_mu_foreground.sh queue starts it ---
MUD="$T/mu"; mkdir -p "$MUD"
( set -a; source "$T/auth/mus/MU-ED209A/mu.env"; set +a
  export GRID_ROOT="$MUD" GRID_MU_ADMISSION_MANIFEST="$T/auth/mus/MU-ED209A/admission.manifest" XTP_ROUTE_FILE="$T/auth/mus/MU-ED209A/xtp.routes.tsv"
  export XTP_HEALTH_FILE="$MUD/xtp-path-health.tsv" QF_XTP_PACKAGE_ROOT="$KIT" REXX="$REXX_BIN"
  export QF_XTP_RECEIPT_RENEW=${GRID_IT_MU_RENEW:-12}   # G6 S1: renew often here, so the test crosses several renewals
  export LD_LIBRARY_PATH="$KIT/xtp/dev38/lib:$KIT/xtp/upstream-dev18/lib:$KIT/deps/fast:$KIT/deps/fast/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
  export REXX_PATH="$KIT/xtp/dev38/rexx:$KIT/deps/socket-provider-dev14/src:$KIT/deps/qf:$KIT/deps:$KIT/deps/fast/lib:$KIT/deps/alchemy:$KIT/grid:$KIT/rto2:$KIT/host:$(dirname "$REXX_BIN")"
  exec ip netns exec "${NS}mu" bash "$KIT/scripts/grid_mu_xtp_server.sh" ) >"$T/mu.out" 2>"$T/mu.err" & MUPID=$!; PIDS="$PIDS $MUPID"
for _ in $(seq 1 100); do grep -q 'SESSION SERVICE READY' "$T/mu.err" 2>/dev/null && break; sleep .1; done
grep -q 'SESSION SERVICE READY' "$T/mu.err" && pass "MU receiver started: $(grep -m1 'SESSION SERVICE READY' "$T/mu.err")" || { fail "MU receiver did not start"; tail -5 "$T/mu.err"; }
# --- each MI: init-grid.c's environment and processes, from the image ---
for i in 1 2; do
  N=MN$i-ED209A; R="$T/mi$i"; mukey=$(cat "$R/etc/grid/mu-key")
  # G7: init's environment, local slots included (the test checks each value is in init-grid.c)
  E=(PATH=/usr/local/bin:/bin HOME=/ TMPDIR=/tmp LANG=C LC_ALL=C LD_LIBRARY_PATH=/usr/local/lib:/opt/newshell/lib:/lib/x86_64-linux-gnu
     REXX_PATH=/opt/rexxos/lib:/usr/local/bin:/boot:/opt/newshell/src NEWSHELL_PROFILE=MI NEWSHELL_LOG=/var/grid/log/newshell.log REXXOS_PLATFORM_DIR=/etc/grid
     "GRID_LABELS=$(cat "$R/etc/grid/labels.env")" XTP_ROUTE_FILE=/etc/grid/xtp.routes.tsv XTP_HEALTH_FILE=/var/grid/xtp-path-health.tsv
     QF_XTP_SERVICE=queue.transport QF_XTP_SESSION_PROTECTION=none)
  if [[ $i == 1 ]]; then miss=""; for kv in "${E[@]}"; do k=${kv%%=*}; v=${kv#*=}; [[ $k == GRID_LABELS ]] && continue
      [[ $k == LD_LIBRARY_PATH ]] && v=${v%:/lib/x86_64-linux-gnu}
      grep -qF "\"$k\",\"$v" "$KIT/guest/init-grid.c" || miss="$miss $k"; done
    [[ -z $miss ]] && pass "the MIs run with init-grid.c's own environment" || fail "the test's MI environment is not init's:$miss"; fi
  # G7: the platform check, as init runs it before any agent
  ip netns exec "${NS}mi$i" env -i "${E[@]}" "$CHROOT" "$R" /usr/local/bin/rexx /boot/platform-check.rex /etc/grid >"$T/mi$i.platform" 2>&1
  if [[ $? == 0 ]] && grep -q 'PLATFORM READY platform=rexxos-mi-qemu-linux .*slots=1 arch=x86_64 zone=UK site=uk-london' "$T/mi$i.platform"; then pass "MN$i $(grep -o 'PLATFORM READY.*' "$T/mi$i.platform")"
  else fail "MN$i platform check: $(tr '\n' ' ' < "$T/mi$i.platform" | cut -c1-300)"; fi
  if [[ $i == 1 ]]; then
    ip netns exec "${NS}mi$i" env -i "${E[@]}" NEWSHELL_PROFILE=HOST "$CHROOT" "$R" /usr/local/bin/rexx /boot/platform-check.rex /etc/grid >"$T/mi$i.platform-neg" 2>&1
    [[ $? == 1 ]] && grep -q 'PLATFORM SLOT MISSING env.NEWSHELL_PROFILE is HOST' "$T/mi$i.platform-neg" && grep -q 'PLATFORM FAIL 1 slot' "$T/mi$i.platform-neg" \
      && pass "MN1 with NEWSHELL_PROFILE=HOST: the platform check fails and names the slot" || fail "negative platform check: $(tail -2 "$T/mi$i.platform-neg")"
  fi
  ip netns exec "${NS}mi$i" env -i "${E[@]}" QF_XTP_MANAGER_NAME="GRID.MN.$N" QF_XTP_ROOT=/var/grid/qf-mi QF_XTP_RECEIVER_RECEIPTS=1024 QF_XTP_RECEIPT_RENEW=512 QF_XTP_PEERS=/etc/grid/peers.manifest \
     QF_XTP_LISTEN_PEERS=GRID.MU.MU-ED209A "$CHROOT" "$R" /usr/local/bin/rexx /boot/qf-xtp-session-server.rex >"$T/mi$i.server" 2>&1 & PIDS="$PIDS $!"; echo $! > "$T/mi$i.server.pid"
  sleep 1
  ip netns exec "${NS}mi$i" env -i "${E[@]}" "$CHROOT" "$R" /usr/local/bin/rexx /boot/grid-mn-agent.rex REXXOS-GRID-1 "$N" MU-ED209A t GRID.MU.MU-ED209A \
     /etc/grid/xtp.routes.tsv "$mukey" queue.transport /var/grid/register "$i" 0 10 >"$T/mi$i.agent" 2>&1 & PIDS="$PIDS $!"; echo $! > "$T/mi$i.agent.pid"
  ip netns exec "${NS}mi$i" env -i "${E[@]}" "$CHROOT" "$R" /usr/local/bin/rexx /boot/grid-mesh-probe-all.rex "$N" "$i" /etc/grid/peers-connect /etc/grid/xtp.routes.tsv \
     queue.transport 0 15 >"$T/mi$i.mesh" 2>&1 & PIDS="$PIDS $!"
  ip netns exec "${NS}mi$i" env -i "${E[@]}" "$CHROOT" "$R" /usr/local/bin/rexx /boot/grid-mn-jobs.rex REXXOS-GRID-1 "$N" MU-ED209A GRID.MU.MU-ED209A \
     /etc/grid/xtp.routes.tsv "$mukey" queue.transport "$i" 5 >"$T/mi$i.jobs" 2>&1 & PIDS="$PIDS $!"; echo $! > "$T/mi$i.jobs.pid"
done
# --- a job, submitted on the MU while the MIs run (grid_job.sh's environment, without host.env) ---
# the job also asks the other MI's NSH service (ADDRESS PATH in that MI's receiver, no shell)
mkdir -p "$T/job"; cat > "$T/job/main.rex" <<'JOB'
say 'G6 job ran in' value('GRID_JOB_ID',,'ENVIRONMENT')
api=.GridJobApi~new
other='MN1-ED209A'; if api~node=other then other='MN2-ED209A'
r=api~callMi(other, 'NSH', .array~of('ls /'))
say 'G6 NSH on' other 'ok='r['ok'] 'code='r['code']
s=api~callMu('STORE-GET', .array~of('/it/input.dat', 0, 64))
say 'G6 STORE-GET ok='s['ok'] 'code='s['code']
exit 0
::requires 'GridJobApi.cls'
JOB
sleep 25
( export QF_XTP_GRID_JOB_DIR="$MUD/jobs" QF_XTP_GRID_SNAPSHOT_DIR="$MUD/registrations" QF_XTP_GRID_STORAGE_DIR="$MUD/storage" QF_XTP_GRID_MU_ID=MU-ED209A
  export LD_LIBRARY_PATH="$KIT/xtp/dev38/lib:$KIT/deps/fast:$KIT/deps/fast/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
  export REXX_PATH="$KIT/xtp/dev38/rexx:$KIT/deps/socket-provider-dev14/src:$KIT/deps/qf:$KIT/deps:$KIT/deps/alchemy:$KIT/host:$KIT/deps/storage:$KIT/deps/memory-fabric-dev9/src:$(dirname "$REXX_BIN")"
  printf 'G6 Storage Fabric input, read by a job on an MI through the MU receiver (STORE-GET)\n' > "$T/input.dat"
  "$REXX_BIN" "$KIT/host/grid-job.rex" store-add "$T/input.dat" /it/input.dat
  "$REXX_BIN" "$KIT/host/grid-job.rex" submit "$T/job" --entry main.rex ) >"$T/submit.out" 2>&1; echo "INFO job submit: $(tail -1 "$T/submit.out")"
if [[ -n ${G54_HOME:-} ]]; then
# the G5.4 parts take both MIs for minutes: submit them once the first job has its result
for _ in $(seq 1 90); do ls "$MUD"/jobs/done/*.result >/dev/null 2>&1 && break; sleep 2; done
( export QF_XTP_GRID_JOB_DIR="$MUD/jobs" QF_XTP_GRID_SNAPSHOT_DIR="$MUD/registrations" QF_XTP_GRID_STORAGE_DIR="$MUD/storage" QF_XTP_GRID_MU_ID=MU-ED209A
  export LD_LIBRARY_PATH="$KIT/xtp/dev38/lib:$KIT/deps/fast:$KIT/deps/fast/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
  export REXX_PATH="$KIT/xtp/dev38/rexx:$KIT/deps/socket-provider-dev14/src:$KIT/deps/qf:$KIT/deps:$KIT/deps/alchemy:$KIT/host:$KIT/deps/storage:$KIT/deps/memory-fabric-dev9/src:$(dirname "$REXX_BIN")"
  "$REXX_BIN" "$KIT/host/grid-job.rex" store-add "$G54_HOME/examples/g54/input.dat" /g54/it-input.dat
  "$REXX_BIN" "$KIT/host/grid-job.rex" split "$G54_HOME/examples/g54/job" --parts 2 --memory 16 --reducer MN2-ED209A --store /g54/it-input.dat --timeout 300 ) >"$T/g54.submit" 2>&1
G54GID=$(sed -n 's/.*GROUP SUBMITTED.*group=\([^ ]*\).*/\1/p' "$T/g54.submit" | head -1)
fi
rss() { awk '/VmRSS/{print $2}' "/proc/$(cat "$1")/status" 2>/dev/null; }
sleep 5; r1a=$(rss "$T/mi1.server.pid"); g1a=$(rss "$T/mi1.agent.pid")
sleep $(( RUN > 30 ? RUN - 30 : 5 ))
r1b=$(rss "$T/mi1.server.pid"); g1b=$(rss "$T/mi1.agent.pid")
# children of the receivers: there must be none (the job runner's job is the one allowed child, in grid-mn-jobs)
kids=""; for p in "$MUPID" $(cat "$T/mi1.server.pid" "$T/mi2.server.pid" "$T/mi1.agent.pid" "$T/mi2.agent.pid"); do for k in $(cat /proc/"$p"/task/*/children 2>/dev/null); do
    # rxapi is ooRexx's own API daemon: the first rexx of a system starts it once (the MI image ships it)
    [[ $(tr '\0' ' ' < /proc/$k/cmdline 2>/dev/null) == rxapi* ]] && continue; kids="$kids $p:$k"; done; done
# --- what happened ---
echo "== MU receiver"; grep -c 'SESSION SERVED' "$T/mu.err" | sed 's/^/  sessions served: /'; grep 'DROPPED\|HANDLER ERROR\|SERVICE ERROR' "$T/mu.err" | head -5 | sed 's/^/  /'
for i in 1 2; do echo "== MI $i"; grep -h 'ACK\|FAIL\|refused\|Error' "$T/mi$i.agent" | tail -2 | sed 's/^/  agent: /'; grep -h 'LINK' "$T/mi$i.mesh" | sort | uniq -c | sort -rn | head -4 | sed 's/^/  mesh: /'; grep -h 'JOB\|Error' "$T/mi$i.jobs" | tail -3 | sed 's/^/  jobs: /'; grep -c 'SESSION SERVED' "$T/mi$i.server" | sed 's/^/  sessions served: /'; done
cat "$T"/relay*.err 2>/dev/null | sed 's/^/  /'
for i in 1 2; do
  [[ -f $MUD/registrations/MN$i-ED209A.json ]] && pass "MU holds MN$i-ED209A's registration" || fail "no registration from MN$i-ED209A"
  grep -q 'HEARTBEAT-ACK\|REGISTER-ACK' "$T/mi$i.agent" && pass "MN$i agent acknowledged by the MU over in-process sessions" || fail "MN$i agent not acknowledged"
done
for i in 1 2; do grep -q "GRID PLATFORM node=MN$i-ED209A platform=rexxos-mi-qemu-linux version=$PV slots=1 arch=x86_64 zone=UK site=uk-london" "$T/mu.err" \
  && pass "the MU registered MN$i-ED209A with its platform (version $PV, slot contract 1)" || fail "MU platform line for MN$i: $(grep -m1 'GRID PLATFORM' "$T/mu.err")"; done
grep -q 'GRID LINK UP from=MN1-ED209A to=MN2-ED209A' "$T/mi1.mesh" && grep -q 'GRID LINK UP from=MN2-ED209A to=MN1-ED209A' "$T/mi2.mesh" && pass "MI to MI on one MU, both ways (direct L2 sessions)" || fail "MI to MI link on one MU"
grep -q 'XTP_SESSION_FORWARDING_UNAVAILABLE' "$T/mi1.mesh" && pass "MI to an MI on another MU refused as forwarding-unavailable (no session through the dev18 forwarder)" || fail "cross-MU refusal not seen"
HEX=$(printf 'G6 job ran in' | od -An -tx1 | tr -d ' \n' | tr a-f A-F)
HEX2=$(printf 'ok=1 code=OK' | od -An -tx1 | tr -d ' \n' | tr a-f A-F)
grep -qs "$HEX2" "$MUD"/jobs/done/*.result && pass "the job called the other MI's NSH service (run by ADDRESS PATH there) and got ok" || fail "NSH call from the job"
HEX3=$(printf 'G6 STORE-GET ok=1' | od -An -tx1 | tr -d ' \n' | tr a-f A-F)
grep -qs "$HEX3" "$MUD"/jobs/done/*.result && pass "the job read a Storage Fabric file through the MU receiver (STORE-GET, G5.4 path)" || fail "STORE-GET from the job: $(grep -h 'STORE' "$T/submit.out" | head -2)"
if [[ -n ${G54_HOME:-} ]]; then
  ( export QF_XTP_GRID_JOB_DIR="$MUD/jobs" QF_XTP_GRID_STORAGE_DIR="$MUD/storage" QF_XTP_GRID_MU_ID=MU-ED209A
    export LD_LIBRARY_PATH="$KIT/xtp/dev38/lib:$KIT/deps/fast:$KIT/deps/fast/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    export REXX_PATH="$KIT/xtp/dev38/rexx:$KIT/deps/socket-provider-dev14/src:$KIT/deps/qf:$KIT/deps:$KIT/deps/alchemy:$KIT/host:$KIT/deps/storage:$KIT/deps/memory-fabric-dev9/src:$(dirname "$REXX_BIN")"
    "$REXX_BIN" "$KIT/host/grid-job.rex" group "$G54GID" --wait ${G54_WAIT:-300} ) >"$T/g54.out" 2>&1
  o=$(cat "$T/g54.out"); bad=''
  [[ $(grep -o ' DONE node=' <<<"$o" | wc -l) == 2 ]] || bad="$bad not-2-done"
  [[ $(grep -o 'digest_ok=1' <<<"$o" | wc -l) == 2 ]] || bad="$bad storage"
  [[ $(grep -o 'content_ok=1' <<<"$o" | wc -l) == 2 ]] || bad="$bad peer-memory"
  [[ $(grep -o 'partial=1' <<<"$o" | wc -l) == 2 ]] || bad="$bad partials"
  grep -q 'COMBINED total=' <<<"$o" && grep -q 'parts=2' <<<"$o" && grep -q 'same_file=1' <<<"$o" || bad="$bad combined"
  grep -q 'REDUCER NEWSHELL' <<<"$o" || bad="$bad reducer-newshell"
  [[ -z $bad ]] && pass "G5.4 split job (examples/g54): 2 parts, Storage Fabric, Memory Fabric, partials combined, NewShell reducer" \
    || { fail "G5.4 split job:$bad"; grep -h 'FAIL\|Error\|error' "$T/g54.out" | head -4 | sed 's/^/  /'; }
fi
grep -qs "$HEX" "$MUD"/jobs/done/*.result && pass "job submitted on the MU ran on an MI; its result is in the MU's job store" || fail "job result not seen"
if [[ -z $kids ]]; then pass "no child process of the MU receiver, the MI receivers or the MI agents"
else fail "child processes:$kids"; for pc in $kids; do c=${pc#*:}; echo "   parent ${pc%%:*}: $(tr '\0' ' ' < /proc/${pc%%:*}/cmdline | cut -c1-80) child $c: $(tr '\0' ' ' < /proc/$c/cmdline 2>/dev/null | cut -c1-80)"; done; fi
# G7: an MI that speaks another slot contract is not registered: MN2's agent once more, with a platform of contract 2
R="$T/mi2"; mkdir -p "$R/etc/grid-slots2"; cp -a "$R/etc/grid/." "$R/etc/grid-slots2/"; sed -i 's/^slots 1$/slots 2/' "$R/etc/grid-slots2/platform"
before=$(stat -c %Y "$MUD/registrations/MN2-ED209A.json" 2>/dev/null)
ip netns exec "${NS}mi2" env -i "${E[@]}" REXXOS_PLATFORM_DIR=/etc/grid-slots2 "$CHROOT" "$R" /usr/local/bin/rexx /boot/grid-mn-agent.rex REXXOS-GRID-1 MN2-ED209A MU-ED209A t GRID.MU.MU-ED209A \
   /etc/grid/xtp.routes.tsv "$(cat "$R/etc/grid/mu-key")" queue.transport /var/grid/register-slots2 2 1 1 >"$T/mi2.slots2" 2>&1
sleep 2
grep -q "GRID PLATFORM REFUSED node=MN2-ED209A platform=rexxos-mi-qemu-linux version=$PV slots=2" "$T/mu.err" && [[ $(stat -c %Y "$MUD/registrations/MN2-ED209A.json" 2>/dev/null) == "$before" ]] \
  && pass "an MI declaring slot contract 2 is refused by the MU; its registration is not written" || fail "slot contract 2: $(grep -m1 'PLATFORM REFUSED' "$T/mu.err") $(tail -2 "$T/mi2.slots2")"
nren=$(grep -c 'QF XTP HANDLER RENEW receipts=' "$T/mu.err"); nreg=$(grep -c 'SESSION SERVED' "$T/mu.err")
(( nren >= 1 )) && [[ -d $MUD/qf-mu-receiver && ! -e $MUD/qf-mu-receiver/traffic.log && ! -e $MUD/qf-mu ]] && ! grep -q 'RECEIPT_CAPACITY' "$T/mu.err" \
  && pass "MU receiver in MI mode on its own root, no traffic.log, renewed $nren times over $nreg sessions (G6 S1)" || fail "MU receiver S1: renewals=$nren root=$(ls "$MUD")"
echo "INFO MN1 receiver RSS ${r1a} -> ${r1b} kB, agent RSS ${g1a} -> ${g1b} kB over $(( RUN > 30 ? RUN - 30 : 5 )) s"
[[ $rc -eq 0 ]] && echo "PASS G7 grid from real MI images: one MU, two MIs, sessions only, versioned platform, every local slot" || echo "FAIL G7 grid from real MI images"
[[ -n ${IT_KEEP:-} ]] && { mkdir -p "$IT_KEEP"; cp "$T"/mu.err "$T"/mi1.* "$T"/mi2.* "$T"/submit.out "$IT_KEEP"/ 2>/dev/null; cp -r "$MUD/jobs" "$IT_KEEP"/ 2>/dev/null; }
exit $rc

#!/bin/bash
# boot.sh LAYER.cpio NODE_FOLDER NAME [keep] -- boots Cornerman's MI twice under QEMU and asks it over HTTPS.  Claude (Opus 5.6)
#   LAYER from layer.sh, NODE_FOLDER from state.sh (or a folder that an earlier run kept).  Log: $BENCH/logs/NAME.log, last line RC=0 when all is well.
#   keep: the state after the test is copied to $BENCH/scratch/after-NAME, so that another version can be started on it (a rollback).
#   OUTSIDE=1 when the layer was built with the outside lines.   About 6 minutes.  Run it in the background and wait for RC=.
set -uo pipefail
: "${BENCH:?. env.sh first}"; L=$1; S=$2; NAME=$3; LOG=$BENCH/logs/$NAME.log; bash "$BENCH_KIT/scratchcert.sh" "$BENCH"
RUNS=$(cpio -i --quiet --to-stdout etc/grid/service < "$L" 2>/dev/null | grep -c "^run ")
env RUNS="$RUNS" ${4:+KEEP=1} ${OUTSIDE:+OUTSIDE=1} GRID_SERVICE_SHARE_TRANSPORT=virtiofs KIT="$BENCH/kit/grid" REXX_BIN="$BUNDLE/runtime/oorexx/bin/rexx" BUSYBOX="$(ls "$BUNDLE"/grid/busybox-static-*3.1)" \
  GRID_KERNEL="$BENCH/rexxos-bzImage" G54_HOME="$BUNDLE" LAYERS="$BENCH/layers/cornerman-native.cpio $BENCH/layers/libffi.cpio $L" MI_BUILD="$BUNDLE/mi_build.sh" NODE_SRC="$S" \
  TLS_CRT="$BENCH/scratch/tls.crt" TLS_KEY="$BENCH/scratch/tls.key" TESTMAIL=1 WAIT="${WAIT:-900}" timeout 5400 bash "$BUNDLE/tests/qualify/it_boot_service.sh" > "$LOG" 2>&1
rc=$?
if [ -n "${4:-}" ]; then K=$(sed -n 's/^kept //p' "$LOG" | tail -1); A=$BENCH/scratch/after-$NAME; rm -rf "${A:?}"; mkdir "$A"
  for d in state logs plugins role; do cp -a "$K/share/state/$d" "$A/"; done; cp -a "$S/secrets" "$A/"; rm -f "$A/state/listener.stop"; case "$K" in /var/tmp/g8svc.*) rm -rf "$K";; esac; fi
echo "RC=$rc" >> "$LOG"; grep -E "^FAIL|over TLS on the service NIC|signs the person|^RC=" "$LOG"; exit $rc

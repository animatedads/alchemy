#!/bin/bash
# run_tests.sh -- rexxos_umi_starter v0.1-dev7.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 24 Dec 2026.
# Needs rexx and REPO_ROOT, a clone of the estate.
set -u; cd "$(dirname "$0")" || exit 2; H=$PWD; P=${REPO_ROOT:?a clone of the estate}/packages; ulimit -c 0
E=$P/rexxos_grid_emulator_v0.1-dev70; B=$P/rexxos_umi_guest_bundles_v0.1-dev9
for d in $E $B $P/oorexx_cornerman_v0.1-dev38 $P/oorexx_queue_fabric_v0.9-dev15 $P/oorexx_umi_crypto_v0.1-dev1 $P/umi_abi2_witness_v0.1-dev5; do [ -d "$d" ] || { echo "FAIL $d is not there"; exit 2; }; done
W=$(mktemp -d "${TMPDIR:-/tmp}/umi_starter.XXXXXX"); trap 'rm -rf -- "${W:?}"' EXIT
OLDL=${LD_LIBRARY_PATH:-}; OLDP=${REXX_PATH:-}
export LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export REXX_PATH="$H/src:$E/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src:$P/oorexx_queue_fabric_v0.9-dev15/src:$P/alchemy_objects_v0.8/src:$P/oorexx_socket_provider/src:$P/oorexx_cornerman_v0.1-dev38:$P/oorexx_unix_socket_v0.6${REXX_PATH:+:$REXX_PATH}"
rexx "$B/bin/umi-bundles.rex" "$W/bundles" bank || { echo "FAIL the guest"; exit 1; }
export GRID_UMI_GUEST=bank GRID_UMI_BANK_BUNDLE="$W/bundles/bank" GRID_UMI_QEMU="$B/qemu-umi/qemu-umi" GRID_UMI_ACCEL=tcg GRID_UMI_BOOT=rom GRID_UMI_BIOS="$P/umi_abi2_witness_v0.1-dev5/bios/umi-bios.bin" GRID_REXX="$(command -v rexx)"
bad=0
for t in "starter $W/s $P/oorexx_umi_crypto_v0.1-dev1/lib/umicrypto.so" "fabric $W/f" "relay $W/r"; do
  set -- $t; echo "== unit_$1.rex"
  timeout -s KILL 500 rexx "tests/unit_$1.rex" "$2" ${3:+"$3"} > "$W/log" 2>&1; rc=$?
  grep -v "^     note:" "$W/log"; [ $rc = 0 ] || { echo "FAIL unit_$1.rex rc $rc"; bad=1; }
done
echo "== two nodes, each with its own xtpd (dev4; XTP over UDP: raw IP needs root)"
mkdir "$W/x"; tar -xzf "$P/xtpd_field_kit_v0.1-dev10/xtpd-field-kit-0.1-dev10.tar.gz" -C "$W/x"
XK=$W/x/xtpd-0.1-dev3
REXX_PATH="$XK/pkg/oorexx_xtp_v0.1-dev38/rexx:$REXX_PATH" LD_LIBRARY_PATH="$XK/native:$LD_LIBRARY_PATH" rexx tests/unit_places.rex "$W/p" || bad=1      # dev5
timeout -s KILL 400 bash tests/xtp_nodes.sh "$W/x/xtpd-0.1-dev3" udp || bad=1
echo "== the kit (dev2)"
X=$(command -v rexx); mkdir "$W/k"
if sh kit/make_kit.sh "$P" "$W/k1.tar.gz" >/dev/null && sh kit/make_kit.sh "$P" "$W/k2.tar.gz" >/dev/null && cmp "$W/k1.tar.gz" "$W/k2.tar.gz"; then echo "PASS made twice, the same bytes"; else echo "FAIL the kit is not made the same twice"; bad=1; fi
tar -xzf "$W/k1.tar.gz" -C "$W/k"; K=$W/k/umi-starter-0.1-dev7
(cd "$K" && sha256sum -c --quiet MANIFEST.sha256) && echo "PASS its manifest" || { echo "FAIL its manifest"; bad=1; }
env -i PATH="$(dirname "$X"):/usr/bin:/bin" LD_LIBRARY_PATH="$OLDL" REXX_PATH="$OLDP" UMI_ACCEL=tcg TMPDIR="$W" timeout -s KILL 300 "$K/bin/umi-starter" check "$W/check" > "$W/log" 2>&1 < /dev/null; cat "$W/log"
grep -q "^UMI-CHECK PASS$" "$W/log" || { echo "FAIL the check of the unpacked kit"; bad=1; }
[ $bad = 0 ] && echo "PASS rexxos_umi_starter v0.1-dev7"; exit $bad

#!/usr/bin/env bash
# Boot one MU and MIS MIs on THIS machine from this bundle: the grid kit, the bundled ooRexx, BusyBox, the NewShell
# kit and the RexxOS kernel in tests/qualify/kernel (Linux 6.12.111, built 7 Dec 2026 by kernel/build-kernel.sh from the
# signature-checked kernel.org source; rexxos-kernel.sha256 is its receipt).  For a test machine such as Tom's PC:
# it installs nothing, starts no unit, touches no firewall; everything lives in one scratch folder and one network
# namespace, both removed at the end (KEEP=1 keeps the folder).  Needs root, g++, make, QEMU.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 13 Dec 2026.
#   sudo MIS=3 bash tests/qualify/boot_grid.sh
set -uo pipefail
B=$(cd "$(dirname "$0")/../.." && pwd); Q="$B/tests/qualify"
[[ $(id -u) == 0 ]] || { echo "run as root: sudo MIS=${MIS:-3} bash $0"; exit 77; }
for t in g++ make cpio gcc; do command -v $t >/dev/null || { echo "MISSING_TOOL $t"; exit 66; }; done
(cd "$Q/kernel" && sha256sum -c --quiet rexxos-kernel.sha256) || { echo "FAIL the kernel does not match its receipt"; exit 67; }
(cd "$B/grid" && sha256sum -c --quiet rexxos-machine-install-candidate3-g5.tar.gz.sha256) || { echo "FAIL the grid kit does not match its hash"; exit 67; }
S=$(mktemp -d /var/tmp/g7boot.XXXXXX); [[ -z ${KEEP:-} ]] && trap 'rm -rf "$S"' EXIT
echo "scratch $S"
tar -xzf "$B/grid/rexxos-machine-install-candidate3-g5.tar.gz" -C "$S"
KIT="$S/ed209_rexxos_machine_install_candidate3_g5/grid"
echo "building native XTP (a few minutes)"
OOREXX_INCLUDE="$B/runtime/oorexx/include" bash "$KIT/installer/rebuild_native_xtp.sh" "$KIT" > "$S/xtp-build.log" 2>&1 || { echo "FAIL native XTP build"; tail -20 "$S/xtp-build.log"; exit 1; }
export LD_LIBRARY_PATH="$B/runtime/oorexx/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
KIT="$KIT" REXX_BIN="$B/runtime/oorexx/bin/rexx" BUSYBOX="$B/grid/busybox-static-1.36.1-6ubuntu3.1" GRID_KERNEL="$Q/kernel/rexxos-bzImage" \
  G54_HOME="$B" MIS="${MIS:-3}" WAIT="${WAIT:-600}" EVIDENCE="${EVIDENCE:-$S/evidence}" bash "$Q/it_boot_grid.sh"

#!/usr/bin/env bash
# Boot one MU and MIS MIs on THIS machine from this bundle: the grid kit, the bundled ooRexx, BusyBox and NewShell
# kit, and a RexxOS kernel this machine builds itself, as the deployer does on a node:
#   Linux ${GRID_KERNEL_VERSION:-6.12.111} from kernel.org, its detached signature checked against the pinned signer
#   by the kit's installer/fetch_verified_kernel_source.sh, built by the kit's kernel/build-kernel.sh with fixed
#   build stamps (KBUILD_BUILD_TIMESTAMP/USER/HOST), so two builders with the same compiler get the same bzImage.
# The build is kept in /var/tmp/rexxos-kernel-<version> with rexxos-kernel.provenance (source archive hash, signer,
# config hash, bzImage hash, compiler, builder) and reused while its hashes still match.  GRID_KERNEL=<bzImage>
# boots a kernel you give instead; the run then says its provenance is the caller's.
# dev32 (13 Dec 2026): dev31 bundled a kernel said to be 6.12.111 from kernel.org; it was Ubuntu's 6.8.12 built in
# Claude's workspace with no signature checked (Claude's error, corrected in REQ-00011473).  No kernel is bundled now.
# Installs nothing, starts no unit, touches no firewall; scratch and namespace removed at the end (KEEP=1 keeps).
# Needs root, g++, make, cpio, QEMU; and for the kernel: curl, xz, gpg, flex, bison, bc, libelf and OpenSSL headers.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 13 Dec 2026.
#   sudo MIS=3 bash tests/qualify/boot_grid.sh
set -uo pipefail
B=$(cd "$(dirname "$0")/../.." && pwd); Q="$B/tests/qualify"
[[ $(id -u) == 0 ]] || { echo "run as root: sudo MIS=${MIS:-3} bash $0"; exit 77; }
for t in g++ make cpio gcc; do command -v $t >/dev/null || { echo "MISSING_TOOL $t"; exit 66; }; done
(cd "$B/grid" && sha256sum -c --quiet rexxos-machine-install-candidate3-g5.tar.gz.sha256) || { echo "FAIL the grid kit does not match its hash"; exit 67; }
S=$(mktemp -d /var/tmp/g7boot.XXXXXX); [[ -z ${KEEP:-} ]] && trap 'rm -rf "$S"' EXIT
echo "scratch $S"
tar -xzf "$B/grid/rexxos-machine-install-candidate3-g5.tar.gz" -C "$S"
KIT="$S/ed209_rexxos_machine_install_candidate3_g5/grid"
# --- the kernel ---
if [[ -n ${GRID_KERNEL:-} ]]; then
  KERNEL="$GRID_KERNEL"
  echo "KERNEL given by the caller: $KERNEL sha256 $(sha256sum "$KERNEL" | cut -c1-16); provenance: the caller's, not checked here"
else
  KV="${GRID_KERNEL_VERSION:-6.12.111}"; KD="/var/tmp/rexxos-kernel-$KV"; KO="$KD/out"
  if [[ -f $KO/rexxos-bzImage && -f $KO/rexxos-kernel.provenance ]] && (cd "$KO" && sha256sum -c --quiet rexxos-kernel.sha256); then
    echo "KERNEL reused from $KO (built here before; provenance below)"
  else
    for t in curl xz gpg flex bison bc; do command -v $t >/dev/null || { echo "MISSING_TOOL $t (needed to build the kernel)"; exit 66; }; done
    rm -rf "$KD"; mkdir -p "$KD"
    echo "KERNEL fetching Linux $KV from kernel.org and checking its signature (kit installer/fetch_verified_kernel_source.sh)"
    bash "$KIT/installer/fetch_verified_kernel_source.sh" "$KV" "$KD" --apply || { echo "FAIL the kernel source could not be fetched and verified"; exit 1; }
    echo "KERNEL building (kit kernel/build-kernel.sh, $(nproc) jobs; several minutes)"
    # fixed stamps: the build date is the source release's, the user and host are named, not this machine's
    export KBUILD_BUILD_TIMESTAMP="$(date -u -d @"$(stat -c %Y "$KD/linux-$KV/Makefile")" '+%Y-%m-%d %H:%M:%S UTC')"
    export KBUILD_BUILD_USER=rexxos KBUILD_BUILD_HOST=rexxos-build KBUILD_BUILD_VERSION=1
    bash "$KIT/kernel/build-kernel.sh" "$KD/linux-$KV" "$KO" > "$KD/build.log" 2>&1 || { echo "FAIL the kernel build"; tail -30 "$KD/build.log"; exit 1; }
    { cat "$KD/linux-$KV/.rexxos-kernel-provenance.txt"
      echo "config_sha256=$(sha256sum "$KO/rexxos-kernel.config" | cut -d' ' -f1)"
      echo "bzimage_sha256=$(sha256sum "$KO/rexxos-bzImage" | cut -d' ' -f1)"
      echo "kbuild_timestamp=$KBUILD_BUILD_TIMESTAMP"; echo "kbuild_user=$KBUILD_BUILD_USER"; echo "kbuild_host=$KBUILD_BUILD_HOST"
      echo "compiler=$(gcc --version | head -1)"; echo "binutils=$(ld --version | head -1)"
      echo "builder=$(uname -n) $(uname -m) $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "built_by=tests/qualify/boot_grid.sh rexxos_node_deploy dev32"
    } > "$KO/rexxos-kernel.provenance"
  fi
  KERNEL="$KO/rexxos-bzImage"
  echo "KERNEL PROVENANCE"; sed 's/^/  /' "$KO/rexxos-kernel.provenance"
fi
echo "KERNEL VERSION $(strings "$KERNEL" | grep -m1 -E '^[0-9]+\.[0-9]+\.[0-9]+ \(')"
echo "building native XTP (a few minutes)"
OOREXX_INCLUDE="$B/runtime/oorexx/include" bash "$KIT/installer/rebuild_native_xtp.sh" "$KIT" > "$S/xtp-build.log" 2>&1 || { echo "FAIL native XTP build"; tail -20 "$S/xtp-build.log"; exit 1; }
export LD_LIBRARY_PATH="$B/runtime/oorexx/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
KIT="$KIT" REXX_BIN="$B/runtime/oorexx/bin/rexx" BUSYBOX="$B/grid/busybox-static-1.36.1-6ubuntu3.1" GRID_KERNEL="$KERNEL" \
  G54_HOME="$B" MIS="${MIS:-3}" WAIT="${WAIT:-600}" EVIDENCE="${EVIDENCE:-$S/evidence}" bash "$Q/it_boot_grid.sh"

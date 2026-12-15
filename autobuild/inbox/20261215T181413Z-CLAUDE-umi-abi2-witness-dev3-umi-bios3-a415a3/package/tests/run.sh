#!/bin/sh
# run.sh -- build the ABI 2 witness and run it in QEMU (TCG), twice:
#   1. -kernel through SeaBIOS (dev1);
#   2. dev2: Muse's µMI BIOS (bios/, built here, pinned SHA-256) from a preloaded guest RAM template, no SeaBIOS,
#      no -kernel, no option ROMs.
# Without QEMU or a compiler: SKIP (environmental).
set -u
cd "$(dirname "$0")/.."
command -v qemu-system-x86_64 >/dev/null 2>&1 || { echo "SKIP no qemu-system-x86_64 on this host (environmental)"; exit 0; }
command -v g++ >/dev/null 2>&1 || { echo "SKIP no g++ on this host (environmental)"; exit 0; }
sh tests/build_abi2.sh || exit 1
W=$(mktemp -d "${TMPDIR:-/tmp}/umi-abi2.XXXXXX"); trap 'rm -rf "$W"' EXIT
echo "== 1. the witness through SeaBIOS and -kernel (dev1)"
timeout 150 "${REXX_BIN:-rexx}" tests/qualify_abi2.rex "$W/kernel" || exit 1
echo "== 2. the witness through Muse's µMI BIOS from a preloaded template (dev2)"
mkdir -p "$W/bios-build"; cp bios/umi-bios.S bios/umi-bios.ld bios/build-umi-bios.sh "$W/bios-build/"
(cd "$W/bios-build" && sh build-umi-bios.sh >/dev/null) || { echo "FAIL the µMI BIOS did not build"; exit 1; }
B=$(sha256sum "$W/bios-build/umi-bios.bin" | cut -c1-64)
[ "$B" = "724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260" ] || { echo "FAIL the µMI BIOS built here is $B, not Muse's BIOS 3 724353a4..."; exit 1; }
echo "µMI BIOS rebuilt here, SHA-256 matches Muse's: $B"
sh tests/build_preload.sh || exit 1
P0=$(sha256sum build/preload.bin | cut -c1-64)
UMI_BOOT=bios UMI_BIOS="$W/bios-build/umi-bios.bin" UMI_PRELOAD="$PWD/build/preload.bin" timeout 150 "${REXX_BIN:-rexx}" tests/qualify_abi2.rex "$W/bios" || exit 1
P1=$(sha256sum build/preload.bin | cut -c1-64)
[ "$P0" = "$P1" ] && echo "PASS the preloaded template is unchanged after the run (share=off: the guest's writes stayed private)" || { echo "FAIL the template changed"; exit 1; }
echo "PASS umi_abi2_witness v0.1-dev3"

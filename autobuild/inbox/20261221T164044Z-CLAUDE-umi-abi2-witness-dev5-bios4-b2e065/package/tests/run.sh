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
# dev4: Muse's ROM as delivered is the one used, pinned by SHA-256.  The rebuild from source is a check reported, not
# a gate: dev2 failed at Autobuild because that host's assembler and linker gave a different ROM (b9eefd8d...).
ROM="$PWD/bios/umi-bios.bin"
B=$(sha256sum "$ROM" | cut -c1-64)
# dev5: BIOS 4 (BIOS 3 plus the local APIC set up to pass 8259 interrupts in through LINT0), adopted by Tom Dyer
# on 19 Dec 2026, pinned at the ROM built from this source with GNU as/ld 2.42 (the grid chat's and Muse's builds agree).
[ "$B" = "a3cf30dbb74363ba7562145db1dbfd838bc38998ba9194796760b1a1e53bb4a2" ] || { echo "FAIL bios/umi-bios.bin is $B, not BIOS 4 a3cf30db..."; exit 1; }
echo "µMI BIOS 4: $B"
mkdir -p "$W/bios-build"; cp bios/umi-bios.S bios/umi-bios.ld bios/build-umi-bios.sh "$W/bios-build/"
if (cd "$W/bios-build" && sh build-umi-bios.sh >/dev/null 2>&1); then
  R=$(sha256sum "$W/bios-build/umi-bios.bin" | cut -c1-64)
  [ "$R" = "$B" ] && echo "NOTE the ROM rebuilt from source here is identical" || echo "NOTE the ROM rebuilt from source here differs ($R): this host's assembler/linker; the delivered ROM is used"
else
  echo "NOTE the ROM could not be rebuilt here (no 32-bit assembler/linker); the delivered ROM is used"
fi
sh tests/build_preload.sh || exit 1
P0=$(sha256sum build/preload.bin | cut -c1-64)
UMI_BOOT=bios UMI_BIOS="$ROM" UMI_PRELOAD="$PWD/build/preload.bin" timeout 150 "${REXX_BIN:-rexx}" tests/qualify_abi2.rex "$W/bios" || exit 1
P1=$(sha256sum build/preload.bin | cut -c1-64)
[ "$P0" = "$P1" ] && echo "PASS the preloaded template is unchanged after the run (share=off: the guest's writes stayed private)" || { echo "FAIL the template changed"; exit 1; }
echo "PASS umi_abi2_witness v0.1-dev5"

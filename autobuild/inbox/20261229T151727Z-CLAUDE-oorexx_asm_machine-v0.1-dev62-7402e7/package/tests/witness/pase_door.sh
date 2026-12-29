#!/bin/sh
# pase_door.sh [pase_door | pase_args] - builds tests/witness/pase_door.c, or the program named, for Power (64-bit, big-endian, ELF V2) and prints its bytes as hexadecimal,
# as they stand at the end of tests/test_door.rex and tests/test_process.rex.  Needs clang with a PowerPC target and ld.lld.
# Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
set -e
cd "$(dirname "$0")"
W=$(mktemp -d)
echo 'SECTIONS{ .text 0x10000000 : { *(.text.entry) *(.text*) *(.rodata*) *(.data*) *(.toc*) *(.got*) *(.bss*) } /DISCARD/ : {*(.comment .note* .eh_frame* .PPC.EMB*)} }' > "$W/p.ld"
for S in ${1:-pase_door}; do
  clang --target=powerpc64-unknown-linux-gnu -mabi=elfv2 -mcpu=pwr9 -mno-altivec -mno-vsx -msoft-float -O1 -ffreestanding -fno-pic -c -o "$W/c.o" $S.c
  ld.lld -T "$W/p.ld" -e entry --build-id=none -z max-page-size=256 -s -o "$W/e" "$W/c.o"
  od -An -v -tx1 "$W/e" | tr -d ' \n' | tr a-f A-F | fold -w 120
  echo
done
rm -rf "$W"

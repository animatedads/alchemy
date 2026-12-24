#!/bin/sh
# compiled.sh - compiled.c at five optimisation levels: the processor against the emulator, same bytes.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  Needs gcc, ld, objcopy on x86-64 Linux.
cd "$(dirname "$0")" || exit 2
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; bad=0
export REXX_PATH="$PWD/../../src:$REXX_PATH"
echo 'SECTIONS{ .text 0x401000 : { *(.text.entry) *(.text*) *(.rodata*) } /DISCARD/ : {*(.comment .note*)} }' > "$W/l.ld"
for o in -O0 -O1 -O2 -O3 -Os; do
  gcc $o -DNATIVE -o "$W/native" compiled.c || exit 2
  gcc $o -mno-sse -mno-mmx -mno-80387 -fno-stack-protector -fcf-protection=none -fno-asynchronous-unwind-tables -fno-tree-vectorize \
      -ffunction-sections -fno-pic -ffreestanding -c -o "$W/c.o" compiled.c || exit 2
  ld -T "$W/l.ld" -e entry -o "$W/c.elf" "$W/c.o" && objcopy -O binary -j .text "$W/c.elf" "$W/c.bin" || exit 2
  a=$("$W/native"); b=$(rexx run_bytes.rex "$W/c.bin" 2>"$W/how")
  echo "$o: processor $a, emulator $b, $(cat "$W/how")"
  [ "$a" = "$b" ] || bad=1
done
exit $bad

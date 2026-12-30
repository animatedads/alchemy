#!/bin/sh
# stm32.sh FOLDER - random interrupts, priorities, groups and masks on QEMU's Cortex-M3 (board stm32vldiscovery) and here: the hashes of what
# every handler saw.  With ST and CMSIS set (see tests/soc/stm32/build.sh) more programs are built.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
cd "$(dirname "$0")/../.." || exit 2
W=${1:-/tmp}; bad=0; export REXX_PATH="$PWD/src:$REXX_PATH"
command -v qemu-system-arm >/dev/null || { echo "skipped: no qemu-system-arm here"; exit 0; }
cp tests/soc/bin/nvic.stm32.elf "$W/nvic1.elf"; seeds=1
[ -n "$ST" ] && { seeds="1 2 3 4 5 6"; sed 's/LENGTH = 20K/LENGTH = 8K/' examples/stm32f103.ld > "$W/small.ld"
  for s in 2 3 4 5 6; do arm-none-eabi-gcc -mcpu=cortex-m3 -mthumb -Os -ffreestanding -nostartfiles -DSTM32F103xB -DSEED=$s -DROUNDS=400 -I"$ST" -I"$CMSIS" -T "$W/small.ld" \
    tests/soc/stm32/start.c tests/soc/stm32/nvic.c -lgcc -Wl,--no-warn-rwx-segments -o "$W/nvic$s.elf" || exit 2; done; }
for s in $seeds; do
  timeout 5 qemu-system-arm -M stm32vldiscovery -kernel "$W/nvic$s.elf" -display none -serial stdio -monitor none > "$W/a" 2>/dev/null
  rexx asm.rex run "$W/nvic$s.elf" --steps 2000000 | grep -E '^[0-9A-F]{8} ' > "$W/b"
  if [ -s "$W/a" ] && cmp -s "$W/a" "$W/b"; then echo "seed $s: 400 rounds, $(tail -1 "$W/b" | cut -d' ' -f2) interrupts (hexadecimal), the same as QEMU"; else echo "seed $s: DIFFERENT"; diff "$W/a" "$W/b"; bad=1; fi
done
exit $bad

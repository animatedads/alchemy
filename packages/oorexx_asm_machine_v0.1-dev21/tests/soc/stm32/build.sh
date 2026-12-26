#!/bin/sh
# build.sh ST CMSIS - the programs in tests/soc/bin/*.stm32.elf again.  ST: the folder Include of github.com/STMicroelectronics/cmsis-device-f1;
# CMSIS: CMSIS/Core/Include of github.com/ARM-software/CMSIS_5.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
cd "$(dirname "$0")" || exit 2
sed 's/LENGTH = 20K/LENGTH = 8K/' ../../../examples/stm32f103.ld > /tmp/small.ld
for n in hello timers parts tasks buses nvic; do
  l=../../../examples/stm32f103.ld; d=; [ $n = nvic ] && { l=/tmp/small.ld; d="-DSEED=${3:-1} -DROUNDS=400"; }      # QEMU's board has 8 KB
  arm-none-eabi-gcc -mcpu=cortex-m3 -mthumb -Os -ffreestanding -nostartfiles -DSTM32F103xB $d -I"$1" -I"$2" -T $l start.c $n.c -lgcc -Wl,--no-warn-rwx-segments -o ../bin/$n.stm32.elf || exit 1
  arm-none-eabi-strip -g ../bin/$n.stm32.elf
done

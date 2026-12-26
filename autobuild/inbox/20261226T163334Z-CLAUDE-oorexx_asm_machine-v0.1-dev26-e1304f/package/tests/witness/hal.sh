#!/bin/sh
# hal.sh FOLDER - ST's own I2C and CAN drivers, unmodified, run against the model.  Needs arm-none-eabi-gcc with newlib and these folders:
#   HAL    github.com/STMicroelectronics/stm32f1xx-hal-driver     ST  cmsis-device-f1/Include     CMSIS  CMSIS_5/CMSIS/Core/Include
# Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
cd "$(dirname "$0")/../.." || exit 2
W=${1:-/tmp}; bad=0; export REXX_PATH="$PWD/src:$REXX_PATH"; S=tests/soc/stm32
rexx tests/witness/can_length.rex "$W/lengths" && python3 tests/witness/can_length.py "$W/lengths" || bad=1
[ -n "$HAL" ] && [ -n "$ST" ] || { echo "skipped: set HAL, ST and CMSIS for ST's drivers"; exit $bad; }
cp "$HAL/Inc/stm32f1xx_hal_conf_template.h" "$W/stm32f1xx_hal_conf.h"
printf '#include <stdint.h>\nuint32_t SystemCoreClock=8000000; const uint8_t AHBPrescTable[16]={0,0,0,0,0,0,0,0,1,2,3,4,6,7,8,9},APBPrescTable[8]={0,0,0,0,1,2,3,4};\n' > "$W/sys.c"
build(){ F="$HAL/Src/stm32f1xx_hal"; arm-none-eabi-gcc -mcpu=cortex-m3 -mthumb -Os -ffunction-sections -fdata-sections -ffreestanding -nostartfiles -w -DSTM32F103xB -DUSE_HAL_DRIVER $2 -I"$W" -I"$ST" -I"$HAL/Inc" -I"$CMSIS" \
  -T examples/stm32f103.ld $S/start.c $S/$1.c "$W/sys.c" "$F.c" "${F}_cortex.c" "${F}_rcc.c" "${F}_gpio.c" "${F}_gpio_ex.c" "${F}_dma.c" "${F}_i2c.c" "${F}_can.c" --specs=nosys.specs -Wl,--no-warn-rwx-segments,--gc-sections -o "$W/$1.elf"; }
check(){ if cmp -s "$W/got" "$S/$1.expected"; then echo "$1: $(wc -l < "$W/got") lines, as they should be"; else echo "$1: DIFFERENT"; diff "$W/got" "$S/$1.expected"; bad=1; fi; }
build hal_i2c -DSPEED=100000 || exit 2
rexx asm.rex run "$W/hal_i2c.elf" --pin I2C1:48=000102030405060708090A0B --pin "I2C1:50=2:$(printf 'FF%.0s' $(seq 1024))" --steps 700000 | sed '1d;/^Note/,$d;/^Exit/,$d' > "$W/got"; check hal_i2c
build hal_can || exit 2
rexx asm.rex run "$W/hal_can.elf" --stimuli $S/hal_can.stimuli --steps 700000 | sed '1d;/^Note/,$d;/^Exit/,$d' > "$W/got"; check hal_can
exit $bad

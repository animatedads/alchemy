#!/bin/sh
# uMI BIOS build. Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).
set -eu
gcc -m32 -c umi-bios.S -o umi-bios.o
ld -m elf_i386 -T umi-bios.ld -o umi-bios.elf umi-bios.o
objcopy -O binary --gap-fill=0xff umi-bios.elf umi-bios-64k.bin
python3 -c "
data=open('umi-bios-64k.bin','rb').read().ljust(65536,b'\xff')
open('umi-bios.bin','wb').write(b'\xff'*65536+data)"
ls -la umi-bios.bin

#!/bin/sh
# dev2: the witness relinked at 4 MiB (entry 0x400010, where Muse's µMI BIOS jumps) and laid into a 32 MiB guest RAM
# template at its physical address.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 15 Dec 2026.
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
sed 's/^ \. = 1M;/ . = 0x400000;/' src/link.ld > build/link4m.ld
grep -q '0x400000' build/link4m.ld
${CXX:-g++} -m64 -c src/boot.S -o build/boot.o
${CXX:-g++} -m64 -O2 -ffreestanding -fno-builtin -fno-exceptions -fno-rtti -fno-stack-protector -fno-pic -fno-pie -mno-red-zone -mgeneral-regs-only -Wall -Wextra -Werror -c src/abi2_witness.cpp -o build/abi2.o
ld -m elf_x86_64 -T build/link4m.ld -o build/abi2-4m.elf64 build/boot.o build/abi2.o
test -z "$(nm -u build/abi2-4m.elf64)"
e=$(nm build/abi2-4m.elf64 | awk '$3=="_start"{print $1}')
[ "$e" = "0000000000400010" ] || { echo "FAIL entry _start is $e, not 0x400010"; exit 1; }
objcopy -O binary build/abi2-4m.elf64 build/abi2-4m.bin
rm -f build/preload.bin; truncate -s 32M build/preload.bin
dd if=build/abi2-4m.bin of=build/preload.bin bs=1M seek=4 conv=notrunc status=none
echo "built build/preload.bin: witness at 0x400000 ($(stat -c %s build/abi2-4m.bin) bytes), entry 0x$e"

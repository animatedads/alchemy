#!/bin/sh
# build.sh -- rexxos_umi_ga dev1: the GA µMI guest and the hosted qualification tools.
# Architecture: Tom Dyer.  Build: Claude (Opus 5.5), 15 Dec 2026.  Needs nasm, g++/gcc, ld, objcopy.
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
CXXF="-m64 -O2 -ffreestanding -fno-builtin -fno-exceptions -fno-rtti -fno-stack-protector -fno-pic -fno-pie -mno-red-zone -mgeneral-regs-only -Wall -Wextra -Werror"
nasm -f elf64 -Wall -o build/ga_core.o src/ga_core.asm
nasm -f elf64 -Wall -o build/ga_guest.o src/ga_guest.asm
${CXX:-g++} -m64 -c src/boot.S -o build/boot.o
${CXX:-g++} $CXXF -c vendor/umi_mail/envelope.cpp -o build/envelope.o
${CXX:-g++} $CXXF -c src/ga_envelope.cpp -o build/ga_envelope.o
ld -m elf_x86_64 -T src/link.ld -o build/ga_umi.elf64 build/boot.o build/ga_guest.o build/ga_core.o build/ga_envelope.o build/envelope.o
u=$(nm -u build/ga_umi.elf64); [ -z "$u" ] || { echo "FAIL undefined symbols in the guest: $u"; exit 1; }
e=$(nm build/ga_umi.elf64 | awk '$3=="_start"{print $1}')
[ "$e" = "0000000000400010" ] || { echo "FAIL entry _start is $e, not 0x400010"; exit 1; }
end=$(nm build/ga_umi.elf64 | awk '$3=="_end"{print $1}')
[ $((0x$end)) -le $((0x800000)) ] || { echo "FAIL image ends at 0x$end, inside the arena"; exit 1; }
objcopy -O binary build/ga_umi.elf64 build/ga_umi.bin
rm -f build/preload.bin; truncate -s 32M build/preload.bin
dd if=build/ga_umi.bin of=build/preload.bin bs=1M seek=4 conv=notrunc status=none
echo "guest: build/ga_umi.bin $(stat -c %s build/ga_umi.bin) bytes, entry 0x$e, image end 0x$end, arena 0x800000-0x2000000"
echo "engine: ga_core.o text $(size -A build/ga_core.o | awk '$1==".text"{print $2}') bytes"
${CC:-gcc} -O2 -Wall -Wextra -Werror -no-pie -o build/ga_test tests/host/ga_test.c tests/host/ga_ref.c build/ga_core.o
${CC:-gcc} -O2 -Wall -Wextra -Werror -no-pie -o build/ga_host tests/host/ga_host.c tests/host/ga_ref.c build/ga_core.o
echo "hosted: build/ga_test build/ga_host"

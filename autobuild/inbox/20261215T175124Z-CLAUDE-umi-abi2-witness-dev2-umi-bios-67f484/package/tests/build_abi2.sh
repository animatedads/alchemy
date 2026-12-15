#!/bin/sh
# Builds the ABI 2 witness ELF (multiboot, 32-bit ELF wrapper of a 64-bit kernel), as ChatGPT's build_template.sh does.
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
${CXX:-g++} -m64 -c src/boot.S -o build/boot.o
${CXX:-g++} -m64 -O2 -ffreestanding -fno-builtin -fno-exceptions -fno-rtti -fno-stack-protector -fno-pic -fno-pie -mno-red-zone -mgeneral-regs-only -Wall -Wextra -Werror -c src/abi2_witness.cpp -o build/abi2.o
ld -m elf_x86_64 -T src/link.ld -o build/abi2.elf64 build/boot.o build/abi2.o
test -z "$(nm -u build/abi2.elf64)"
objcopy -O elf32-i386 build/abi2.elf64 build/abi2.elf
echo "built build/abi2.elf ($(stat -c %s build/abi2.elf) bytes)"

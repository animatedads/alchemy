#!/bin/sh
# build.sh -- rexxos_umi_ga dev1: the GA µMI guest and the hosted qualification tools.
# Architecture: Tom Dyer.  Build: Claude (Opus 5.5), 15 Dec 2026.  Needs nasm, g++/gcc, ld, objcopy.
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
CXXF="-m64 -O2 -ffreestanding -fno-builtin -fno-exceptions -fno-rtti -fno-stack-protector -fno-pic -fno-pie -mno-red-zone -mgeneral-regs-only -Wall -Wextra -Werror"
# NASM policy (dev1.1).  Every assembler warning is an error, with one family handled separately: NASM >= 2.16.02
# can announce each relocation it leaves to the linker ("section-crossing relocation"; off by default, documented as
# "usually normal, but may not be handled by all possible target environments").  Those announcements are not
# discarded: they are written to build/nasm-relocations.log, and tests/qualify_link.rex verifies every one of them in
# the linked image and requires the counts to reconcile.  Older NASM does not announce; every relocation is still
# verified.
nv=$(nasm -v | awk '{print $3}')                     # e.g. 2.16.01, 3.02
announces=$(echo "$nv" | awk -F. '{ if ($1+0 > 2 || ($1+0 == 2 && ($2+0 > 16 || ($2+0 == 16 && $3+0 >= 2)))) print 1; else print 0 }')
if [ "$announces" = "0" ]; then
  NASMF="-f elf64 -Wall -Werror"
  rm -f build/nasm-relocations.log
  echo "nasm: $(nasm -v) does not announce relocations; all are verified at link"
else
  NASMF="-f elf64 -Wall -w-reloc-abs-qword -w-reloc-rel-dword -w-reloc-abs-dword -w-reloc-rel-word -w-reloc-abs-word -w-reloc-abs-byte -w-reloc-rel-byte -w-reloc-rel-qword -Werror"
  for f in ga_guest ga_core; do
    nasm -f elf64 -w+reloc-abs-qword -w+reloc-rel-dword -w+reloc-abs-dword -w+reloc-rel-word -w+reloc-abs-word -w+reloc-abs-byte -w+reloc-rel-byte -w+reloc-rel-qword -o /dev/null src/$f.asm
  done > build/nasm-relocations.log 2>&1
  echo "nasm: $(grep -c 'section-crossing relocation' build/nasm-relocations.log) relocations announced (build/nasm-relocations.log), each to be verified at link"
fi
nasm $NASMF -o build/ga_core.o src/ga_core.asm
nasm $NASMF -o build/ga_guest.o src/ga_guest.asm
${CXX:-g++} -m64 -c src/boot.S -o build/boot.o
${CXX:-g++} $CXXF -c vendor/umi_mail/envelope.cpp -o build/envelope.o
${CXX:-g++} $CXXF -c src/ga_envelope.cpp -o build/ga_envelope.o
ld -m elf_x86_64 -T src/link.ld -Map=build/ga_umi.map -o build/ga_umi.elf64 build/boot.o build/ga_guest.o build/ga_core.o build/ga_envelope.o build/envelope.o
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
# build report: tools and per-object section sizes, so image-size differences between hosts are attributable
{
  echo "rexxos_umi_ga build report $(date -u +%Y%m%dT%H%M%SZ)"
  echo "nasm:    $(nasm -v)"
  echo "c++:     $(${CXX:-g++} --version | head -1)"
  echo "as:      $(as --version | head -1)"
  echo "ld:      $(ld --version | head -1)"
  echo "objcopy: $(objcopy --version | head -1)"
  echo "object          .text  .rodata*  .data   .bss"
  for o in boot ga_guest ga_core ga_envelope envelope; do
    size -A build/$o.o | awk -v o=$o '$1==".text"||$1==".text.boot"{t+=$2} $1~/^\.rodata/{r+=$2} $1==".data"{d+=$2} $1==".bss"{b+=$2} END{printf "%-14s %6d %8d %6d %7d\n", o, t, r, d, b}'
  done
  echo "image   build/ga_umi.bin $(stat -c %s build/ga_umi.bin) bytes"
} > build/build-report.txt
cat build/build-report.txt
${CC:-gcc} -O2 -Wall -Wextra -Werror -ffp-contract=off -no-pie -o build/ga_test tests/host/ga_test.c tests/host/ga_ref.c build/ga_core.o -lm
${CC:-gcc} -O2 -Wall -Wextra -Werror -ffp-contract=off -no-pie -o build/ga_test2 tests/host/ga_test2.c tests/host/ga_ref.c build/ga_core.o -lm
${CC:-gcc} -O2 -Wall -Wextra -Werror -ffp-contract=off -no-pie -o build/ga_host tests/host/ga_host.c tests/host/ga_ref.c build/ga_core.o -lm
echo "hosted: build/ga_test build/ga_host"
# the native µMI process (the timing table's native column): the same engine and envelope objects, hosted
${CXX:-g++} -O2 -Wall -Wextra -Werror -c vendor/umi_mail/envelope.cpp -o build/envelope_host.o
${CXX:-g++} -O2 -Wall -Wextra -Werror -c src/ga_envelope.cpp -o build/ga_envelope_host.o
${CC:-gcc} -O2 -Wall -Wextra -Werror -no-pie -o build/ga_native_umi tests/host/ga_native_umi.c build/ga_core.o build/ga_envelope_host.o build/envelope_host.o -lstdc++
echo "native: build/ga_native_umi"

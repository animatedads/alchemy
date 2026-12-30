#!/bin/sh
# pase_libc.sh [pase_libc | pase_float | pase_dir | pase_life | pase_jump] - builds tests/witness/pase_libc.c, or the program named, for Power (64-bit, big-endian, ELF V2) with the C library musl, statically
# linked, and prints its bytes as hexadecimal, as they stand at the end of tests/test_libc.rex and tests/test_libc_float.rex.
# The text to compare with: gcc -O1 -ffp-contract=off -o f pase_float.c -lm && ./f 12.5 1e10
# Needs zig, which carries clang and the source of musl: pip install ziglang (0.17.1 was used).
# The processor is ppc64 without AltiVec: of the vector instructions the chip has only LVX and STVX, which the assembly of setjmp and longjmp uses.
# Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
set -e
cd "$(dirname "$0")"
W=$(mktemp -d)
S=${1:-pase_libc}; O=-Os; [ "$S" = pase_float ] && O="-O1 -ffp-contract=off"      # no fused multiply-add where the source has none: x86-64 has none either
python3 -m ziglang cc -target powerpc64-linux-musl -mcpu=ppc64-altivec $O -s -static -Wl,--gc-sections -ffunction-sections -fdata-sections -o "$W/e" $S.c
od -An -v -tx1 "$W/e" | tr -d ' \n' | tr a-f A-F | fold -w 160
echo
rm -rf "$W"

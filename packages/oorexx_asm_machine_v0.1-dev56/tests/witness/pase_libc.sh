#!/bin/sh
# pase_libc.sh - builds tests/witness/pase_libc.c for Power (64-bit, big-endian, ELF V2) with the C library musl, statically
# linked, and prints its bytes as hexadecimal, as they stand at the end of tests/test_libc.rex.
# Needs zig, which carries clang and the source of musl: pip install ziglang (0.17.1 was used).
# The processor is ppc64 without AltiVec: the chip has no vector instructions.
# Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
set -e
cd "$(dirname "$0")"
W=$(mktemp -d)
python3 -m ziglang cc -target powerpc64-linux-musl -mcpu=ppc64-altivec -Os -s -static -Wl,--gc-sections -ffunction-sections -fdata-sections -o "$W/e" pase_libc.c
od -An -v -tx1 "$W/e" | tr -d ' \n' | tr a-f A-F | fold -w 160
echo
rm -rf "$W"

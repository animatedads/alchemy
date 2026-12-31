#!/bin/sh
# pase_lua.sh LUASRC [OUT] - builds a real program for PASE: Lua 5.4 (MIT licence, Lua.org), from the folder with its lua.c.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
# A program for this PASE is an ELF for Power, 64 bits, big-endian, ABI V2, linked statically with musl: there are no libraries of AIX.
# setjmp and longjmp of musl save the vector registers, which the chip does not have: those lines are left out here.
# Needs zig: pip install ziglang
set -e
SRC=${1:?"the folder with lua.c"}; OUT=${2:-lua.ppc}; W=$(mktemp -d)
LIB=$(python3 -c 'import ziglang, os; print(os.path.dirname(ziglang.__file__))')/lib/libc/musl/src/setjmp/powerpc64
for f in setjmp longjmp; do grep -v 'stvx\|lvx' "$LIB/$f.s" > "$W/$f.S"; done
python3 -m ziglang cc -target powerpc64-linux-musl -mcpu=ppc64-altivec -Oz -s -static -Wl,--gc-sections -ffunction-sections -fdata-sections -o "$OUT" "$W/setjmp.S" "$W/longjmp.S" $(ls "$SRC"/*.c | grep -v 'luac.c\|onelua.c\|ltests.c') -lm
rm "$W/setjmp.S" "$W/longjmp.S"; rmdir "$W"; ls -l "$OUT"

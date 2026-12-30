#!/bin/sh
set -eu
readelf -h build/umi.elf | grep -q 'Class:.*ELF32'
readelf -h build/umi64.elf | grep -q 'Class:.*ELF64'
[ -z "$(nm -u build/umi64.elf)" ]
[ -z "$(readelf -d build/umi64.elf | grep NEEDED || true)" ]
# Multiboot magic+flags+checksum bytes, within the loader's first 8192 bytes.
# Use od rather than a second implementation of the runtime.
magic=$(od -An -v -tx1 -j 4096 -N 12 build/umi.elf | tr -d ' \n')
[ "$magic" = '02b0ad1b03000000fb4f52e4' ]
# Both images must share the same physical entry; entry must lie in the loaded text.
a=$(readelf -h build/umi64.elf | awk '/Entry point address/{print $NF}')
b=$(readelf -h build/umi.elf | awk '/Entry point address/{print $NF}')
[ "$a" = "$b" ]
[ "$a" = '0x100010' ]
echo 'PASS ELF classes, static link, Multiboot checksum and entry'

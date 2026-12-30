#!/bin/sh
# Re-link the optimized dev38 combined object with the native boundary and witness.
# This is a static Linux-loaded execution witness, not a QEMU boot target.
set -eu
cd "$(dirname "$0")/.."
: "${UPSTREAM:?Set UPSTREAM to verified r13938 source directory}"
: "${CXX:=g++}"; : "${LD:=ld}"
sha256sum -c commissioning/dev38-compiler-archives.sha256
mkdir -p build
flags='-m64 -O2 -ffreestanding -fno-builtin -fno-exceptions -fno-rtti -fno-stack-protector -fno-pic -fno-pie -mno-red-zone -Wall -Wextra -Werror'
$CXX $flags -Iport -c port/NativeBoundary.cpp -o build/native-boundary.o
$CXX -c tests/native_full_image.S -o build/native-full-image.o
$CXX -c tests/eh_host.S -o build/eh-host-start.o
for mode in core personality json; do
    opt=''
    case $mode in personality) opt=-DUMI_PERSONALITY_PROBE;; json) opt=-DUMI_JSON_SUITE;; esac
    $CXX $flags $opt -Iport -Isrc -I"$UPSTREAM/api" -I"$UPSTREAM/api/platform/unix" -c tests/native_full_test.cpp -o "build/native-full-$mode.o"
    $LD -m elf_x86_64 --eh-frame-hdr -T tests/eh_host.ld -o "build/native-$mode.elf" build/eh-host-start.o "build/native-full-$mode.o" build/native-full-image.o commissioning/dev38-compiler-archives.o build/native-boundary.o
    test -z "$(nm -u "build/native-$mode.elf")"
    if readelf -lW "build/native-$mode.elf" | grep -q INTERP; then echo 'Unexpected dynamic loader'; exit 1; fi
    timeout 30 "./build/native-$mode.elf" >"build/native-$mode.log" 2>&1
    tail -6 "build/native-$mode.log"
    grep -q 'PASS 1000 entropy boundary suites' "build/native-$mode.log"
    if [ "$mode" = json ]; then grep -q 'Results: 284 / 284 passed, 0 failed' "build/native-$mode.log"; fi
    echo "PASS $mode; no undefined symbols or PT_INTERP"
done

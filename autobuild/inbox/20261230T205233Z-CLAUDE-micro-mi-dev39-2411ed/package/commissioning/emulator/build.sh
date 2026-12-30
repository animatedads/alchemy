#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
: "${UPSTREAM:=$PWD/commissioning/upstream-r13938}"
: "${CXX:=g++}"; : "${LD:=ld}"
sha256sum -c commissioning/dev38-compiler-archives.sha256
mkdir -p build
flags='-U_FORTIFY_SOURCE -m64 -O2 -ffreestanding -fno-builtin -fno-exceptions -fno-rtti -fno-stack-protector -fno-pic -fno-pie -mno-red-zone -Wall -Wextra -Werror'
$CXX $flags -Iport -c port/NativeBoundary.cpp -o build/native-boundary.o
$CXX -c tests/native_full_image.S -o build/native-full-image.o
$CXX -c tests/eh_host.S -o build/eh-host-start.o
$CXX $flags -Iport -Isrc -I"$UPSTREAM/api" -I"$UPSTREAM/api/platform/unix" -c commissioning/emulator/runner.cpp -o build/emulator-runner.o
$LD -m elf_x86_64 --eh-frame-hdr -T tests/eh_host.ld -o build/native-emulator.elf build/eh-host-start.o build/emulator-runner.o build/native-full-image.o commissioning/dev38-compiler-archives.o build/native-boundary.o
test -z "$(nm -u build/native-emulator.elf)"
! readelf -lW build/native-emulator.elf | grep -q INTERP

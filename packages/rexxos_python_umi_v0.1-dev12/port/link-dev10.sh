#!/usr/bin/env bash
# Source-built native CPython. Run after port/build-source.sh.
set -euo pipefail
D=$(cd "$(dirname "$0")/.." && pwd); W=$(realpath "$1")
S="$W/src/Python-3.13.5"; B="$W/build"; O="$W/witness"
cd "$D"; mkdir -p build/dev10
C=(-O2 -ffreestanding -fno-builtin -fno-pie -fno-stack-protector -mno-red-zone -Wall -Wextra -Werror)
for src in arena memory_abi portable_text portable_numeric portable_ctype single_activity pc_services activity_exit native_locale native_resources native_signal native_calendar python_guest; do
 cc "${C[@]}" -c "native/$src.c" -o "build/${src//_/-}.o"
done
make build/native-estate-process.o
g++ "${C[@]}" -fno-exceptions -fno-rtti -c native/native_stdio.cpp -o build/native-stdio.o
port/build-native-libm.sh build/musl
cc "${C[@]}" -DPYUMI_NATIVE_MEMORY_ABI -DPYUMI_NATIVE_PC_SERVICES -I"$B" -I"$S/Include" -I"$O" -Inative -c native/python_startup.c -o build/dev10/startup-target.o
cc "${C[@]}" -I"$B" -I"$S/Include" -Inative -c native/python_bank.c -o build/dev10/bank-reduced.o
cc -c -DPYUMI_NATIVE_TLS -m64 -ffreestanding -fno-pie native/boot.S -o build/boot-tls.o
ld -r -o build/dev10/target-full-closure.o build/dev10/{startup-target,bank-reduced}.o build/{arena,python-guest}.o "$B/libpython3.13.a" "$B/Modules/expat/libexpat.a" build/{portable-text,portable-numeric,portable-ctype,native-estate-process,memory-abi,single-activity,pc-services,activity-exit,native-locale,native-resources,native-stdio,native-signal,native-calendar}.o build/musl/libpyumi-math.a "$(cc -print-libgcc-file-name)"
nm -u build/dev10/target-full-closure.o
ld -T native/python_link.ld -o build/dev10/python-guest.elf build/boot-tls.o build/dev10/target-full-closure.o
test -z "$(nm -u build/dev10/python-guest.elf)"
objcopy -O binary build/dev10/python-guest.elf build/dev10/python-guest.bin
size build/dev10/python-guest.elf

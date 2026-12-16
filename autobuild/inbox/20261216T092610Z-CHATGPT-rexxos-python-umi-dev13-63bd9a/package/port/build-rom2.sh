#!/usr/bin/env bash
# Real CPython extension with separately compiled static dependency.
set -euo pipefail
D=$(cd "$(dirname "$0")/.." && pwd); W=$(realpath "$1"); cd "$D"
O=build/dev13/rom2; X="$O/external"; mkdir -p "$X"
S="$W/src/Python-3.13.5"; B="$W/build"
C=(-O2 -ffreestanding -fno-builtin -fno-pie -fno-stack-protector -fno-asynchronous-unwind-tables -mno-red-zone -mcmodel=large -Wall -Wextra -Werror)
cc "${C[@]}" -c native/rom2/counter_dependency.c -o "$X/counter_dependency.o"
ar rcs "$X/counter_dependency.a" "$X/counter_dependency.o"
cc "${C[@]}" -I"$B" -I"$S/Include" -c native/rom2/counter_module.c -o "$X/counter_module.o"
python3 port/rom2-seal.py bind "$O/python-guest.elf" "$X/counter_module.o" "$X/core-imports.ld"
ld -T native/rom2/extension.ld -T "$X/core-imports.ld" -o "$X/umi_counter.elf" "$X/counter_module.o" "$X/counter_dependency.a"
python3 port/rom2-seal.py verify "$O/python-guest.elf" "$O/python-guest.bin" "$X/umi_counter.elf" "$X"
readelf -lWr "$X/umi_counter.elf"

#!/usr/bin/env bash
# Provider and consumer are independently linked into separate slot triplets.
set -euo pipefail
D=$(cd "$(dirname "$0")/.." && pwd); W=$(realpath "$1"); cd "$D"
O=build/dev14/graph; X="$O/external"; mkdir -p "$X"
S="$W/src/Python-3.13.5"; B="$W/build"
C=(-O2 -ffreestanding -fno-builtin -fno-pie -fno-stack-protector -fno-asynchronous-unwind-tables -mno-red-zone -mcmodel=large -ffunction-sections -Wall -Wextra -Werror)
cc "${C[@]}" -c native/rom2/counter_dependency.c -o "$X/counter_dependency.o"
cc "${C[@]}" -c native/rom2/provider_header.c -o "$X/provider_header.o"
ld -T native/rom2/provider.ld -o "$X/counter-native.elf" "$X/counter_dependency.o" "$X/provider_header.o"
cc "${C[@]}" -DROM2_GRAPH -I"$B" -I"$S/Include" -c native/rom2/counter_module.c -o "$X/counter_module.o"
python3 port/rom2-graph-seal.py bind "$O/python-guest.elf" "$X/counter-native.elf" "$X/counter_module.o" "$X/imports.ld"
ld -T native/rom2/extension.ld -T "$X/imports.ld" -o "$X/umi_counter.elf" "$X/counter_module.o"
python3 port/rom2-graph-seal.py seal "$O/python-guest.elf" "$O/python-guest.bin" "$X/counter-native.elf" "$X/umi_counter.elf" "$X"
readelf -lWr "$X/counter-native.elf"
readelf -lWr "$X/umi_counter.elf"

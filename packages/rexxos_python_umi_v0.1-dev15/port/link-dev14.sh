#!/usr/bin/env bash
# Build timer-enabled native Python personality from the exact source-built core.
set -euo pipefail
D=$(cd "$(dirname "$0")/.." && pwd); W=$(realpath "$1"); PROFILE="${2:-core}"
S="$W/src/Python-3.13.5"; B="$W/build"; O="$W/witness"
cd "$D"; OUT="build/dev14/$PROFILE"; mkdir -p "$OUT"
C=(-O2 -ffreestanding -fno-builtin -fno-pie -fno-stack-protector -mno-red-zone -Wall -Wextra -Werror -DPYUMI_GUEST_TIMER)
R=(); BOOT=()
case "$PROFILE" in
 core) ;;
 graph) R=(-DPYUMI_ROM2 -DPYUMI_ROM2_GRAPH); BOOT=("$OUT/python-rom2.o");;
 rom2) R=(-DPYUMI_ROM2); BOOT=("$OUT/python-rom2.o");;
 rom1) R=(-DPYUMI_ROM1); BOOT=("$OUT/RomLibraries.o" "$OUT/python-rom1.o" "$OUT/python-rom1-module.o");;
 *) echo "unknown profile" >&2; exit 2;;
esac
for src in arena memory_abi portable_text portable_numeric portable_ctype single_activity pc_services activity_exit native_locale native_resources native_signal native_calendar python_guest guest_timer; do
 cc "${C[@]}" -c "native/$src.c" -o "$OUT/${src//_/-}.o"
done
cc -c -m64 -ffreestanding -fno-pie native/guest_timer_irq.S -o "$OUT/guest-timer-irq.o"
make build/native-estate-process.o
g++ "${C[@]}" -fno-exceptions -fno-rtti -c native/native_stdio.cpp -o "$OUT/native-stdio.o"
port/build-native-libm.sh build/musl
if [ "$PROFILE" = rom1 ];then
 port/build-rom1.sh
 g++ "${C[@]}" -fno-exceptions -fno-rtti -c estate/dev37/rom1/RomLibraries.cpp -o "$OUT/RomLibraries.o"
 g++ "${C[@]}" -fno-exceptions -fno-rtti -I"$B" -I"$S/Include" -Ibuild/dev11/rom1 -c native/python_rom1.cpp -o "$OUT/python-rom1.o"
 cc "${C[@]}" -I"$B" -I"$S/Include" -c native/python_rom1_module.c -o "$OUT/python-rom1-module.o"
fi
if [ "$PROFILE" = rom2 ] || [ "$PROFILE" = graph ];then
 cc "${C[@]}" "${R[@]}" -I"$B" -I"$S/Include" -c native/python_rom2.c -o "$OUT/python-rom2.o"
fi
cc "${C[@]}" -DPYUMI_NATIVE_MEMORY_ABI -DPYUMI_NATIVE_PC_SERVICES "${R[@]}" -I"$B" -I"$S/Include" -I"$O" -Inative -c native/python_startup.c -o "$OUT/startup-target.o"
cc "${C[@]}" -I"$B" -I"$S/Include" -Inative -c native/python_bank.c -o "$OUT/bank-reduced.o"
cc -c -DPYUMI_NATIVE_TLS "${R[@]}" -m64 -ffreestanding -fno-pie native/boot.S -o "$OUT/boot-tls.o"
ld -r -o "$OUT/target-full-closure.o" "$OUT"/{startup-target,bank-reduced,arena,python-guest,guest-timer,guest-timer-irq}.o "${BOOT[@]}" "$B/libpython3.13.a" "$B/Modules/expat/libexpat.a" "$OUT"/{portable-text,portable-numeric,portable-ctype,memory-abi,single-activity,pc-services,activity-exit,native-locale,native-resources,native-stdio,native-signal,native-calendar}.o build/native-estate-process.o build/musl/libpyumi-math.a "$(cc -print-libgcc-file-name)"
nm -u "$OUT/target-full-closure.o"
ld -T native/python_link.ld -o "$OUT/python-guest.elf" "$OUT/boot-tls.o" "$OUT/target-full-closure.o"
test -z "$(nm -u "$OUT/python-guest.elf")"
objcopy -O binary "$OUT/python-guest.elf" "$OUT/python-guest.bin"
size "$OUT/python-guest.elf"

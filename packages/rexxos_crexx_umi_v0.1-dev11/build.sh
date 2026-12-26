#!/usr/bin/env bash
# Rebuild from two pinned inputs: upstream checkout and extracted Python µMI dev12.
set -euo pipefail
D=$(cd "$(dirname "$0")" && pwd)
S=$(realpath "$1")
P=$(realpath "$2")
W=$(realpath -m "${3:-$D/build}")
mkdir -p "$W"/{host,core,shim,artifacts,fixtures}
python3 "$D/build-core.py" "$S" "$W/host"
python3 - "$D" "$W" <<'PY'
import sys, pathlib, shlex, subprocess
d,w=map(pathlib.Path,sys.argv[1:])
f=shlex.split((w/'host/flags.txt').read_text())
host=w/'host/witness'
subprocess.run(['gcc',*f,str(d/'witness.c'),str(w/'host/librxlean.a'),'-lm','-o',str(host)],check=True)
for a,b in [(7,9),(11,11),(0,4),(-8,6),(13,17),(125,8),(-5,-7),(99,99)]:
    subprocess.run([str(host),str(w/'fixtures'/f'{a}-{b}.rxbin'),str(a),str(b)],check=True)
PY
EXTRA_CFLAGS='-ffreestanding -fno-pie -fno-stack-protector -mno-red-zone -fno-builtin' python3 "$D/build-core.py" "$S" "$W/core"
(cd "$P"; sha256sum -c SHA256SUMS >/dev/null)
C=(-Os -ffreestanding -fno-builtin -fno-pie -fno-stack-protector -mno-red-zone -ffunction-sections -fdata-sections)
for s in arena memory_abi portable_text portable_numeric portable_ctype single_activity pc_services activity_exit native_locale native_resources native_signal native_calendar; do
    gcc "${C[@]}" -c "$P/native/$s.c" -o "$W/shim/$s.o"
done
g++ "${C[@]}" -fno-exceptions -fno-rtti -c "$P/native/native_stdio.cpp" -o "$W/shim/native_stdio.o"
g++ "${C[@]}" -fno-exceptions -fno-rtti -c "$P/estate/dev37/NativeProcess.cpp" -o "$W/shim/native_process.o"
gcc -c -DPYUMI_NATIVE_TLS -m64 -ffreestanding -fno-pie "$P/native/boot.S" -o "$W/shim/boot.o"
gcc -std=gnu99 "${C[@]}" -c "$D/compat.c" -o "$W/shim/compat.o"
gcc -std=gnu11 -c -Os -ffreestanding -fno-pie -fno-stack-protector -mno-red-zone -I"$P/native" -I"$S/interpreter" -I"$S/platform" -I"$W/core" -I"$S/rxpa" -I"$S/binutils/include" "$D/guest.c" -o "$W/shim/guest.o"
gcc -std=gnu11 "${C[@]}" -I"$S/interpreter" -I"$S/platform" -I"$W/core" -I"$S/rxpa" -I"$S/binutils/include" -c "$D/task.c" -o "$W/shim/task.o"
gcc -std=gnu11 "${C[@]}" -I"$S/interpreter" -I"$S/platform" -I"$W/core" -I"$S/rxpa" -I"$S/binutils/include" -c "$D/bank.c" -o "$W/shim/bank.o"
gcc -std=gnu11 "${C[@]}" -I"$S/interpreter" -I"$S/platform" -I"$W/core" -I"$S/rxpa" -I"$S/binutils/include" -c "$D/service.c" -o "$W/shim/service.o"
gcc -std=gnu11 "${C[@]}" -I"$S/interpreter" -I"$S/platform" -I"$W/core" -I"$S/rxpa" -I"$S/binutils/include" -c "$D/task2.c" -o "$W/shim/task2.o"
gcc -std=gnu11 "${C[@]}" -I"$S/interpreter" -I"$S/platform" -I"$W/core" -I"$S/rxpa" -I"$S/binutils/include" -c "$D/slots.c" -o "$W/shim/slots.o"
ld --gc-sections -T "$P/native/python_link.ld" -o "$W/artifacts/guest.elf" "$W"/shim/*.o "$W/core/librxlean.a" "$P/commissioning/dev10/libpyumi-math.a" "$(gcc -print-libgcc-file-name)"
test -z "$(nm -u "$W/artifacts/guest.elf")"
size "$W/artifacts/guest.elf"
objcopy -O binary "$W/artifacts/guest.elf" "$W/artifacts/guest.bin"
sha256sum "$W/artifacts/"*

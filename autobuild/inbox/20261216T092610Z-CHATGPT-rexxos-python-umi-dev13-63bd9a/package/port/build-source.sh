#!/usr/bin/env bash
# Architecture Tom Dyer; actual CPython 3.13.5 source build, no network.
# Usage: port/build-source.sh Python-3.13.5.tar.xz NEW_WORKDIR
set -euo pipefail
D=$(cd "$(dirname "$0")/.." && pwd)
A=$(realpath "$1"); W=$(realpath -m "$2")
JOBS=${JOBS:-4}; PYTHON=${PYTHON:-/usr/bin/python3}
printf '%s  %s\n' 93e583f243454e6e9e4588ca2c2662206ad961659863277afcdb96801647d640 "$A" | sha256sum -c -
test ! -e "$W" || { echo 'Use a fresh build directory'; exit 2; }
mkdir -p "$W/src" "$W/build" "$W/evidence"
tar -xf "$A" -C "$W/src"
S="$W/src/Python-3.13.5"; B="$W/build"; E="$W/evidence"
O="$W/witness"; mkdir "$O" "$B/Modules"
cp "$D/port/Setup.local" "$B/Modules/Setup.local"
cd "$B"
CFLAGS="-O2 -ffreestanding -fno-pie -fno-stack-protector -mno-red-zone" LDFLAGS="-no-pie" "$S/configure" --disable-shared --disable-test-modules --without-ensurepip --without-pymalloc --without-mimalloc --without-system-expat --without-system-libmpdec > "$E/configure.log" 2>&1
make -j"$JOBS" libpython3.13.a Modules/expat/libexpat.a > "$E/build-static.log" 2>&1
cp pyconfig.h "$E/pyconfig-commissioning.h"
cp Modules/config.c "$E/config-builtins.c"
cp libpython3.13.a "$B/libpython3.13-commissioning.a"
# Exact source-derived frozen resource inventory; build-time Python must match.
"$PYTHON" "$D/tests/freeze_stdlib.py" "$S/Lib" "$O/startup-frozen.h" "$E/frozen-manifest.tsv"
cmp "$D/evidence/dev3/frozen-manifest.tsv" "$E/frozen-manifest.tsv"
"$PYTHON" -c 'from pathlib import Path;import sys;b=Path(sys.argv[1]).read_bytes()+b"\0";Path(sys.argv[2]).write_text("static const unsigned char bootstrap[]={"+",".join(map(str,b))+"};\n")' "$D/src/bootstrap.py" "$O/bootstrap.h"
cd "$D"
make build/arena.o build/python-native-entry.o build/portable-text.o build/portable-numeric.o build/portable-ctype.o build/native-estate-stdio.o build/native-estate-process.o > "$E/runtime-compile.log"
C=(-std=c11 -O2 -ffreestanding -fno-builtin -fno-pie -fno-stack-protector -mno-red-zone -Wall -Wextra -Werror)
R=(build/arena.o build/python-native-entry.o)
PORT=(build/portable-text.o build/portable-numeric.o build/portable-ctype.o build/native-estate-stdio.o build/native-estate-process.o)
compile_bridge(){
  cc "${C[@]}" -I"$B" -I"$S/Include" -I"$O" -Inative -c native/python_startup.c -o "$O/startup-$1.o"
  cc "${C[@]}" -I"$B" -I"$S/Include" -Inative -c native/python_bank.c -o "$O/bank-$1.o"
}
host_test(){
  local mode=$1; shift
  cc -O2 -no-pie -std=c11 -Wall -Wextra -Werror -Inative tests/startup_host.c "$O/startup-$mode.o" "$O/bank-$mode.o" build/arena.o "$B/libpython3.13.a" "$B/Modules/expat/libexpat.a" -lm -ldl -lpthread -o "$O/startup-$mode"
  "$PYTHON" -I -S tests/startup_host_check.py "$O/startup-$mode" --source-static "$B/libpython3.13.a" "$@" |& tee "$E/$mode-startup.log"
}
compile_bridge static
host_test static
ld -r -o "$O/core-closure.o" "$O/startup-static.o" "$O/bank-static.o" "${R[@]}" "$B/libpython3.13.a" "$B/Modules/expat/libexpat.a"
nm -u "$O/core-closure.o" > "$E/core-undefined.txt"
ld -r -o "$O/core-plus-runtime.o" "$O/core-closure.o" "${PORT[@]}"
nm -u "$O/core-plus-runtime.o" > "$E/core-plus-runtime-undefined.txt"
"$PYTHON" port/reduce_config.py "$E/pyconfig-commissioning.h" port/native-disable.txt "$B/pyconfig.h" > "$E/native-disabled.txt"
make -C "$B" -j"$JOBS" DYNLOADFILE=dynload_stub.o libpython3.13.a Modules/expat/libexpat.a > "$E/native-reduced-build.log" 2>&1
cp "$B/pyconfig.h" "$E/pyconfig-native-candidate.h"
compile_bridge reduced
host_test reduced --reduced
ld -r -o "$O/target-closure.o" "$O/startup-reduced.o" "$O/bank-reduced.o" "${R[@]}" "$B/libpython3.13.a" "$B/Modules/expat/libexpat.a" "${PORT[@]}"
nm -u "$O/target-closure.o" > "$E/target-undefined.txt"
cc "${C[@]}" -DPYUMI_NATIVE_MEMORY_ABI -I"$B" -I"$S/Include" -I"$O" -Inative -c native/python_startup.c -o "$O/startup-target.o"
cc "${C[@]}" -c native/memory_abi.c -o "$O/memory-abi.o"
cc -c -DPYUMI_NATIVE_TLS -m64 -ffreestanding -fno-pie native/boot.S -o "$O/boot-tls.o"
ld -r -o "$O/target-native-closure.o" "$O/startup-target.o" "$O/bank-reduced.o" "${R[@]}" "$B/libpython3.13.a" "$B/Modules/expat/libexpat.a" "${PORT[@]}" "$O/memory-abi.o" "$(cc -print-libgcc-file-name)"
nm -u "$O/target-native-closure.o" > "$E/target-native-undefined.txt"
wc -l "$E/"*undefined.txt
size "$O/target-native-closure.o" | tee "$E/target-size.txt"
# Attempt final link. It must not produce a runnable artefact with unresolved symbols.
if ld -T native/python_link.ld -o "$O/python-guest.elf" "$O/boot-tls.o" "$O/target-native-closure.o" 2>"$E/final-link-refusal.log"; then
  test -z "$(nm -u "$O/python-guest.elf")"
  echo 'Native linked; NOT yet boot-qualified'
else
  rm -f "$O/python-guest.elf"
  echo 'Native link gate remains open (see final-link-refusal.log)'
fi

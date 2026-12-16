#!/usr/bin/env bash
set -euo pipefail
D=$(cd "$(dirname "$0")/.." && pwd)
cd "$D"; mkdir -p build/dev11/rom1
P=estate/dev37/rom1; O=build/dev11/rom1
while read -r sha name;do test "$(git hash-object "$P/$name")" = "$sha";done < "$P/GIT-BLOBS.txt"
for x in a b;do
 cc -O2 -fPIC -ffreestanding -fno-builtin -fno-stack-protector -mno-red-zone -fno-asynchronous-unwind-tables -fno-unwind-tables -c "$P/rom_library_$x.c" -o "$O/math-$x.o"
 ld -shared --hash-style=sysv -T "$P/rom_library.ld" -o "$O/math-$x.so" "$O/math-$x.o"
 test -z "$(nm -u "$O/math-$x.so")"
 readelf -lW "$O/math-$x.so"
done
printf '#define ROM1_A_BYTES %sULL\n#define ROM1_B_BYTES %sULL\n' "$(stat -c%s "$O/math-a.so")" "$(stat -c%s "$O/math-b.so")" > "$O/rom1_manifest.h"
(cd "$O";sha256sum math-{a,b}.so > ROM1-SHA256SUMS)

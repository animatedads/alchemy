#!/usr/bin/env bash
# Build the exact v1.2.5 musl math source subset, not the host libm.
set -euo pipefail
D=$(cd "$(dirname "$0")/.." && pwd)
P="$D/third_party/musl-v1.2.5"; O=$(realpath -m "$1");mkdir -p "$O"
cd "$P"
objs=()
while read -r expected path; do
 if [[ "$expected" == Repository ]]; then continue; fi
 actual=$(git hash-object -- "$path")
 test "$actual" = "$expected" || { echo "Source hash mismatch: $path";exit 2; }
done < GIT-BLOBS.txt
for f in src/math/*.c;do
 cc -std=c11 -O2 -frounding-math -ffp-contract=off -ffreestanding -fno-builtin -fno-pie -fno-stack-protector -mno-red-zone -I src/internal -I arch/x86_64 -I "$D/port/musl-compat" -include "$D/port/musl-compat/compat.h" -c "$f" -o "$O/$(basename "$f" .c).o"
 objs+=("$O/$(basename "$f" .c).o")
done
rm -f "$O/libpyumi-math.a"
ar rcs "$O/libpyumi-math.a" "${objs[@]}"
ld -r -o "$O/libpyumi-math.o" "${objs[@]}"
nm -u "$O/libpyumi-math.o"

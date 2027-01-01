#!/bin/bash
# build-android3d.sh OUT: libood3dandroid.so for a phone (arm64-v8a) and the emulator (x86_64).
# Needs NDK (r29) and OOD3D (the package oorexx_ood3d_v0.1.0-dev2, unchanged).
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.
set -e
HERE=$(cd "$(dirname "$0")/.." && pwd); OUT=$1
: "${NDK:?}" "${OOD3D:?}" "${OUT:?}"
for abi in arm64-v8a:aarch64 x86_64:x86_64; do
  mkdir -p "$OUT/${abi%%:*}"
  "$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/clang" --target=${abi##*:}-linux-android28 -std=gnu99 -O2 -fPIC -shared \
    -DSOKOL_GLES3 -I"$OOD3D/vendor/sokol" -I"$OOD3D/native" "$OOD3D/native/ood3d.c" "$HERE/android/native/ood3d_android.c" \
    -lGLESv3 -lEGL -landroid -llog -lm -Wl,--no-undefined -Wl,-z,max-page-size=16384 -Wl,-soname,libood3dandroid.so -o "$OUT/${abi%%:*}/libood3dandroid.so"
  ls -la "$OUT/${abi%%:*}/libood3dandroid.so"
done

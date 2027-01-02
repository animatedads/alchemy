#!/bin/bash
# librxcryptonative.so for one Android processor.  usage: build-crypto.sh x86_64|arm64-v8a OOREXX_BUILD_DIR OUT_DIR
# Needs OpenSSL's libcrypto.a for it (crypto/native/build-openssl.sh), under OSSL.
set -e
ABI=$1; ORX=$2; OUT=$3
NDK=${NDK:-/home/claude/android/android-ndk-r29}; SRC=${ORX_SRC:-/home/claude/android/oorexx}; OSSL=${OSSL:-/home/claude/android/ossl}
HERE=$(cd "$(dirname "$0")/.." && pwd)
case $ABI in x86_64) T=x86_64-linux-android;; arm64-v8a) T=aarch64-linux-android;; *) echo "ABI?"; exit 2;; esac
B=$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin; W=$(mktemp -d); trap 'rm -rf $W' EXIT
I="-I$OSSL/$ABI/include -I$OSSL/src/include"
for f in crypto_wasm crypto_compat; do $B/clang --target=${T}28 -O2 -fPIC -fvisibility=hidden -Wno-ignored-attributes -Wno-unknown-attributes $I -c $HERE/crypto/native/$f.c -o $W/$f.o; done
# nodelete: OpenSSL leaves each thread a clean-up routine that runs when the thread ends, after ooRexx
# has unloaded its libraries.  Unloaded, this one took the app down at the end of every program that used it.
$B/clang++ --target=${T}28 -std=c++17 -O2 -fPIC -Wall -Wno-unused-parameter $I -I$SRC/api -I$SRC/api/platform/unix -shared $HERE/crypto/native/rxcryptonative.cpp $W/*.o \
  $OSSL/$ABI/libcrypto.a -L$ORX/lib -lrexx -lrexxapi -llog -Wl,--exclude-libs,ALL -Wl,--gc-sections -Wl,--no-undefined -Wl,-z,max-page-size=16384 -Wl,-z,nodelete -Wl,-soname,librxcryptonative.so -o $OUT/librxcryptonative.so
$B/llvm-strip --strip-unneeded $OUT/librxcryptonative.so
ls -la $OUT/librxcryptonative.so

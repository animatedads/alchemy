#!/bin/bash
# Build liborxhost.so and hosttest for one Android ABI.
# usage: build-native.sh x86_64|arm64-v8a OOREXX_BUILD_DIR OUT_DIR
set -e
ABI=$1; ORX=$2; OUT=$3
NDK=${NDK:-/home/claude/android/android-ndk-r29}
SRC=${ORX_SRC:-/home/claude/android/oorexx}
HERE=$(cd "$(dirname "$0")/.." && pwd)
case $ABI in x86_64) T=x86_64-linux-android;; arm64-v8a) T=aarch64-linux-android;; *) echo "ABI?"; exit 2;; esac
CXX="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/clang++ --target=${T}28"
FLAGS="-std=c++17 -O2 -fPIC -Wall -I$SRC/api -I$SRC/api/platform/unix -I$HERE/native"
LINK="-L$ORX/lib -lrexx -lrexxapi -Wl,--no-undefined -Wl,-z,max-page-size=16384"
mkdir -p $OUT
$CXX $FLAGS -shared $HERE/native/orxhost.cpp $HERE/native/orxhost_jni.cpp -llog $LINK -Wl,-soname,liborxhost.so -o $OUT/liborxhost.so
$CXX $FLAGS $HERE/native/orxhost.cpp $HERE/tests/hosttest.cpp $LINK -o $OUT/hosttest
echo "built $OUT/liborxhost.so $OUT/hosttest"

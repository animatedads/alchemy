#!/bin/bash
# OpenSSL's libcrypto, static, for one Android processor.  usage: build.sh arm64-v8a|x86_64
set -e
HERE=/home/claude/android/ossl; export ANDROID_NDK_ROOT=/home/claude/android/android-ndk-r29
case $1 in arm64-v8a) T=android-arm64;; x86_64) T=android-x86_64;; esac
export PATH=$ANDROID_NDK_ROOT/toolchains/llvm/prebuilt/linux-x86_64/bin:$PATH
export SOURCE_DATE_EPOCH=$(git -C $HERE/src log -1 --format=%ct)
mkdir -p $HERE/$1; cd $HERE/$1
[ -f Makefile ] || ../src/Configure $T -D__ANDROID_API__=28 -fPIC -fvisibility=hidden no-apps no-docs no-tests no-shared no-dso no-module no-engine no-ui-console no-sock no-ssl no-tls no-dtls no-quic no-cmp no-cms no-ct no-ocsp no-ts no-srp no-psk no-legacy no-stdio no-weak-ssl-ciphers > configure.log 2>&1 || ../src/Configure $T -D__ANDROID_API__=28 -fPIC -fvisibility=hidden no-apps no-docs no-tests no-shared no-dso no-module no-ui-console no-sock no-legacy > configure.log 2>&1
make -s -j2 build_generated > make.log 2>&1 && make -s -j2 libcrypto.a >> make.log 2>&1
ls -la libcrypto.a

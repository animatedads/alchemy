#!/bin/bash
# configure ooRexx for Android arm64 with the NDK (no Termux)
NDK=/home/claude/android/android-ndk-r29
B=${1:-/home/claude/android/a64}
mkdir -p $B && cd $B && cmake -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE=$NDK/build/cmake/android.toolchain.cmake \
  -DANDROID_ABI=${ABI:-arm64-v8a} -DANDROID_PLATFORM=android-28 -DANDROID_STL=c++_shared \
  -DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES=ON \
  -DCMAKE_BUILD_TYPE=Release -DBUILD_DOCS=OFF -DORX_ENABLE_IPO=OFF \
  -DCMAKE_INSTALL_PREFIX=$B/inst /home/claude/android/oorexx

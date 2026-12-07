#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
sh native/build.sh
mkdir -p work/routing
"${CXX:-c++}" -std=c++17 -O2 -Wall -Wextra -Werror tests/gen_audio.cpp -o work/gen_audio
work/gen_audio work/routing routing
LD_LIBRARY_PATH="$PWD/native:${LD_LIBRARY_PATH:-}" rexx tests/profile_test.rex

#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
sh native/build.sh
mkdir -p work/synthetic
"${CXX:-c++}" -std=c++17 -O2 -Wall -Wextra -Werror tests/gen_audio.cpp -o work/gen_audio
work/gen_audio work/synthetic
LD_LIBRARY_PATH="$PWD/native:${LD_LIBRARY_PATH:-}" rexx tests/acoustic_test.rex

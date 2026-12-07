#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
: "${OOREXX_INCLUDE:=/usr/local/include}"
mkdir -p work
"${CXX:-c++}" -std=c++17 -O2 -ffp-contract=off -Wall -Wextra -Werror -fPIC -shared -I"$OOREXX_INCLUDE" tests/fixture_matmul.cpp -o work/libfixturematmul.so
LD_LIBRARY_PATH="$PWD/native:$PWD/work:${LD_LIBRARY_PATH:-}" rexx tests/gpu_emission_test.rex

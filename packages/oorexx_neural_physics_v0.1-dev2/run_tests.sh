#!/bin/sh
set -eu
cd "$(dirname "$0")"
${CXX:-g++} -std=c++17 -O2 -Wall -Wextra -Werror -shared -fPIC nedo_cpu.cpp -o libnedo_cpu.so
python3 test_parity.py

#!/bin/sh
set -eu
cd "$(dirname "$0")"
"${CXX:-g++}" -std=c++17 -O3 -Wall -Wextra -pedantic code/collision_kernel.cpp -o code/collision_kernel

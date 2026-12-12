#!/bin/sh
set -eu
: "${OOREXX_INCLUDE:=/usr/local/include}"
cd "$(dirname "$0")"
"${CXX:-c++}" -std=c++17 -O2 -Wall -Wextra -Werror -fPIC -shared -I"$OOREXX_INCLUDE" spear_acoustic.cpp -o libspearacoustic.so

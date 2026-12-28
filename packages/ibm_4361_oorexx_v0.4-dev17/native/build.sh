#!/bin/sh
# build.sh [FOLDER]: builds libs370block.so there, or next to this file. That folder belongs into LD_LIBRARY_PATH.
# OOREXX_HOME is where ooRexx keeps include/ and bin/ or lib/; without it rexx on the PATH is asked.
set -e; O=${1:-$(dirname "$0")}; mkdir -p "$O"; O=$(cd "$O" && pwd); cd "$(dirname "$0")"
H=${OOREXX_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v rexx)")")")}
[ -f "$H/include/oorexxapi.h" ] || { echo "no oorexxapi.h under $H/include: set OOREXX_HOME"; exit 1; }
${CXX:-g++} -std=gnu++17 -O2 -fno-strict-aliasing -shared -fPIC -I"$H/include" -o "$O/libs370block.so" s370block.cpp
echo "built $O/libs370block.so"

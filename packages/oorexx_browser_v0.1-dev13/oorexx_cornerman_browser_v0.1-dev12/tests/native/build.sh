#!/bin/sh
# build.sh REPO OUT   makes the large test guest OUT from REPO's rexxos_micro_mi dev37 in a private copy, with large_umi.patch.
# OOREXX_INCLUDE: the folder with oorexxapi.h (default: beside the rexx on PATH). Architecture: Tom Dyer. Guest: ChatGPT.
# Script and patch: Claude (Opus 5.6), 24 Dec 2026.
set -eu
me=$(cd "$(dirname "$0")" && pwd); SRC="$1/packages/rexxos_micro_mi_v0.1-dev37"; OUT=$2
: "${OOREXX_INCLUDE:=$(cd "$(dirname "$(readlink -f "$(command -v rexx)")")/../include" && pwd)}"; export OOREXX_INCLUDE
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
cp -r "$SRC/." "$T/"; cd "$T"
sh commissioning/prepare-binaries.sh >/dev/null
patch -p1 < "$me/large_umi.patch" >/dev/null
CXX="${CXX:-g++} -U_FORTIFY_SOURCE" sh commissioning/emulator/build.sh >/dev/null
cp build/native-emulator.elf "$OUT"; sha256sum "$OUT"

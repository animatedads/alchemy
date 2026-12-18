#!/usr/bin/env bash
# build.sh OUT XTP_ROOT -- builds the cREXX MI into OUT, never into the repository.  Two ways to get cREXX:
#   snapshot (default): the cREXX develop binary snapshot ~/Downloads/CREXX-dev-snapshot-linux-x64.zip (or
#     CREXX_SNAPSHOT_ZIP), commit 64af36ed10f0, SHA-256 checked.  Its rxc, rxas, rxbvm and library are used as they
#     are; this package's two providers are compiled against its own rxpa header (crexxpa.h, shipped in the
#     snapshot under examples/franz-lotto/crexx/gui-provider/include).  About a minute.
#   frozen source: set CREXX_ARCHIVE to the cdeee3f source archive (crexx-src-cdeee3f.tar.gz, SHA-256 checked);
#     cREXX is built from it with the providers added to lib/plugins.  About 7.5 minutes on two cores.
# Either way: the MI modules are compiled in import order into OUT/mods, the providers are placed both in OUT/mods
# (a compile-time import root: the snapshot's rxc binds user providers only from an -i root) and in the runtime's
# bin/providers (where rxbvm looks), and OUT/runner.txt gets the one-line MI command, rxbvm first
# (GRID_MI_RUNNER_CREXX, grid emulator dev50 and later; under noshell only rxbvm's folder need be seen).
# XTP_ROOT: the grid emulator's bin/grid-xtp-native output (lib/libxtp.a and the operational planner library).
# Needs gcc, g++, OpenSSL's libcrypto headers, unzip; cmake 3.24+ and make for the frozen source only.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 17-18 Dec 2026.
set -euo pipefail
PKG="$(cd "$(dirname "$0")" && pwd)"
OUT="$1"; XTP_ROOT="$2"
step() { echo "$(date -u +%H:%M:%S) BUILD $*"; }
fail() { echo "BUILD FAIL: $*" >&2; exit 2; }
[ -f "$XTP_ROOT/lib/libxtp.a" ] || fail "no built XTP dev38 core in $XTP_ROOT (lib/libxtp.a)"
# the operational planner library XTP links with: planner-src/lib when bin/grid-xtp-native built it (it passes
# OPERATIONAL_PLANNER_DIR), build/planner/lib when XTP's own Makefile built its private copy
PLANNER=""
for c in "$XTP_ROOT/planner-src/lib/liboperational_planner.a" "$XTP_ROOT/build/planner/lib/liboperational_planner.a"; do
  [ -f "$c" ] && { PLANNER="$c"; break; }
done
[ -n "$PLANNER" ] || fail "no liboperational_planner.a under $XTP_ROOT (planner-src/lib or build/planner/lib)"
step "XTP core $XTP_ROOT/lib/libxtp.a, planner $PLANNER"
mkdir -p "$OUT"; rm -rf "$OUT/mods"; mkdir -p "$OUT/mods"

if [ -n "${CREXX_ARCHIVE:-}" ]; then
  SUM=4457edbaea4a90506fb82e6a2227a8358cb62f22379d27c8c1589b7f6be33a06
  step "cREXX from the frozen source: $CREXX_ARCHIVE"
  [ -f "$CREXX_ARCHIVE" ] || fail "the frozen cREXX archive is missing: $CREXX_ARCHIVE"
  echo "$SUM  $CREXX_ARCHIVE" | sha256sum -c - || fail "$CREXX_ARCHIVE is not the frozen cdeee3f archive"
  rm -rf "$OUT/crexx" "$OUT/build"; mkdir "$OUT/crexx"
  tar -xzf "$CREXX_ARCHIVE" -C "$OUT/crexx" --strip-components=1
  cp -r "$PKG/plugins/osslcrypto" "$PKG/plugins/xtp" "$OUT/crexx/lib/plugins/"
  printf 'add_subdirectory(osslcrypto)\nadd_subdirectory(xtp)\n' >> "$OUT/crexx/lib/plugins/CMakeLists.txt"
  step "configuring and building (Release): rxc rxas rxbvm library compiler_exit_bin fs _platform _osslcrypto _xtp"
  cmake -S "$OUT/crexx" -B "$OUT/build" -DCMAKE_BUILD_TYPE=Release -DXTP_ROOT="$XTP_ROOT" -DXTP_PLANNER_LIB="$PLANNER" \
    > "$OUT/cmake.log" 2>&1 || { tail -40 "$OUT/cmake.log" >&2; exit 1; }
  cmake --build "$OUT/build" -j "$(nproc 2>/dev/null || echo 2)" --target rxc rxas rxbvm library compiler_exit_bin fs \
    _platform _osslcrypto _xtp > "$OUT/make.log" 2>&1 || { tail -60 "$OUT/make.log" >&2; exit 1; }
  B="$OUT/build/bin"
else
  ZIP="${CREXX_SNAPSHOT_ZIP:-$HOME/Downloads/CREXX-dev-snapshot-linux-x64.zip}"
  SUM=dea93e69f79a78cfcea072a6b245e01762824dea6317071f41d00b4d94a86a00
  step "cREXX develop binary snapshot: $ZIP"
  [ -f "$ZIP" ] || fail "the cREXX snapshot is missing: $ZIP"
  echo "$SUM  $ZIP" | sha256sum -c - || fail "$ZIP is not the cREXX snapshot 64af36ed10f0"
  rm -rf "$OUT/crexx-bin"; mkdir -p "$OUT/crexx-bin"
  unzip -q "$ZIP" -d "$OUT/crexx-bin"
  R="$OUT/crexx-bin/CREXX-linux-x64"; B="$R/bin"
  step "$(cat "$R/VERSION")"
  INC="$R/examples/franz-lotto/crexx/gui-provider/include"
  [ -f "$INC/rxpa/crexxpa.h" ] || fail "the snapshot has no rxpa header at $INC/rxpa/crexxpa.h"
  step "compiling providers rx_osslcrypto and rx_xtp against the snapshot's rxpa header"
  cc -fPIC -O3 -DNDEBUG -shared -DBUILD_DLL -DPLUGIN_ID=rx_osslcrypto -I"$INC/rxpa" -I"$INC" \
    -o "$B/rx_osslcrypto.rxplugin" "$PKG/plugins/osslcrypto/osslcrypto.c" -lcrypto
  c++ -fPIC -O3 -DNDEBUG -shared -DBUILD_DLL -DPLUGIN_ID=rx_xtp -Wno-write-strings -I"$INC/rxpa" -I"$INC" \
    -I"$XTP_ROOT/include" -o "$B/rx_xtp.rxplugin" "$PKG/plugins/xtp/xtp_crexx_native.cpp" \
    "$XTP_ROOT/lib/libxtp.a" "$PLANNER" -lcrypto
fi
for f in rxc rxas rxbvm library.rxbin rxcexits.rxbin rx_osslcrypto.rxplugin rx_xtp.rxplugin; do
  [ -f "$B/$f" ] || fail "$B/$f is missing"
done
mkdir -p "$B/providers"
cp "$B/rx_osslcrypto.rxplugin" "$B/rx_xtp.rxplugin" "$B/providers/"
cp "$B/rx_osslcrypto.rxplugin" "$B/rx_xtp.rxplugin" "$OUT/mods/"
step "compiling the MI modules"
compile() {  # compile NAME SOURCE
  ( cd "$OUT/mods" && "$B/rxc" -i "$B;." -o "$1" "$2" > "$1.rxc.log" 2>&1 ) \
    || { cat "$OUT/mods/$1.rxc.log" >&2; fail "rxc $2"; }
  ( cd "$OUT/mods" && "$B/rxas" -o "$1" "$1" ) || fail "rxas $1"
  echo "  $1 <- $(basename "$2")"
}
compile qfxtp "$PKG/src/qfxtp.crexx"
compile qgraph "$PKG/src/qgraph.crexx"
compile qflink "$PKG/src/qflink.crexx"
compile rto2 "$PKG/src/rto2.crexx"
compile crexxjobs "$PKG/jobs/CustomerFile.crexx"
compile rtopart "$PKG/src/rtopart.crexx"
compile mi "$PKG/src/mi.crexx"
M="$OUT/mods"
echo "$B" > "$OUT/crexx-bin.txt"
echo "$B/rxbvm $M/mi $M/qflink $M/qfxtp $M/qgraph $M/rto2 $M/rtopart $M/crexxjobs $B/library -a" > "$OUT/runner.txt"
step "done; MI command: $(cat "$OUT/runner.txt")"

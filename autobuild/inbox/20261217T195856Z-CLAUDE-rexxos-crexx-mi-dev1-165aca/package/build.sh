#!/usr/bin/env bash
# build.sh OUT XTP_ROOT -- builds the cREXX MI from the frozen cREXX source (commit cdeee3f) into OUT, never into the
# repository:
#   1. checks the archive's SHA-256, unpacks it into OUT/crexx;
#   2. adds this package's two cREXX providers to it (plugins/osslcrypto over OpenSSL, plugins/xtp over the unchanged
#      XTP dev38 C++ core built in XTP_ROOT -- the grid emulator's bin/grid-xtp-native output);
#   3. builds only what the MI needs: rxc, rxas, rxbvm, the cREXX library, rxc's exits, the rxfs and rxplatform providers,
#      _osslcrypto and _xtp;
#   4. compiles the MI's modules into OUT/mods, in import order;
#   5. writes OUT/runner.txt: the one-line command that starts an MI (GRID_MI_RUNNER_CREXX for dev50, CREXX_MI_RUNNER
#      for tests/bin/rexx-or-crexx-mi).  rxbvm is its first word, so under noshell only rxbvm's folder need be seen.
# CREXX_ARCHIVE: the frozen archive (default ~/Downloads/crexx-src-cdeee3f.tar.gz).  Needs cmake 3.24+, gcc, g++,
# make and OpenSSL's libcrypto headers.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 17 Dec 2026.
set -euo pipefail
PKG="$(cd "$(dirname "$0")" && pwd)"
OUT="$1"; XTP_ROOT="$2"
ARCHIVE="${CREXX_ARCHIVE:-$HOME/Downloads/crexx-src-cdeee3f.tar.gz}"
SUM=4457edbaea4a90506fb82e6a2227a8358cb62f22379d27c8c1589b7f6be33a06
step() { echo "$(date -u +%H:%M:%S) BUILD $*"; }
step "frozen cREXX source: $ARCHIVE"
[ -f "$ARCHIVE" ] || { echo "BUILD FAIL: the frozen cREXX archive is missing: $ARCHIVE" >&2; exit 2; }
echo "$SUM  $ARCHIVE" | sha256sum -c - || { echo "BUILD FAIL: $ARCHIVE is not the frozen cdeee3f archive" >&2; exit 2; }
[ -f "$XTP_ROOT/lib/libxtp.a" ] || { echo "BUILD FAIL: no built XTP dev38 core in $XTP_ROOT (lib/libxtp.a)" >&2; exit 2; }
# the operational planner library XTP links with: planner-src/lib when bin/grid-xtp-native built it (it passes
# OPERATIONAL_PLANNER_DIR), build/planner/lib when XTP's own Makefile built its private copy
PLANNER=""
for c in "$XTP_ROOT/planner-src/lib/liboperational_planner.a" "$XTP_ROOT/build/planner/lib/liboperational_planner.a"; do
  [ -f "$c" ] && { PLANNER="$c"; break; }
done
[ -n "$PLANNER" ] || { echo "BUILD FAIL: no liboperational_planner.a under $XTP_ROOT (planner-src/lib or build/planner/lib)" >&2; exit 2; }
step "XTP core $XTP_ROOT/lib/libxtp.a, planner $PLANNER"
# CREXX_MI_REUSE=1 keeps an earlier unpack and build in OUT (a developer's rerun); Autobuild always starts clean.
mkdir -p "$OUT"; rm -rf "$OUT/mods"
if [ "${CREXX_MI_REUSE:-}" != 1 ] || [ ! -d "$OUT/crexx" ]; then
  rm -rf "$OUT/crexx" "$OUT/build"
  step "unpacking into $OUT/crexx"
  mkdir "$OUT/crexx"; tar -xzf "$ARCHIVE" -C "$OUT/crexx" --strip-components=1
  step "adding providers osslcrypto and xtp"
  cp -r "$PKG/plugins/osslcrypto" "$PKG/plugins/xtp" "$OUT/crexx/lib/plugins/"
  printf 'add_subdirectory(osslcrypto)\nadd_subdirectory(xtp)\n' >> "$OUT/crexx/lib/plugins/CMakeLists.txt"
else
  step "reusing $OUT/crexx (CREXX_MI_REUSE=1); providers refreshed"
  cp -r "$PKG/plugins/osslcrypto" "$PKG/plugins/xtp" "$OUT/crexx/lib/plugins/"
fi
step "configuring (Release)"
cmake -S "$OUT/crexx" -B "$OUT/build" -DCMAKE_BUILD_TYPE=Release -DXTP_ROOT="$XTP_ROOT" -DXTP_PLANNER_LIB="$PLANNER" > "$OUT/cmake.log" 2>&1 \
  || { tail -40 "$OUT/cmake.log" >&2; exit 1; }
step "building rxc rxas rxbvm library compiler_exit_bin fs _platform _osslcrypto _xtp"
J=$(nproc 2>/dev/null || echo 2)
cmake --build "$OUT/build" -j "$J" --target rxc rxas rxbvm library compiler_exit_bin fs _platform _osslcrypto _xtp > "$OUT/make.log" 2>&1 \
  || { tail -60 "$OUT/make.log" >&2; exit 1; }
B="$OUT/build/bin"
for f in rxc rxas rxbvm library.rxbin rxcexits.rxbin rxfs.rxplugin rxplatform.rxplugin rx_osslcrypto.rxplugin rx_xtp.rxplugin; do
  [ -f "$B/$f" ] || { echo "BUILD FAIL: $B/$f was not built" >&2; exit 1; }
done
# rxbvm resolves RXPA providers only in bin/providers (and ./providers); the cREXX build stages its own there, but
# not these two, which are this package's, so they are placed there here.
mkdir -p "$B/providers"
cp "$B/rx_osslcrypto.rxplugin" "$B/rx_xtp.rxplugin" "$B/providers/"
step "compiling the MI modules"
mkdir -p "$OUT/mods"
compile() {  # compile NAME SOURCE
  ( cd "$OUT/mods" && "$B/rxc" -i "$B;." -o "$1" "$2" > "$1.rxc.log" 2>&1 ) \
    || { cat "$OUT/mods/$1.rxc.log" >&2; echo "BUILD FAIL: rxc $2" >&2; exit 1; }
  ( cd "$OUT/mods" && "$B/rxas" -o "$1" "$1" ) || { echo "BUILD FAIL: rxas $1" >&2; exit 1; }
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
echo "$B/rxbvm $M/mi $M/qflink $M/qfxtp $M/qgraph $M/rto2 $M/rtopart $M/crexxjobs $B/library -a" > "$OUT/runner.txt"
step "done; MI command: $(cat "$OUT/runner.txt")"

#!/bin/sh
# Wrapper by Claude (Opus 5.5): runs ChatGPT's suite against the repository's
# own kits, building their native parts from source in a temporary directory
# (binaries shipped inside a source package are never used).
set -eu
cd "$(dirname "$0")/.."
REPO_ROOT="${REPO_ROOT:-${ALCHEMY_REPO_ROOT:-}}"
R="${REPO_ROOT:?REPO_ROOT or ALCHEMY_REPO_ROOT not set}/packages"
REXX_BIN="$(command -v rexx)"
OOREXX_ROOT="$(cd "$(dirname "$REXX_BIN")/.." && pwd)"
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT HUP INT TERM
cp -r "$R/newshell_native_providers_v0.1-dev18" "$W/np"
find "$W/np/lib" -name '*.so' -delete 2>/dev/null || true
(cd "$W/np" && REXX_INCLUDE="$OOREXX_ROOT/include" sh build.sh >/dev/null)
cp -r "$R/oorexx_process_v0.1-dev2" "$W/proc"
make -s -C "$W/proc/native" clean >/dev/null 2>&1 || true
make -s -C "$W/proc/native" OOREXX_ROOT="$OOREXX_ROOT" >/dev/null
export REXX_PATH="$PWD/src:$W/np/src:$R/newshell_llm_v0.1-dev6/src:$W/proc/src:$W/proc/src/providers:$R/oorexx_logging_v0.7/src${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$W/np/lib:$W/proc/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
for script in bin/mi-namespace-exec bin/stage-image.sh bin/mi-image tests/test-image.sh; do sh -n "$script"; done
echo "PASS shell syntax"
rexx -v
rexx tests/test.rex > "$W/mi.log"
cat "$W/mi.log"
[ "$(grep -c '^PASS ' "$W/mi.log")" = 73 ]
grep -qx 'MI SUITE PASSED' "$W/mi.log"
sh tests/test-image.sh > "$W/image.log"
cat "$W/image.log"
[ "$(grep -c '^PASS ' "$W/image.log")" = 20 ]
grep -qx 'IMAGE SUITE PASSED' "$W/image.log"
echo 'PASS MI launcher dev5: 93 assertions, separate from shell syntax'

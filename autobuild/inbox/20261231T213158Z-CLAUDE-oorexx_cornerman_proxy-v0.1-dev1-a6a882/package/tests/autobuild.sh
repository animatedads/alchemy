#!/bin/sh
# Autobuild's test. XTP is built in a folder of its own: the packages in git carry no built library.
set -eu
: "${ALCHEMY_REPO_ROOT:?must name a clone of main}"
cd "$(dirname "$0")/.."; PROXY_HOME=$PWD; export PROXY_HOME
X=$(mktemp -d); trap 'rm -rf "$X"' EXIT
cp -r "$ALCHEMY_REPO_ROOT/packages/oorexx_xtp_v0.1-dev38" "$X/xtp"
if [ -z "${OOREXX_INCLUDE:-}" ]; then OOREXX_INCLUDE=$(dirname "$(dirname "$(readlink -f "$(command -v rexx)")")")/include; fi
make -C "$X/xtp" -j2 OOREXX_INCLUDE="$OOREXX_INCLUDE" OPERATIONAL_PLANNER_DIR="$ALCHEMY_REPO_ROOT/packages/oorexx_operational_degradation_planner_v0.1-dev5" lib/liboorexx_xtp_native.so bin/xtp-admin > "$X/make.log" 2>&1 || { tail -30 "$X/make.log"; echo "FAIL XTP did not build"; exit 1; }
XTP_HOME="$X/xtp"; export XTP_HOME
rexx -v 2>&1 | head -1
sh tests/run.sh

#!/bin/sh
# Cornerman Teach server side v0.1-dev3 tests. Architecture: Tom Dyer. Code: Claude (Opus 5.5), 19 Dec 2026.
# Needs ooRexx 5.3 and an alchemy checkout (ALCHEMY_REPO_ROOT): Cornerman v0.1-dev22 (policy, crypto
# install, no-shell guard, CmFs), oorexx_logging v0.7, Crypto v0.8.5 with the Foreign Runtime v0.22.6,
# oorexx_posix, oorexx_archive, the SQL backend Cornerman's policy module loads.
# Interop (SR08 with the real Java client) needs JDK 21 and cornerman_teach_client_v0.1-dev15.
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
R="${ALCHEMY_REPO_ROOT:-$(cd "$here/../.." && pwd)}"
P="$R/packages"
CM="$P/oorexx_cornerman_v0.1-dev22"
W="${CMTEACH_WORK:-$(mktemp -d)}"
export REXX_PATH="$here:$here/tests:$CM:$CM/tests:$P/oorexx_logging_v0.7/src:$P/oorexx_posix_v0.1-dev1/src:$P/oorexx_posix_v0.1-dev1/src/providers:$P/oorexx_archive_v0.1-dev1/src:$P/oorexx_compress_v0.1-dev5/src:$P/oorexx_rexxsql_backend_v0.1.1/src:$P/oorexx_native_database_backends/src:$P/oorexx_crypto_v0.8.5/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.5/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
cd "$here"
echo "== unit (SR01-SR08, PR01-PR04, TT06-TT09, TT20, TT32, TT33, TT35)"
rexx tests/with_crypto.rex tests/unit_teach.rex "$W/unit"
echo "== plugin file hashes (the manifest pins what the core loads)"
rexx tests/with_crypto.rex tools/plugin_hashes.rex check
echo "== interop with the Java client (SR08)"
sh tests/interop/run_interop.sh "$W/interop"
echo "== Teach in the real Cornerman core dev33 (TC01-TC09, MT01-MT05, RT01-RT06)"
sh tests/run_core.sh "$W/core"
echo "ALL PASS"

#!/bin/sh
# run.sh -- build the ABI 2 witness and run it in QEMU (TCG).  Without QEMU or a compiler: SKIP (environmental).
set -u
cd "$(dirname "$0")/.."
command -v qemu-system-x86_64 >/dev/null 2>&1 || { echo "SKIP no qemu-system-x86_64 on this host (environmental)"; exit 0; }
command -v g++ >/dev/null 2>&1 || { echo "SKIP no g++ on this host (environmental)"; exit 0; }
sh tests/build_abi2.sh || exit 1
W=$(mktemp -d "${TMPDIR:-/tmp}/umi-abi2.XXXXXX"); trap 'rm -rf "$W"' EXIT
timeout 150 "${REXX_BIN:-rexx}" tests/qualify_abi2.rex "$W"

#!/bin/sh
# run.sh -- rexxos_umi_ga v0.1-dev1 qualification.  Architecture: Tom Dyer.  Specification v0.1: ChatGPT.
# Engine, guest, tests: Claude (Opus 5.5), 15 Dec 2026.
#   1. build (tests/build.sh);
#   2. hosted: the engine against the independent C model, known answers, operators, refusals, fuzz, OneMax quality;
#   3. QEMU: the GA personality under Muse's µMI BIOS 3 from a preloaded template, over the ABI 2 banks
#      (tests/qualify_ga.rex), every digest through crypto on the Foreign Runtime.
# Environment (Autobuild sets these from REPO_ROOT): CRYPTO_DIR, RUNTIME_REFERENCE_SRC, FOREIGN_RUNTIME_SRC,
# FOREIGN_RUNTIME_LIB, LOGGING_SRC.  No QEMU or nasm: SKIP (environmental).
set -u
cd "$(dirname "$0")/.."
ROOT="$PWD"
REPO_ROOT="${REPO_ROOT:-$ROOT/../..}"
CRYPTO_DIR="${CRYPTO_DIR:-$REPO_ROOT/packages/oorexx_crypto_v0.8.6}"
RUNTIME_REFERENCE_SRC="${RUNTIME_REFERENCE_SRC:-$REPO_ROOT/packages/runtime_reference_v0.4/src}"
FOREIGN_RUNTIME_SRC="${FOREIGN_RUNTIME_SRC:-$REPO_ROOT/packages/oorexx_foreign_runtime_v0.22.6/rexx}"
FOREIGN_RUNTIME_LIB="${FOREIGN_RUNTIME_LIB:-$REPO_ROOT/packages/oorexx_foreign_runtime_v0.22.6/build}"
LOGGING_SRC="${LOGGING_SRC:-$REPO_ROOT/packages/oorexx_logging_v0.7/src}"
need() { [ -e "$2" ] || { echo "FAIL missing $1: $2"; exit 1; }; }
command -v nasm >/dev/null 2>&1 || { echo "SKIP no nasm on this host (environmental)"; exit 0; }
command -v qemu-system-x86_64 >/dev/null 2>&1 || { echo "SKIP no qemu-system-x86_64 on this host (environmental)"; exit 0; }
need "Crypto 0.8.6" "$CRYPTO_DIR/src/CryptoForeignRuntimeProvider.cls"
need "Crypto compat library" "$CRYPTO_DIR/native/libcrypto_compat.so"
need "Runtime Reference v0.4" "$RUNTIME_REFERENCE_SRC/RuntimeImplementationReference.cls"
need "Foreign Runtime classes" "$FOREIGN_RUNTIME_SRC/foreign.cls"
need "Foreign Runtime library" "$FOREIGN_RUNTIME_LIB/libforeign_runtime.so"
need "oorexx_logging 0.7" "$LOGGING_SRC/LoggingCore.cls"
sh tests/build.sh || exit 1
echo "== hosted qualification"
./build/ga_test > build/ga_test.log 2>&1; rc=$?
grep -E "^(==|   |FAIL|RESULT|engine)" build/ga_test.log
[ $rc -eq 0 ] || { echo "FAIL hosted qualification"; exit 1; }
echo "== QEMU qualification under µMI BIOS 3"
ROM="$ROOT/bios/umi-bios.bin"
B=$(sha256sum "$ROM" | cut -c1-64)
[ "$B" = "724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260" ] || { echo "FAIL bios/umi-bios.bin is $B, not Muse's BIOS 3"; exit 1; }
W=$(mktemp -d "${TMPDIR:-/tmp}/umi-ga.XXXXXX"); trap 'rm -rf "$W"' EXIT
P0=$(sha256sum build/preload.bin | cut -c1-64)
REXX_PATH="$ROOT/rexx:$CRYPTO_DIR/src:$RUNTIME_REFERENCE_SRC:$FOREIGN_RUNTIME_SRC:$LOGGING_SRC" \
LD_LIBRARY_PATH="$FOREIGN_RUNTIME_LIB:$CRYPTO_DIR/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
UMI_BIOS="$ROM" UMI_PRELOAD="$ROOT/build/preload.bin" GA_HOST="$ROOT/build/ga_host" \
  timeout 900 "${REXX_BIN:-rexx}" tests/qualify_ga.rex "$W" || { echo "FAIL QEMU qualification"; exit 1; }
[ -f "$W/pss_active.txt" ] && echo "QEMU PSS during run 7 (active): $(awk '{print $2}' "$W/pss_active.txt") kB"
P1=$(sha256sum build/preload.bin | cut -c1-64)
[ "$P0" = "$P1" ] && echo "PASS the preloaded template is unchanged after the run (immutable guest template)" || { echo "FAIL the template changed"; exit 1; }
echo "PASS rexxos_umi_ga v0.1-dev1"

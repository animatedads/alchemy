#!/bin/sh
# run.sh -- rexxos_umi_ga v0.1-dev2.1 qualification.  Architecture: Tom Dyer.  Specification v0.1: ChatGPT.
# Engine, guest, tests: Claude (Opus 5.5), 15-16 Dec 2026.
#   1. build (tests/build.sh): NASM's relocation announcements logged, build report of tools and object sizes;
#   2. link: tests/qualify_link.rex verifies every relocation of every guest object in the linked image;
#   3. hosted: the engine against the independent C model, known answers, operators, refusals, fuzz, OneMax quality
#      (ga_test: ProtocolVersion 1, unchanged from dev1.1); then dev2 (ga_test2): numerics bit for bit and against
#      long-double libm, every benchmark's known answers, every legal operator combination, dev2 refusals, 3000
#      random jobs and 6000 fuzzed inputs against the model, and the benchmarks' optimisation quality;
#      the seven built-in fitness identities in the guest and the native µMI against Foreign Runtime digests;
#   4. µMI: tests/qualify_ga.rex - correctness, separated timing and (QEMU) the baseline's memory method, in the
#      columns native, tcg and kvm (UMI_ACCELS).  KVM unavailable is recorded, not failed, unless UMI_REQUIRE_KVM=1.
# Every digest (BIOS pin, baseline SHA256SUMS, template, envelopes, outputs) goes through crypto on the Foreign
# Runtime with its evidence checked; there is no sha256sum here.
# Run against the frozen µMI baseline: UMI_BASELINE=/path/to/umi-baseline-2026-12-15 (its qemu-umi and BIOS 3).
# Without it, the qemu-system-x86_64 on PATH is used and the results say so.
# Environment (Autobuild sets these from REPO_ROOT): CRYPTO_DIR, RUNTIME_REFERENCE_SRC, FOREIGN_RUNTIME_SRC,
# FOREIGN_RUNTIME_LIB, LOGGING_SRC.  No nasm or QEMU: SKIP (environmental).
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
need "Crypto 0.8.6" "$CRYPTO_DIR/src/CryptoForeignRuntimeProvider.cls"
need "Crypto compat library" "$CRYPTO_DIR/native/libcrypto_compat.so"
need "Runtime Reference v0.4" "$RUNTIME_REFERENCE_SRC/RuntimeImplementationReference.cls"
need "Foreign Runtime classes" "$FOREIGN_RUNTIME_SRC/foreign.cls"
need "Foreign Runtime library" "$FOREIGN_RUNTIME_LIB/libforeign_runtime.so"
need "oorexx_logging 0.7" "$LOGGING_SRC/LoggingCore.cls"
export REXX_PATH="$ROOT/rexx:$CRYPTO_DIR/src:$RUNTIME_REFERENCE_SRC:$FOREIGN_RUNTIME_SRC:$LOGGING_SRC"
export LD_LIBRARY_PATH="$FOREIGN_RUNTIME_LIB:$CRYPTO_DIR/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
REXX="${REXX_BIN:-rexx}"
digest() { "$REXX" tests/digest_files.rex "$@"; }
sh tests/build.sh || exit 1
echo "== link qualification"
if [ -f build/nasm-relocations.log ]; then "$REXX" tests/qualify_link.rex build build/nasm-relocations.log || exit 1
else "$REXX" tests/qualify_link.rex build || exit 1; fi
echo "== hosted qualification"
./build/ga_test > build/ga_test.log 2>&1; rc=$?
grep -E "^(==|   |FAIL|RESULT|engine)" build/ga_test.log
[ $rc -eq 0 ] || { echo "FAIL hosted qualification"; exit 1; }
./build/ga_test2 > build/ga_test2.log 2>&1; rc=$?
grep -E "^(==|   |FAIL|RESULT|engine)" build/ga_test2.log
[ $rc -eq 0 ] || { echo "FAIL hosted qualification (dev2)"; exit 1; }
"$REXX" tests/fitness_ids.rex --check src/ga_guest.asm || exit 1
"$REXX" tests/fitness_ids.rex --check tests/host/ga_native_umi.c || exit 1
echo "== µMI qualification"
PIN=724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260
ROM="$ROOT/bios/umi-bios.bin"
QEMU="${UMI_QEMU:-qemu-system-x86_64}"
PLATFORM="QEMU on PATH ($($QEMU --version 2>/dev/null | head -1)), not the frozen baseline"
if [ -n "${UMI_BASELINE:-}" ]; then
  echo "baseline: $UMI_BASELINE"
  digest --check "$UMI_BASELINE/SHA256SUMS" || { echo "FAIL the baseline does not match its SHA256SUMS"; exit 1; }
  digest "$UMI_BASELINE/umi-bios/umi-bios.bin" "$PIN" || { echo "FAIL the baseline BIOS is not BIOS 3"; exit 1; }
  QEMU="$UMI_BASELINE/qemu-umi/qemu-umi"
  ROM="$UMI_BASELINE/umi-bios/umi-bios.bin"
  PLATFORM="frozen baseline $(basename "$UMI_BASELINE"): qemu-umi $($QEMU --version | head -1 | awk '{print $4}') (42cb9003...), BIOS 3 (724353a4...)"
fi
command -v "$QEMU" >/dev/null 2>&1 || [ -x "$QEMU" ] || { echo "SKIP no QEMU on this host (environmental)"; exit 0; }
digest "$ROM" "$PIN" || { echo "FAIL $ROM is not Muse's BIOS 3 ($PIN)"; exit 1; }
echo "PASS BIOS 3 pin, digested on the Foreign Runtime"
W=$(mktemp -d "${TMPDIR:-/tmp}/umi-ga.XXXXXX"); trap 'rm -rf "$W"' EXIT
P0=$(digest build/preload.bin)
UMI_QEMU="$QEMU" UMI_BIOS="$ROM" UMI_PRELOAD="$ROOT/build/preload.bin" GA_HOST="$ROOT/build/ga_host" \
GA_NATIVE="$ROOT/build/ga_native_umi" UMI_PLATFORM="$PLATFORM" \
  timeout 1800 "$REXX" tests/qualify_ga.rex "$W"; rc=$?
cp "$W/results.md" build/results.md 2>/dev/null
[ $rc -eq 0 ] || { echo "FAIL µMI qualification"; exit 1; }
P1=$(digest build/preload.bin)
[ "$P0" = "$P1" ] && echo "PASS the preloaded template is unchanged (mapped share=off,readonly=on,rom=off; digests on the Foreign Runtime)" || { echo "FAIL the template changed"; exit 1; }
echo "PASS rexxos_umi_ga v0.1-dev2.1"

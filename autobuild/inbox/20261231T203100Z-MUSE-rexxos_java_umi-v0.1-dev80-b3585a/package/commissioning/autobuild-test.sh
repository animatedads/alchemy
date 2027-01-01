#!/bin/sh
# Java uMI dev80 Autobuild test (source-only package; proof/ classfiles
# travel in the tar for local grid waves and SKIP loudly when absent).
# 1. Rebuild the guest from source. The rebuilt hash is reported, not
#    gated: dev37 FAILed Autobuild (run 20261218T125347Z) because the
#    host gcc rebuilt guest.elf as 3593e0cf... against the locally
#    recorded 4317bc18..., so exact-hash gating across gcc versions
#    is the wrong predicate. Gate instead on no undefined symbols.
# 2. Rebuild uMI BIOS 4 from commissioning/umi-bios.S. Its hash is
#    reported, not gated (dev38 FAILed, run 20261219T121108Z, when the
#    host rebuilt BIOS 3 as 60e2b9f2... against recorded 724353a4...);
#    a published BIOS 4 binary, once in tree, is gated on its pin.
# 3. Two waves of four guests through DOWN/UP banks (Rows 50000-byte
#    proof, BIOS 4) plus, when proof/classes is present, Marc Remes's
#    NetRexx grid worker waves, using host
#    qemu-system-x86_64 if present.
# If no QEMU or no rexx on the host, step 3 SKIPs loudly; 1-2 still gate.
# The real-NetRexx testdate wave is not in this test: those class files
# are binary inputs and this submission travelled as text.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT HUP INT TERM

cp -a . "$work/package"
cd "$work/package"
sh build.sh
python3 make_rows.py
built=$(sha256sum guest.elf | cut -d' ' -f1)
echo "guest.elf rebuilt $built"
echo "recorded local dev80 guest.elf b3585a757c06ac0d6ff5a1a9a3766dcc2a60a715d2e1b809b40944f6ae88dfbb (reported, not gated)"
command -v nm >/dev/null 2>&1 || { echo "FAIL nm not on host; undefined-symbol gate cannot run"; exit 1; }
undef=$(nm -u guest.elf64)
if [ -n "$undef" ]; then
  echo "FAIL undefined symbols in rebuilt guest: $undef"
  exit 1
fi
echo "PASS guest rebuild, no undefined symbols"

# BIOS 4 adopted by Tom 2026-12-19 (Claude REQ-00012089 LINT0).
# Prefer the published BIOS 4 binary once the witness/bundles tree
# carries it, gated on pin a3cf30db...; until then waves run on the
# rebuild from the shipped BIOS 4 source, hash reported not gated
# (host rebuilds are toolchain-dependent and boot, as dev39 proved
# for BIOS 3). A published binary with the wrong hash fails loudly.
# Claude REQ-00013729: Autobuild does not set ALCHEMY_REPO_ROOT; the
# repo root arrives only as $REPO_ROOT declared in integration.json
# environment. ALCHEMY_REPO_ROOT kept as a local-run fallback.
REPO_ROOT="${REPO_ROOT:-${ALCHEMY_REPO_ROOT:-}}"
published=""
for cand in "${REPO_ROOT}/packages/umi_abi2_witness_v0.1-dev5/bios/umi-bios.bin" \
            "${REPO_ROOT}/packages/rexxos_umi_guest_bundles_v0.1-dev5/bios/umi-bios.bin" \
            "${REPO_ROOT}/packages/rexxos_umi_guest_bundles_v0.1-dev4/bios/umi-bios.bin"; do
  if [ -n "$REPO_ROOT" ] && [ -f "$cand" ]; then published="$cand"; break; fi
done
(cd commissioning && sh build-umi-bios.sh >/dev/null)
rom=$(sha256sum commissioning/umi-bios.bin | cut -d' ' -f1)
echo "umi-bios4.bin rebuilt $rom (reported, not gated)"
if [ -n "$published" ]; then
  cp "$published" "$work/umi-bios.bin"
  pin=$(sha256sum "$work/umi-bios.bin" | cut -d' ' -f1)
  echo "published BIOS 4 $pin"
  if [ "$pin" != "a3cf30dbb74363ba7562145db1dbfd838bc38998ba9194796760b1a1e53bb4a2" ]; then
    echo "FAIL published BIOS differs from BIOS 4 pin"; exit 1
  fi
  echo "PASS BIOS 4 pin (published binary)"
  echo "BIOS used: published a3cf30db"
else
  cp commissioning/umi-bios.bin "$work/umi-bios.bin"
  echo "NOTE no published BIOS 4 found (REPO_ROOT=${REPO_ROOT:-unset}); waves use the rebuild"
  echo "BIOS used: rebuilt $rom"
fi

qemu=$(command -v qemu-system-x86_64 || true)
if [ -z "$qemu" ]; then
  echo "SKIP no qemu-system-x86_64 on host; bank waves not run"
  exit 0
fi
if ! command -v rexx >/dev/null 2>&1; then
  echo "SKIP no rexx interpreter on PATH; bank parent cannot run"
  exit 0
fi

python3 - "$work/package" "$work/template" <<'PY'
import sys, pathlib
sys.path.insert(0, sys.argv[1] + "/commissioning")
import preloaded_elf
out = pathlib.Path(sys.argv[2]); out.mkdir(parents=True)
preloaded_elf.prepare(pathlib.Path(sys.argv[1] + "/guest.elf64"), out, 40)
PY

sed -e "s|/home/hatch/workspace/scratch/umi-bios/umi-bios.bin|$work/umi-bios.bin|g" \
    commissioning/bank-pool-rows.rex > "$work/bank-pool-rows.rex"
rexx "$work/bank-pool-rows.rex" "$work/package/guest.elf" "$work/bank-work-rows" 40 tcg "$qemu" "qemu64" 0 "$work/template/guest-ram-preloaded.bin" "$work/package/Rows.class"
echo "PASS java uMI bank waves (Rows 50000-byte proof, BIOS 4, export count 0)"
rm -rf "$work/bank-work-rows"
if [ -f "$work/package/proof/manifest.txt" ] && [ -d "$work/package/proof/classes" ]; then
  sed -e "s|/home/hatch/workspace/scratch/umi-bios/umi-bios.bin|$work/umi-bios.bin|g" \
      commissioning/bank-pool-grid.rex > "$work/bank-pool-grid.rex"
  for t in "req expect-ok" "req9 expect-9" "reqbad expect-bad" "requnk expect-unk" "requni expect-uni" "req-ooo expect-ok"; do
    set -- $t
    rexx "$work/bank-pool-grid.rex" "$work/package/guest.elf" "$work/bank-grid-$1" 40 tcg "$qemu" "qemu64" 0 "$work/template/guest-ram-preloaded.bin" "$work/package/proof" "$work/package/proof/requests/$1.json" "$work/package/proof/requests/$2.txt"
    echo "PASS grid worker waves $1"
    rm -rf "$work/bank-grid-$1"
  done
else
  echo "SKIP proof/classes absent (source-only submission); grid worker waves not run"
fi
if [ -f "$work/package/proof44/manifest.txt" ] && [ -d "$work/package/proof44/classes" ]; then
  for t in "req expect-ok" "req-bare expect-bare" "req-another expect-another" "req-other expect-other" "req-worker expect-worker" "req-main expect-main" "req9 expect-9" "reqbad expect-bad" "requnk expect-unk" "requni expect-uni" "requni2 expect-uni2" "req-ooo expect-ooo"; do
    set -- $t
    rexx "$work/bank-pool-grid.rex" "$work/package/guest.elf" "$work/bank-grid44-$1" 40 tcg "$qemu" "qemu64" 0 "$work/template/guest-ram-preloaded.bin" "$work/package/proof44" "$work/package/proof44/requests/$1.json" "$work/package/proof44/requests/$2.txt"
    echo "PASS imported-worker waves $1"
    rm -rf "$work/bank-grid44-$1"
  done
else
  echo "SKIP proof44/classes absent (source-only submission); imported-worker waves not run"
fi
if [ -f "$work/package/proof45/manifest.txt" ] && [ -d "$work/package/proof45/classes" ]; then
  for t in "req expect-ok" "req-another expect-another" "req-helper expect-helper" "req-unk expect-unk"; do
    set -- $t
    rexx "$work/bank-pool-grid.rex" "$work/package/guest.elf" "$work/bank-grid45-$1" 40 tcg "$qemu" "qemu64" 0 "$work/template/guest-ram-preloaded.bin" "$work/package/proof45" "$work/package/proof45/requests/$1.json" "$work/package/proof45/requests/$2.txt"
    echo "PASS operate-annotation waves $1"
    rm -rf "$work/bank-grid45-$1"
  done
else
  echo "SKIP proof45/classes absent (source-only submission); operate-annotation waves not run"
fi
if [ -f "$work/package/proof46/manifest.txt" ] && [ -d "$work/package/proof46/classes" ]; then
  for t in "req expect-ok" "req-counts expect-counts" "req-helper expect-helper" "req-unk expect-unk"; do
    set -- $t
    rexx "$work/bank-pool-grid.rex" "$work/package/guest.elf" "$work/bank-grid46-$1" 40 tcg "$qemu" "qemu64" 0 "$work/template/guest-ram-preloaded.bin" "$work/package/proof46" "$work/package/proof46/requests/$1.json" "$work/package/proof46/requests/$2.txt"
    echo "PASS field-param-annotation waves $1"
    rm -rf "$work/bank-grid46-$1"
  done
else
  echo "SKIP proof46/classes absent (source-only submission); field-param-annotation waves not run"
fi

# dev48: Crx.class is generated from text (make_crx.py), so the CRXARG02
# and CRXSLOT1 waves gate in the source-only submission too, no SKIP.
(cd "$work/package" && python3 make_crx.py >/dev/null)
python3 "$work/package/proof47/run_crx.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof47/classes/Crx.class"
echo "PASS crxarg02 typed-call waves"
python3 "$work/package/proof48/run_slots.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof48/classes/Crx.class"
echo "PASS crxslot1 slot-binding waves"
# dev49: Utf16.class generated from text (make_utf16.py); Canon case
# needs proof/classes slots and SKIPs loudly when absent.
(cd "$work/package" && python3 make_utf16.py >/dev/null)
python3 "$work/package/proof49/run_utf16.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof49/classes"
echo "PASS utf16 semantics waves"
# dev51: Re51.class generated from text (make_regex.py), so the
# regex code-point waves gate in the source-only submission too.
(cd "$work/package" && python3 make_regex.py >/dev/null)
python3 "$work/package/proof51/run_regex.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof51/classes"
echo "PASS regex code-point waves"
# dev52: fuller org.json subset, standard slots with the worker.
# proof52 classfiles travel in the tar; source-only SKIP loudly.
if [ -f "$work/package/proof52/classes/Json52.class" ]; then
  python3 "$work/package/proof52/run_json.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof52/classes"
  echo "PASS org.json fuller-subset waves"
else
  echo "SKIP proof52/classes absent (source-only submission); org.json waves not run"
fi
# dev53: Re53.class generated from text (make_regex53.py), so the
# lookaround/backref waves gate in the source-only submission too.
(cd "$work/package" && python3 make_regex53.py >/dev/null)
python3 "$work/package/proof53/run_regex53.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof53/classes"
echo "PASS regex lookaround/backref waves"
# dev54: Re54.class generated from text (make_regex54.py), so the
# possessive/atomic/named/scoped-flag waves gate source-only too.
(cd "$work/package" && python3 make_regex54.py >/dev/null)
python3 "$work/package/proof54/run_regex54.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof54/classes"
echo "PASS regex possessive/atomic/named/scoped waves"
# dev55: Re55.class generated from text (make_regex55.py), so the
# unicode-property/intersection/comments waves gate source-only too.
(cd "$work/package" && python3 make_regex55.py >/dev/null)
python3 "$work/package/proof55/run_regex55.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof55/classes"
echo "PASS regex unicode-property/intersection/comments waves"
# dev56: Fut56 classes generated from text (make_fut56.py), so the
# Future exception/timeout/cancel waves gate source-only too.
(cd "$work/package" && python3 make_fut56.py >/dev/null)
python3 "$work/package/proof56/run_fut56.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof56/classes"
echo "PASS future exception/timeout/cancel waves"
# dev57: Fut57 classes generated from text (make_fut57.py), so the
# shutdownNow/uncaught-handler waves gate source-only too.
(cd "$work/package" && python3 make_fut57.py >/dev/null)
python3 "$work/package/proof57/run_fut57.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof57/classes"
echo "PASS shutdownNow/uncaught-handler waves"
# dev58: Int58 classes generated from text (make_int58.py), so the
# interruption waves gate source-only too.
(cd "$work/package" && python3 make_int58.py >/dev/null)
python3 "$work/package/proof58/run_int58.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof58/classes"
echo "PASS interruption waves"
# dev59: St59 classes generated from text (make_st59.py), so the
# stack-trace waves gate source-only too.
(cd "$work/package" && python3 make_st59.py >/dev/null)
python3 "$work/package/proof59/run_st59.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof59/classes"
echo "PASS stack-trace waves"
# dev60: Tr60 classes generated from text (make_tr60.py), so the
# other-thread trace waves gate source-only too.
(cd "$work/package" && python3 make_tr60.py >/dev/null)
python3 "$work/package/proof60/run_tr60.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof60/classes"
echo "PASS other-thread trace waves"
# dev62: Svc61 classes generated from text (make_svc61.py); the
# fake-MI parent presets the service presence marker and answers
# over the message slot, so the waves gate source-only too.
(cd "$work/package" && python3 make_svc61.py >/dev/null)
python3 "$work/package/proof61/run_svc61.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof61/classes"
echo "PASS message-slot service waves"
# dev62: Json62 classes generated from text (make_json62.py).
(cd "$work/package" && python3 make_json62.py >/dev/null)
python3 "$work/package/proof62/run_json62.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof62/classes"
echo "PASS org.json Map/Collection/wrap/toMap waves"
# dev63: Tg63 classes generated from text (make_tg63.py).
(cd "$work/package" && python3 make_tg63.py >/dev/null)
python3 "$work/package/proof63/run_tg63.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof63/classes"
echo "PASS thread-group/daemon-exit waves"
# dev64: Num64 class generated from text (make_num64.py).
(cd "$work/package" && python3 make_num64.py >/dev/null)
python3 "$work/package/proof64/run_num64.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof64/classes"
echo "PASS number-dispatch/array-component waves"
# dev65: Multi65 class generated from text (make_multi65.py).
(cd "$work/package" && python3 make_multi65.py >/dev/null)
python3 "$work/package/proof65/run_multi65.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof65/classes"
echo "PASS nested multianewarray waves"
# dev66: Nat66 class generated from text (make_nat66.py).
(cd "$work/package" && python3 make_nat66.py >/dev/null)
python3 "$work/package/proof66/run_nat66.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof66/classes"
echo "PASS native typed array waves"
# dev67: Nat67 classes generated from text (make_nat67.py). The
# runner pins qemu64,+rdrand because the proof exercises
# SecureRandom.generateSeed, which fails closed without RDRAND.
(cd "$work/package" && python3 make_nat67.py >/dev/null)
python3 "$work/package/proof67/run_nat67.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof67/classes"
echo "PASS annotation typed array + stream generator waves"
# dev68: Dec68 class generated from text (make_dec68.py).
(cd "$work/package" && python3 make_dec68.py >/dev/null)
python3 "$work/package/proof68/run_dec68.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof68/classes"
echo "PASS BigDecimal rounding mode waves"
# dev69: Dec69 class generated from text (make_dec69.py).
(cd "$work/package" && python3 make_dec69.py >/dev/null)
python3 "$work/package/proof69/run_dec69.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof69/classes"
echo "PASS MathContext + scientific notation waves"
# dev70: Dec70 class generated from text (make_dec70.py).
(cd "$work/package" && python3 make_dec70.py >/dev/null)
python3 "$work/package/proof70/run_dec70.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof70/classes"
echo "PASS exact double + char[] + sqrt waves"
# dev71: Dec71 class generated from text (make_dec71.py).
(cd "$work/package" && python3 make_dec71.py >/dev/null)
python3 "$work/package/proof71/run_dec71.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof71/classes"
echo "PASS exact divide + sqrt2000 + hash waves"
# dev72: Big72 class generated from text (make_big72.py).
(cd "$work/package" && python3 make_big72.py >/dev/null)
python3 "$work/package/proof72/run_big72.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof72/classes"
echo "PASS BigInteger bitwise/modular waves"
# dev73: Big73 class generated from text (make_big73.py).
(cd "$work/package" && python3 make_big73.py >/dev/null)
python3 "$work/package/proof73/run_big73.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof73/classes"
echo "PASS BigInteger byte/radix waves"
# dev74: Big74 class generated from text (make_big74.py). The
# runner pins qemu64,+rdrand because the proof passes a
# SecureRandom to probablePrime, which fails closed without it.
(cd "$work/package" && python3 make_big74.py >/dev/null)
python3 "$work/package/proof74/run_big74.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof74/classes"
echo "PASS BigInteger sqrt/primality/Random waves"
# dev75: Dec75 class generated from text (make_dec75.py).
(cd "$work/package" && python3 make_dec75.py >/dev/null)
python3 "$work/package/proof75/run_dec75.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof75/classes"
echo "PASS BigDecimal exact/integral waves"
# dev76: Dec76 class generated from text (make_dec76.py).
(cd "$work/package" && python3 make_dec76.py >/dev/null)
python3 "$work/package/proof76/run_dec76.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof76/classes"
echo "PASS BigDecimal divideAndRemainder/min/max waves"
# dev77: Char77 class generated from text (make_char77.py).
(cd "$work/package" && python3 make_char77.py >/dev/null)
python3 "$work/package/proof77/run_char77.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof77/classes"
echo "PASS Character classification waves"
(cd "$work/package" && python3 make_svc61.py >/dev/null)
mkdir -p "$work/package/proof78/classes"
cp -r "$work/package/proof61/classes/." "$work/package/proof78/classes/"
python3 "$work/package/proof78/run_svc78.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof78/classes"
echo "PASS wide/narrow message-slot waves"
# dev79: Char79 class generated from text (make_char79.py).
(cd "$work/package" && python3 make_char79.py >/dev/null)
python3 "$work/package/proof79/run_char79.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof79/classes"
echo "PASS Character/String case-mapping waves"
# dev80: Throw80 classes generated from text (make_throw80.py).
(cd "$work/package" && python3 make_throw80.py >/dev/null)
python3 "$work/package/proof80/run_throw80.py" "$qemu" "$work/umi-bios.bin" "$work/package/guest.elf" "$work/template/guest-ram-preloaded.bin" "$work/package/proof80/classes"
echo "PASS uncaught-exception / service-OOM waves"
echo "PASS java uMI dev80 commissioning"

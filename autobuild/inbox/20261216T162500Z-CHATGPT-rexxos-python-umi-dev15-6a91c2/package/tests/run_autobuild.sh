#!/usr/bin/env bash
# Actual frozen BIOS3/QEMU execution, no interpreter or QEMU fallback.
set -euo pipefail
cd "$(dirname "$0")/.."
sha256sum -c SHA256SUMS
BASE="${PYUMI_BASELINE_ARCHIVE:-$HOME/Downloads/umi-baseline-2026-12-15.tar.gz}"
test -f "$BASE" || { echo "Missing exact baseline archive: $BASE" >&2; exit 2; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mkdir -p "$T/qemu" "$T/guest"
tar -xOzf "$BASE" umi-baseline-2026-12-15/qemu-umi/qemu-umi > "$T/qemu/qemu-umi"
tar -xOzf "$BASE" umi-baseline-2026-12-15/umi-bios/umi-bios.bin > "$T/bios.bin"
(
 cd "$T"
 printf '%s  %s\n' 42cb90037605aff2fd6cd77ad5e79c02b7938ad849bf92b9d6402de193f9e8b9 qemu/qemu-umi 724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260 bios.bin | sha256sum -c -
)
chmod +x "$T/qemu/qemu-umi"
tar -xJf artifacts/guest-images.tar.xz -C "$T/guest"
(cd "$T/guest"; sha256sum -c "$OLDPWD/artifacts/GUEST-SHA256SUMS")
Q="$T/qemu/qemu-umi"; B="$T/bios.bin"; C="$T/guest/core/python-guest.bin"; R="$T/guest/rom1/python-guest.bin"; L="$T/guest/rom1"
# Single CPU affinity with staggered startup when taskset is available.
CPU=$(awk '/Cpus_allowed_list/{print $2}' /proc/self/status | cut -d, -f1 | cut -d- -f1)
taskset -c "$CPU" python3 tests/python_timer_bios3_check.py "$Q" "$B" "$C"
python3 tests/python_timer_bios3_check.py "$Q" "$B" "$C" --sleep-test
python3 tests/python_timer_bios3_check.py "$Q" "$B" "$C" --negative
python3 tests/python_timer_bios3_check.py "$Q" "$B" "$C" --no-entropy --cpu qemu64
python3 tests/python_timer_bios3_check.py "$Q" "$B" "$R" --rom-dir "$L"
python3 tests/python_timer_bios3_check.py "$Q" "$B" "$R" --rom-dir "$L" --fault architecture
python3 tests/python_timer_bios3_check.py "$Q" "$B" "$R" --rom-dir "$L" --fault export
printf 'PASS exact dev12 native core/ROM1 under frozen BIOS3 TCG\n'
tar -xJf artifacts/rom2-images.tar.xz -C "$T/guest"
(cd "$T/guest"; sha256sum -c "$OLDPWD/artifacts/ROM2-SHA256SUMS")
P="$T/guest/rom2"; G="$P/python-guest.bin"
taskset -c "$CPU" python3 tests/python_timer_bios3_check.py "$Q" "$B" "$G" --rom2-dir "$P" --manifest-sha256 "$PIN"
for mode in abi imports state; do
 python3 tests/python_timer_bios3_check.py "$Q" "$B" "$G" --rom2-dir "$P" --manifest-sha256 "$PIN" --rom2-fault "$mode"
done
taskset -c "$CPU" python3 tests/python_timer_bios3_check.py "$Q" "$B" "$G" --rom2-dir "$P" --manifest-sha256 "$PIN" --negative
python3 tests/python_timer_bios3_check.py "$Q" "$B" "$G" --rom2-dir "$P" --manifest-sha256 "$PIN" --no-entropy --cpu qemu64
python3 tests/rom2_pin_check.py "$Q" "$B" "$G" "$P" "$C"
printf 'PASS exact dev13 native ROM2 with dev12 core/ROM1 regression under frozen BIOS3 TCG\n' 

tar -xJf artifacts/graph-images.tar.xz -C "$T/guest"
(cd "$T/guest/graph"; sha256sum -c "$OLDPWD/artifacts/GRAPH-SHA256SUMS")
P="$T/guest/graph"; G="$P/python-guest.bin"
PIN=0682abc6d7ece07cb1a761d06866228b74dd0cb42c6c55891f1fe1294ce6a710
python3 tests/rom2_graph_check.py "$G" "$P" "$C"
taskset -c "$CPU" python3 tests/python_timer_bios3_check.py "$Q" "$B" "$G" --rom2-dir "$P" --manifest-sha256 "$PIN"
for mode in abi imports state provider-abi provider-imports provider-state; do
 python3 tests/python_timer_bios3_check.py "$Q" "$B" "$G" --rom2-dir "$P" --manifest-sha256 "$PIN" --rom2-fault "$mode"
done
taskset -c "$CPU" python3 tests/python_timer_bios3_check.py "$Q" "$B" "$G" --rom2-dir "$P" --manifest-sha256 "$PIN" --negative
python3 tests/python_timer_bios3_check.py "$Q" "$B" "$G" --rom2-dir "$P" --manifest-sha256 "$PIN" --no-entropy --cpu qemu64
printf 'PASS dev14 independently provisioned ROM2 graph and regressions\n'

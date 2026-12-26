#!/usr/bin/env bash
# Qualification of the exact supplied prebuilt native guest, not a source rebuild.
set -euo pipefail
export PYTHONDONTWRITEBYTECODE=1
cd "$(dirname "$0")/.."
sha256sum -c SHA256SUMS
BASE="${CREXX_UMI_BASELINE_ARCHIVE:-$HOME/Downloads/umi-baseline-2026-12-15.tar.gz}"
test -f "$BASE" || { echo "Missing exact frozen baseline archive: $BASE" >&2; exit 2; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
tar -xOzf "$BASE" umi-baseline-2026-12-15/qemu-umi/qemu-umi > "$T/qemu-umi"
tar -xOzf "$BASE" umi-baseline-2026-12-15/umi-bios/umi-bios.bin > "$T/bios.bin"
(
 cd "$T"
 printf '%s  %s\n' 42cb90037605aff2fd6cd77ad5e79c02b7938ad849bf92b9d6402de193f9e8b9 qemu-umi 724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260 bios.bin | sha256sum -c -
)
chmod +x "$T/qemu-umi"
test -z "$(nm -u artifacts/guest.elf)"
python3 tests/test_wire.py
python3 tests/test_strings_wire.py
python3 tests/test_slots_wire.py
python3 tests/test_grid_v2.py
python3 tests/test_stdio_v2.py
python3 -m unittest discover -s tests -p test_grid_wire.py
python3 qualify.py "$T/qemu-umi" "$T/bios.bin" artifacts/guest.bin --accel tcg
python3 qualify-slots.py "$T/qemu-umi" "$T/bios.bin" artifacts/guest.bin --accel tcg
python3 qualify-strings.py "$T/qemu-umi" "$T/bios.bin" artifacts/guest.bin --accel tcg
python3 qualify-legacy.py "$T/qemu-umi" "$T/bios.bin" artifacts/guest.bin --fixtures fixtures --accel tcg
python3 qualify-customerfile.py "$T/qemu-umi" "$T/bios.bin" artifacts/guest.bin
echo "PASS dev11 cREXX bank regression under frozen BIOS3 TCG (service handler integration not exercised)"

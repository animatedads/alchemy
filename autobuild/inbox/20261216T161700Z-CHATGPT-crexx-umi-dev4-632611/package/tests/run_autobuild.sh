#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
sha256sum -c SHA256SUMS
BASE="${CREXX_UMI_BASELINE_ARCHIVE:-$HOME/Downloads/umi-baseline-2026-12-15.tar.gz}"
test -f "$BASE" || { echo "Missing frozen baseline archive: $BASE" >&2; exit 2; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
tar -xOzf "$BASE" umi-baseline-2026-12-15/qemu-umi/qemu-umi > "$T/qemu"
tar -xOzf "$BASE" umi-baseline-2026-12-15/umi-bios/umi-bios.bin > "$T/bios"
(cd "$T"; printf '%s  %s\n' 42cb90037605aff2fd6cd77ad5e79c02b7938ad849bf92b9d6402de193f9e8b9 qemu 724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260 bios | sha256sum -c -)
chmod +x "$T/qemu"
test -z "$(nm -u artifacts/guest.elf)"
python3 -B tests/test_strings_wire.py
python3 -B qualify-strings.py "$T/qemu" "$T/bios" artifacts/guest.bin
python3 -B qualify.py "$T/qemu" "$T/bios" artifacts/guest.bin
python3 -B qualify-legacy.py "$T/qemu" "$T/bios" artifacts/guest.bin

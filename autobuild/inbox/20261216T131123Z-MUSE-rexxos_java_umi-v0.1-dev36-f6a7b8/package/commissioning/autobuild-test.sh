#!/bin/sh
# Java uMI dev36 Autobuild test (source-only package).
# 1. Rebuild the guest from source; check guest.elf sha256 matches the
#    recorded dev36 hash 581dbcd3...
# 2. Rebuild uMI BIOS 3 from commissioning/umi-bios.S; check ROM hash
#    724353a4...
# 3. Two waves of four guests through DOWN/UP banks (dev36 proof,
#    expect 628) using host qemu-system-x86_64 if present.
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
python3 make_dev36.py
built=$(sha256sum guest.elf | cut -d' ' -f1)
echo "guest.elf rebuilt $built"
if [ "$built" != "581dbcd3e1aef04f37c90e84a232ae4eadca383e7d52b77a118318b9a329c56d" ]; then
  echo "FAIL rebuilt guest differs from recorded dev36 guest.elf"
  exit 1
fi
echo "PASS guest rebuild matches recorded dev36 hash"

(cd commissioning && sh build-umi-bios.sh >/dev/null)
cp commissioning/umi-bios.bin "$work/umi-bios.bin"
rom=$(sha256sum "$work/umi-bios.bin" | cut -d' ' -f1)
echo "umi-bios.bin rebuilt $rom"
if [ "$rom" != "724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260" ]; then
  echo "FAIL rebuilt BIOS differs from BIOS 3"
  exit 1
fi
echo "PASS BIOS rebuild matches BIOS 3"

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
    commissioning/bank-pool-dev36.rex > "$work/bank-pool-dev36.rex"
rexx "$work/bank-pool-dev36.rex" "$work/package/guest.elf" "$work/bank-work-rdrand" 40 tcg "$qemu" "qemu64,+rdrand" 53 "$work/template/guest-ram-preloaded.bin" "$work/package/Dev36Main.class"
rm -rf "$work/bank-work-rdrand"
rexx "$work/bank-pool-dev36.rex" "$work/package/guest.elf" "$work/bank-work-nordrand" 40 tcg "$qemu" "qemu64,-rdrand" 58 "$work/template/guest-ram-preloaded.bin" "$work/package/Dev36Main.class"
echo "PASS java uMI bank waves (dev36 SecureRandom proof, both entropy paths)"

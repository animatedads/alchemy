#!/bin/sh
# Diagnostic only: prove what the chosen host toolchain wants from a guest.
# No dummy Linux stubs, no claim of exception execution. Run after make all.
set -eu
cd "$(dirname "$0")/.."
CXX=${CXX:-g++}
LD=${LD:-ld}
NM=${NM:-nm}
root=build/exception-inventory
mkdir -p "$root"
for lib in libsupc++.a libgcc_eh.a libgcc.a; do
  path=$($CXX -print-file-name="$lib")
  [ -f "$path" ] || { echo "BLOCKED: missing $lib" >&2; exit 77; }
  printf '%s %s\n' "$lib" "$path"
  sha256sum "$path"
done >"$root/toolchain.txt"
$CXX -dumpfullversion >>"$root/toolchain.txt"
$CXX -m64 -O2 -ffreestanding -fno-pie -fno-pic -mno-red-zone -c tests/exception_probe.cpp -o "$root/probe.o"
$NM -uC "$root/probe.o" >"$root/probe-undefined.txt"
# The normal guest is linked without exception tables. This diagnostic link
# retains them, but never publishes or boots the result.
sed 's/\*(.eh_frame\*) //g' src/link.ld >"$root/probe.ld"
rc=0
$LD -m elf_x86_64 -T "$root/probe.ld" -o "$root/probe.elf" \
  build/boot.o build/kernel.o build/heap.o build/cxx_heap.o build/memory-port.o \
  build/c_runtime.o build/c_runtime_selftest.o build/runtime.o build/image.o build/image_blob.o \
  build/activity.o build/fp_selftest.o build/cxx_guard.o build/guard_selftest.o build/clock.o build/switch.o build/platform.o build/platform-selftest.o \
  build/sysactivity.o build/activity-selftest.o "$root/probe.o" \
  --start-group "$($CXX -print-file-name=libsupc++.a)" "$($CXX -print-file-name=libgcc_eh.a)" "$($CXX -print-libgcc-file-name)" --end-group \
  >"$root/link.log" 2>&1 || rc=$?
printf 'DIAGNOSTIC link status %s (not native exception qualification)\n' "$rc"
cat "$root/toolchain.txt"
cat "$root/probe-undefined.txt"
cat "$root/link.log"
if [ "$rc" -ne 0 ]; then
  echo 'BLOCKED: selected host C++ ABI library needs further native porting'
  exit 1
fi
# A successful link is not enough: the guest does not run the probe.
echo 'LINK ONLY: no execution; inspect ABI, TLS, unwinding and CPU state before guest integration'

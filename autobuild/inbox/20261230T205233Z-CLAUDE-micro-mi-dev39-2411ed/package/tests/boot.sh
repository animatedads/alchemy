#!/bin/sh
set -eu
if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
    echo 'BLOCKED: qemu-system-x86_64 unavailable' >&2; exit 77
fi
log=${UMI_BOOT_LOG:-build/boot.log}
rc=0
timeout 10s qemu-system-x86_64 -machine pc -cpu qemu64 -m 32M -smp 1 -kernel "${UMI_BOOT_ELF:-build/umi.elf}" -nic none -display none -serial stdio -monitor none -no-reboot -no-shutdown >"$log" 2>&1 || rc=$?
cat "$log"
[ "$rc" -eq 124 ]
grep -q 'UMI BOOT PASS x86_64' "$log"
grep -q 'UMI CTOR PASS' "$log"
grep -q 'UMI HEAP PASS 2MiB' "$log"
grep -q 'UMI CXX HEAP PASS' "$log"
grep -q 'UMI MEMORY PORT PASS RESULT SEGMENT' "$log"
grep -q 'UMI C ABI PASS ALLOC STRING EXTENDED' "$log"
grep -q 'UMI IMAGE PASS SOURCE ONLY' "$log"
grep -q 'UMI SAVED IMAGE PASS FRAMING ONLY' "$log"
grep -q 'UMI ACTIVITY PASS COOPERATIVE ONLY' "$log"
grep -q 'UMI FP PASS X87 SSE2' "$log"
grep -q 'UMI CXX GUARD PASS' "$log"
grep -q 'UMI TIMED WAIT PASS PIT/TSC' "$log"
grep -q 'UMI PLATFORM PASS THREAD EVENT MUTEX' "$log"
grep -q 'UMI SYSACTIVITY PASS NATIVE DESCRIPTOR' "$log"
if [ "${UMI_EXPECT_EH:-0}" = 1 ]; then
    grep -q 'UMI EH PASS GCC STATIC RUNTIME' "$log"
    grep -q 'UMI STL UTF8 PASS GCC CONTAINERS UPSTREAM UTF8PROC' "$log"
fi
grep -q 'UMI MAILBOX PASS LOAD RUN FIXTURE ONLY' "$log"
grep -q 'INTERPRETER NOT LINKED; MI NOT REGISTERED' "$log"
echo 'PASS native bootstrap, heap, source, activities, timed waits and platform adapters (not ooRexx or MI)'

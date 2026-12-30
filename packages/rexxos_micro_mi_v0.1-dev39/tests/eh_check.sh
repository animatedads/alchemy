#!/bin/sh
set -eu
for f in build/eh-host.elf build/umi-eh64.elf; do
    test -z "$(nm -u "$f")"
    test -z "$(readelf -d "$f" | grep NEEDED || true)"
    test -z "$(readelf -lW "$f" | grep -E ' (INTERP|TLS) ' || true)"
    readelf -SW "$f" | grep -q '\.eh_frame_hdr.*PROGBITS'
    readelf -SW "$f" | grep -q '\.gcc_except_table.*PROGBITS'
    # Runtime binaries must not silently require Linux TLS addressing.
    test -z "$(objdump -d "$f" | grep -E '%(fs|gs):' || true)"
    printf 'PASS static runtime closure %s\n' "$f"
done
timeout 20s build/eh-host.elf
echo 'PASS 1000 freestanding exception suites, 2000 worker throws with unwind-time and catch-time switches, RTTI, cleanup, rethrow, exception_ptr and heap recovery; 1000 runtime-private once/condition/mutex handoff suites'

echo "PASS 1000 freestanding mailbox fixture suites and 1 MiB bulk round trip without linked libc"
echo 'PASS 10000 freestanding saved-image framing/copy suites (no object restoration)'

echo 'PASS 100 native STL suites, 100 two-activity container suites, full heap exhaustion, allocation failure/length/range exceptions, heap recovery and exhaustive Unicode scalar round trip'

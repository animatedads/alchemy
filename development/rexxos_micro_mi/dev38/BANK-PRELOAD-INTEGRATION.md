# Native bank transport + cold preloaded ELF integration
Architecture: Tom Dyer. Implementation: ChatGPT.
Candidate 2026-12-15. No Autobuilder acceptance or production ABI2 claim.

## Build once, execute jobs in ooRexx
From this directory, with the published dev37 package tree (not original ZIP):
```sh
sh bank-host-check.sh
python3 prepare-bank-guest.py "$DEV37" --heap 16 --ram 40
```
Optional --scratch /absolute/private/scratch uses a disk-backed directory when
tmpfs is too small. Retain the printed BUNDLE directory. It contains guest.elf,
guest.elf64, preload-jump.elf, guest-ram-preloaded.bin, bank-profile.txt and
bank-artifacts.sha256. Original ELF and cold backing are from the same bank
build; do not mix with the serial profiling guest. Hash manifest checks are
integrity checks, not signed authority. The parent must pin accepted hashes
from its trusted package source in production. Build one separate template per
parent MI and exact residency label. No sharing of writable job banks.

Run two waves of four genuine ooRexx jobs:
```sh
rexx bank-pool-test.rex "$BUNDLE/guest.elf" /absolute/new/bank-anon 40 kvm qemu-system-x86_64 anonymous
rexx bank-pool-test.rex "$BUNDLE/guest.elf" /absolute/new/bank-preload 40 kvm qemu-system-x86_64 preloaded
```
Repeat separately with tcg; to use reduced QEMU, supply its absolute path as
fifth argument and absolute firmware directory as seventh. Paths must be
simple ASCII without spaces. Directories must not exist. No silent fallback.
The revised driver requires the revised bank entry (completion-hold support).
All request/response handling is ooRexx; no runtime Python. Host shell handles
process launching, sparse-file provisioning, hash verification and smaps
evidence, not executing job source or passing job frames.

## Commissioning transport
Previous UMIBNK01/UMIBRD01/UMIWIRE1 wire fields are retained. DOWN+24 u64
flag 0 preserves immediate exit for Claude's emulator transport; flag 1
enables the completed hold. Remaining boot descriptor reserved bytes zero.
DOWN+0x5000 u64 acknowledgement initially zero, set to invocation only
after completion publication in UP and PSS sampling. Wrong acknowledgement
refused. This offset is a commissioning extension, not production ABI2.
Guest waits without writing output after publishing completion. Parent treats
completion publication as a hint only, captures maps, acknowledges, then
validates result/log/exports from UP after exact child exit. Timeout bounds
remaining child lifetime; not a production cancellation implementation.
Parent writes DOWN and reads back before publication; guest sees DOWN as ROM.
UP is read-only to parent. Stream publication is target-qualified by test,
not a general native release-atomic API. Full parser belongs to UmiNativeHost.

The two 16 MiB banks are sparse, separate files per generation. No eager
32 MiB zero write per worker. Main preloaded backing is share=off,
readonly=on,rom=off. DOWN is share=on,readonly=on,rom=on at 4 GiB;
UP is share=on at 4 GiB+16 MiB. No physical network, no serial job data.
One invocation per boot. No reset/reuse of retired banks.

## Evidence and qualification
Local freestanding compile of exact bank-entry.cpp Git blob
ae6128e7c12b2a66c9cdedb59fd0053653a85f45 passed -Wall -Wextra -Werror;
only undefined symbol eh_host_main (expected).
Hosted transport simulation (substituted only debug exit with _exit, synthetic
49-byte request/64-byte reply runner, two mmap banks, child DOWN read-only,
parent UP read-only) PASS 7/7:
legacy immediate exit, exact acknowledgement, wrong acknowledgement,
wrong generation, trailing request, invalid hold flag, prepublished ack.
Reproduction bank-host-check.sh. Not native interpreter, QEMU, KVM, or ooRexx
driver execution. No real RAM mapping permission or residency claim from host
fixture.

Host gates: build bundle and run both modes, explicit KVM and TCG; 8/8 results
each, exact output abcXYZ/uvwDEF, QEMU exit 33, fresh generations, template
digest unchanged; record actual addresses and permissions, full per-child
waiting/completed-held smaps and aggregate PSS. The sampling is sequential,
not a dispatch peak or total system memory budget; parent and kernel overhead
excluded. Compare bank-inclusive results against serial-only prior evidence.
Measure CPU separately: wait/hold currently polls rather than blocking.
No accepted bank ELF/hash published yet; build-time artifact pin and
Autobuilder receipt outstanding. Claude may build from candidate to qualify
his backend, with flag zero, and must record exact guest digest.

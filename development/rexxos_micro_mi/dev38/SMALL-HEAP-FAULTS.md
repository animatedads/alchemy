# Small heap diagnostic follow-up, 2026-12-15
Architecture Tom Dyer. Implementation ChatGPT. Host evidence supplied by Architect.
At fixed 40 MiB guest RAM, 4 and 8 MiB arena variants both reached WAITING,
then QEMU exited 0 without a response. QEMU interrupt/reset logs show two reset
snapshots per guest but no identifying exception record. Evidence:
- 4 MiB: /tmp/umi-pool-zf_om8xj/build/mi-pool
- 8 MiB: /tmp/umi-pool-_y4p9k85/build/mi-pool
- 16 MiB control: previous 8/8 PASS at 40 MiB.
This rules out insufficient configured RAM as the sole explanation. It does not
prove OOM, triple fault, or a specific instruction. The two reset snapshots alone
are not a fault diagnosis.

New opt-in --fault-probe builds a separate serial commissioning ELF, installs
diagnostic IDT gates before READY, and reports the vector, error, RIP and CR2
(CR2 meaningful for page faults only). Uses debugcon port 0xe9, separate from
job wire; guest-side stage/heap-free and termination records likewise use that
channel. Reports selected exceptions only; current stack must be usable, no
IST, no production fault recovery. Does not instrument each allocation and
heap.available() is not a high-water or largest-free-block measurement.
Do not infer OOM merely from #UD; resolve fault address in exact ELF.

From the dev38 directory, with the accepted dev37 tree:
```sh
for h in 16 8 4; do
    python3 mi-pool-test.py "$DEV37" --accel kvm --heap "$h" --ram 40 --diagnostic-exit --trace-faults --fault-probe
    printf 'heap=%s exit=%s\n' "$h" "$?"
done
```
First require 16/40 control 8/8; if it regresses, diagnose probe itself first.
Inspect wave*-umi*.guest-fault.log for last stage and fault line. Resolve RIP
using addr2line -f -C -e guest.elf64 0xADDRESS and disassembly of the corresponding
function. QEMU debug exit for exception vector v is 97+2*v; these are not job
result codes. If no fault record, compare explicit TCG and inspect final stage.
If needed, the next experiment is a separately rebuilt allocator with a
nonallocating failure/high-water sink; don't assume ld --wrap catches calls
inside the already combined archive. Do not modify accepted dev37 in place.
No new execution qualification or Autobuilder acceptance yet.

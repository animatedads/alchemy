# Real native interpreter over directional banks (candidate)
Architecture Tom Dyer; native adapter and Rexx commissioning driver ChatGPT.
Reuses Claude's QEMU 8.2.2 pc-dimm witness 10/10 (REQ-00011621),
accepted GPAs REQ-00011627. Not production ABI2; commissioning wrapper only.
Existing ABI2 text envelope and service registry remain unchanged.

Build a native guest ELF once (existing host build harness, not execution):
```sh
python3 mi-pool-test.py "$DEV37" --heap 64 --bank-build --build-only
```
The printed private evidence directory contains build/mi-pool/guest.elf.
Run the actual pool driver in ooRexx:
```sh
rexx bank-pool-test.rex /absolute/path/to/guest.elf /absolute/new/evidence-dir 96 kvm
```
Repeat with --heap 4 and guest RAM 32 only as an experimental class.
Optional fifth argument is exact QEMU executable path. Paths restricted to
simple ASCII names; work directory must be new. Host shell only handles private
directory creation and bounded QEMU lifecycle, not submission or retrieval.
Each wave boots four guests, waits for readiness in UP, submits all four native
frames in DOWN, then collects all results from UP after the exact child exits.
No serial job data, no stdout result framing, no NIC, no host Rexx execution
of submitted program. Parent reads UP via read-only streams; QEMU opens DOWN
readonly=on,rom=on,share=on; UP share=on. Bank files remain private per generation.
Timeout wrapper bounds remaining child lifetime after failure; no production
immediate cancellation/fencing implementation. UTC anchor 0 is a fixture only.

Layout uses the agreed 16 MiB banks, run header +0x1000, envelope +0x2000,
bulk +0x200000 (8 MiB). Commissioning boot magic UMIBNK01, u64 gen at 8,
u64 bank bytes at 16, reserved zero through 63. UP readiness UMIBRD01, gen
at 8, u64 publication at 16. Run envelope 16 bytes: UMIWIRE1, u32 framed bytes,
u32 zero; bulk contains dev37 UMIIN001 request including final a5 or UMIOUT01
response. Header seq/gen/inv/len=16, reserved zero, sequence last. This is
explicitly not the agreed ABI2 text envelope; no service operations, no production
negotiation. Overall frame limit 8 MiB including metadata. Boot mapping adds
only 32 MiB at 4 GiB; launch must use the exact qualified pc-dimm addresses.
Rexx stream writes/close publish through host page cache, not a general proven
native atomic publication API. Qualify visibility and publication on each target.
Parent validates known fixture identities, exact result/log/export bytes and exit
33 after QEMU writer exit, not a general purpose untrusted result parser.
The debug-exit device is required; check MuSE's cut-down QEMU supports it.

Qualification still required: build, ooRexx syntax/run, both waves 8/8,
actual pc-dimm addresses/permissions on chosen QEMU, explicit KVM and TCG,
negative/replay/fault cases, timing and full bank-inclusive memory profiling.
No production ABI2 or Autobuilder acceptance claimed.

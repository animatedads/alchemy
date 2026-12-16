# CPython dev11 — external ROM1 commissioning
Architecture Tom Dyer; Python adapter and qualification ChatGPT. Common ROM1 validator and fixture sources: existing RexxOS dev37 implementation (ChatGPT); common parent Claude; BIOS3/QEMU and parking diagnosis Muse.

## Contract and limits
This is the first actual CPython call through an externally provisioned ROM1 native library. The dev37 RomLibraries.cpp, RomLibraries.hpp, StaticLibraries.hpp, linker script and both fixture source files are Git-blob pinned verbatim in estate/dev37/rom1 (animatedads/alchemy main, packages/rexxos_micro_mi_v0.1-dev37). The Python-specific bind_libraries implementation accepts only the exact two compile-time name/export tables. It is not a replacement ELF validator or production parent. ROM1 admits stateless closed PIC libraries and explicit caller-owned state; it cannot load general CPython binary extensions with C API imports or mutable globals. The dev37 source validator is unchanged. The guest is trusted to enforce its typed calls, not a sandbox against privileged or hostile native code.

The parent fixture selects the fixed ROM1 artifacts by SHA-256 from a trusted package manifest, verifies the exact original ELF bytes, pads to 2 MiB and maps separate readonly/rom pc-dimms before boot. It verifies backing/template digests after the jobs. A parent scheduling and registry policy must provide authenticated manifests, explicit residency and immutable mapping identities for production; the fixture is local and has no such authority system. Guest checks structure and required exports, not authenticity. These are fixed commissioning address choices, not a new common wire standard or general QEMU address discovery:

| Mapping | Guest physical address | bytes | policy |
|---|---|---|---|
| DOWN | 0x100000000 | 16 MiB | R/NX |
| UP | 0x101000000 | 16 MiB | RW/NX |
| elf/math-a.so | 0x102000000 | 2 MiB | R/NX, validated executable pages R/X |
| elf/math-b.so | 0x102200000 | 2 MiB | R/NX, validated executable pages R/X |

Boot initially maps the ROMs R/NX, with EFER.NXE and CR0.WP set. After both libraries pass the existing common structural admission/binding, the guest replaces the two large page entries with private 4 KiB page tables containing read-only pages, NX except the admitted RX-page ranges. Reload CR3. No code relocations or copying into writable RAM. Page-level permissions are implemented, but direct hostile write/execute page-fault probes and QMP mapping introspection remain unqualified. The rest of the guest address map is not a complete W^X sandbox.

The builtin typed Python adapter `_umi_rom1` is registered before interpreter initialization; it cannot accept pointers or pathnames. Its code is linked into the interpreter; the implementations of the three operations are in the external closed ROM1 files, not in the guest core. Source uses:
    import _umi_rom1 as roman
    roman.sum(7, 8)
    roman.product(7, 8)
    roman.accumulate(10, [1, 2, 3])
    roman.catalogue()
Unsigned LP64 values are checked; arithmetic result is modulo 2**64; accumulator lives in caller-private stack state, and iteration is bounded to 65536 elements per call. The module cannot open arbitrary ELF or expose other exports (the upstream console callbacks are present in the fixture library but not registered). No changes to UMIIN001 or UMIOUT01. Kind 4 remains refused rather than silently treating a job-provided path or byte sequence as code. Library log slots, general library catalogue negotiation, ROM2 compiled dependency closure, actual PyInit extension relocation/registration, Python package imports from external libraries and shared parent integration are subsequent gates.

## Lifecycle test fixture
Use the witnessed Muse sequence: stagger launch until READY, stop the owned QEMU process, confirm every Linux thread is stopped, publish DOWN only while parked, resume to execute, park after published UP before inspecting it, ACK and resume for finalization. SIGSTOP/SIGCONT is an independent test-fixture implementation, not a production parent or QMP contract. The fixture kills/reaps any remaining QEMU on failure, with bounded waits. The core 5% clock calibration rule is unchanged. The per-wave 250 ms CPU-tick witness measures no additional ticks while parked. QEMU remains allocated while parked; this does not claim zero memory consumption. A guest HLT design would require a proper wake mechanism.

For negative shape tests, the fixture deliberately corrupts only its own generated test backing after validating the original library pins, to exercise the guest validator rather than the parent hash fence. The normal path never performs these mutations. A separate prelaunch digest-tamper test refuses before spawning any guest. Do not use deliberate fault injection in production.

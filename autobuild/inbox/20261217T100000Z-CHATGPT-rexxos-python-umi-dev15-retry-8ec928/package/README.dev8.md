# RexxOS Python µMI v0.1-dev8 — real cold lifecycle and frozen bank execution
Architecture: Tom Dyer. Python personality and bank adapter: ChatGPT. BIOS 3/QEMU: Muse. Maintained parent backend: Claude. 15 December 2026.

## What changed
The previously unresolved pyumi_native_start and pyumi_native_stop functions are now implemented with genuine CPython configuration, allocator, frozen import, compilation and finalization APIs. The same source is designed for the native target with its source-built Python.h; this increment qualifies the lifecycle with the installed exact CPython 3.13.5 shared core on Linux only. It does not claim the core is freestanding or booted under QEMU.

The C startup owns a 16 MiB private allocator arena, initializes an isolated UTF-8 interpreter without ambient module search paths or service-specific shell/stdio transport, admits the frozen resource table, compiles the bootstrap into a dedicated module, and returns its retained run_frame callable. The existing BIOS3 entry and bank adapter consume that callable. The entire generation is retired after one invocation; no interpreter reset/reuse claim. Real CPython finalization and the arena invariant are checked before success. The Linux-hosted core still initializes its own operating-system-backed stdio/internal services; the native platform must supply corresponding real services. Host shell/file I/O is solely in test fixture.

## Exact inputs
Pinned upstream v3.13.5 public configuration/allocator/frozen layout headers and license were retrieved from python/cpython using Git blob IDs in third_party/cpython-3.13.5/GIT-BLOBS.txt. The host-only ABI witness uses those unchanged declarations, requires the pinned release/GIL-enabled/non-debug/no-stats LP64 profile and verifies exact installed shared/executable hashes. It does not use 3.12 full struct layouts or masquerade as Python.h. The actual native compile target requires full configured CPython 3.13.5 headers and refuses their absence.

The installed distro XML ElementPath.py differed from dev3. We recovered the exact official v3.13.5 resource (source SHA256 ae8a80a8b51567b4f0965481682705e70c73dd6bfa145283f630d6833f1b4975); its marshal output and all 45 other entries now match the dev3 frozen manifest byte-for-byte. Exact frozen catalogue: 46 resources, 834099 bytes of bytecode payload. Host module path is empty; required XML extensions are genuine built-ins in this installed core. The host core has additional built-ins compared with the reduced dev3 archive; no new static reduced-core qualification is implied.

## Evidence
- Cold lifecycle/bank test groups 7/7, including 8/8 additional novel source jobs in two four-process waves; each starts and finalizes a new genuine host interpreter, no repeated startup in a process.
- Actual frozen JSON, struct, re, traceback, encodings and ElementTree imports; XML including UTF-16 and binary slot/log/output; exception rollback; missing terminator/unknown kind refusal with clean finalization; exact identity and ACK; bounded log truncation.
- Real 64 MiB allocation attempt against a 16 MiB allocator: caught MemoryError and returned "bounded", allocator recorded one refusal and final invariant passed.
- Peak arena allocation payload approximately 4.09 MiB in the exercised jobs. This is allocator payload, not full host or future guest PSS. CPython retains approximately 0.29–0.34 MiB live arena allocation after finalization in these tests; arena invariants pass, but no zero-leak or reusable process claim. Retire generation.
- Previous C bank adapter 12/12 host test groups pass. Dev7 QEMU diagnostic evidence is preserved (not rerun here); these are not Python VM jobs.
- Freestanding-compiled *layout witness* links lifecycle, entry, bank and arena into one relocatable object, byte-identical on clean rebuild. Previously missing startup/stop are defined; exactly 21 unresolved public CPython calls/data entries, no Linux system/stdio imports at the bridge boundary. The witness uses the exact host-layout declarations and is not a final native source-built guest.

## Reproduce
    sha256sum -c SHA256SUMS
    make startup-host-check bank-adapter-check lifecycle-layout-witness
    cmp build/lifecycle-layout-witness.o commissioning/lifecycle-layout-witness.o

Exact host library/executable identity is checked by test. Source-built startup compile target (requires real native config and full headers, no fallback):
    make startup-native-object CPY_NATIVE_INCLUDE=/verified/CPython/Include CPY_NATIVE_CONFIG=/verified/native-config

See evidence/dev8/ for logs and source gate refusal. The source archive is still missing; only selected original upstream declarations and one Python module were retrieved, not a full interpreter source tree.

## Hard dependency for next step
Obtain official Python-3.13.5.tar.xz from https://www.python.org/downloads/release/python-3135/ (verify release provenance/signature and compute SHA256) or an Architect-approved source baseline. Build the actual native interpreter object closure, include a real platform entropy/TLS/clock/stream/resource provider, use its matching config and source headers, link the core and boot under frozen BIOS3/QEMU. No native CPython QEMU run yet. Common parent API, KVM and Git/Autobuild remain outstanding; no parent fork created.

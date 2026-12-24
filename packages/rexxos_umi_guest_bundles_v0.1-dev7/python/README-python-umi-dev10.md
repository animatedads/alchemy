# RexxOS Python µMI v0.1-dev10 — first genuine native CPython jobs
Architecture: Tom Dyer. Python personality, native port and bank adapter: ChatGPT. BIOS3/QEMU: Muse. Maintained ooRexx native parent: Claude. 15 December 2026.

## Milestone

**Actual CPython 3.13.5, freestanding x86-64 under the frozen 8.2.2 QEMU and BIOS3, runs source sent in the standard DOWN bank.** There is no Linux guest, host interpreter substitution, dynamic loader, guest file-backed standard library, or host libc/libm linked into the ELF. Native libgcc compiler support is statically linked. Real CPython compiles the job source, executes it, produces UMIOUT01 and retains the job until the matching ACK. The complete guest links normally with no undefined symbols and no dynamic section.

CPython source supplied by the Architect: Python-3.13.5.tar.xz, SHA256 93e583f243454e6e9e4588ca2c2662206ad961659863277afcdb96801647d640 (Library libfile_02614b96e3b88191a491cf3bd0f3bc56). It is not duplicated in this delivery. The source pin, original licenses, configuration, build logs, frozen resource manifest and original musl math source are retained. 158 host-feature claims disabled; 46 source-derived frozen resources; selected built-ins include genuine source Expat and ElementTree. The native image is 6,160,472 bytes with a 16 MiB shared interpreter/C allocation arena. ELF text/data/BSS: 5,611,604 / 544,840 / 16,834,272 bytes. Preloaded 40 MiB template, DOWN read-only pc-dimm, UP shared. No alteration to the standard banks.

## Exact native execution receipt (TCG, explicit -cpu max, 1 vCPU)

| Wave | Job | Observed result |
|---|---|---|
| 1 | compile novel source, cube 11 | 1331 |
| 1 | frozen JSON, UTF-16 XML, built-in Expat/ElementTree origin | [78, "hello"] |
| 1 | native math sqrt/fma/sin | (9.0, 10.0, 0.0) |
| 1 | binary input/output slots (embedded NUL), captured print | 42; a NUL b c; JOB LOG |
| 2 | Python class, Counter(20).total() | 210 |
| 2 | sys.version_info | (3, 13, 5) |
| 2 | monotonic and UTC calendar | 1970 |
| 2 | exception after output write | status 1, ValueError: rollback, zero output exports |

Eight completed bank transactions: seven normal and one expected Python exception. All eight guests exited with debug-exit 33 after ACK and native interpreter finalization/arena integrity check. Template digest unchanged. Four simultaneous workers: total host-reported PSS 157.38/157.29 MiB waiting, 168.65/167.60 MiB ACK-held. These include QEMU process memory and are not guest heap statistics.

Four additional boots rejected incorrect generation, missing final marker, unbound external library input, and wrong ACK (exit 35); the wrong ACK case has already published its response, the others publish no response. Fifth additional boot refused no-entropy CPU qemu64 before READY (exit 49). The frozen QEMU emits a nonfatal missing kvmvapic.bin warning. KVM not available in this workspace.

Exact QEMU SHA256 42cb90037605aff2fd6cd77ad5e79c02b7938ad849bf92b9d6402de193f9e8b9; BIOS3 SHA256 724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260. Booted guest BIN SHA256 486b0a6b644266223ff86530ff98f217b459d538e5d1d8f6e8ff4947d339817d. The exact ELF-to-BIN reconstruction was compared byte for byte. See evidence/dev10/python-native-waves.log, python-native-refusals.log and python-native-entropy-refusal.log.

## Native runtime boundaries

- Native clock (PIT/TSC calibration, UTC RTC; approximate real-time, no migration/frequency-change qualification) and CPUID-gated RDRAND; no entropy fallback. The initial shorter calibration failed under scheduling; its evidence is retained, then replaced by robust longer samples. 26 QEMU component diagnostic boots over default and max CPU profiles, 16 diagnostic transactions / 10 refusal cases; not counted as Python jobs.
- The single activity pthread/semaphore adapter supports local synchronization, keys and timed waits, and refuses new threads/impossible blocking operations. No native thread creation, asynchronous OS signal service or host process management. Signal disposition/masks are guest-local synchronous compatibility operations, not a complete POSIX signal implementation; some flags and default behaviours are restricted. Local CPU accounting unavailable.
- C / C.UTF-8 Unicode converter passed a host differential sweep of 1,112,063 valid nonzero scalar values and 12 malformed sequences. Native calendar supplies UTC Gregorian conversions and a defined subset of strftime directives; locale/timezone database not present. Resource namespace is only virtual / and /umi-rom; no host filesystem, environment, device, network or process access. Console stream tokens and bounded BIOS debug output; Python job print/stdout/stderr use the existing private bank bootstrap capture. POSIX compatibility functions which refuse absent services are not qualifications of those services.
- Native math compiled directly from pinned musl v1.2.5 sources (original Git blob hashes and copyright included); 620,000 host reference comparisons, max observed 3 ULP, selected operations bit-exact in samples. This is not comprehensive floating point environment/errno conformance. Actual native math witnessed in QEMU. Earlier unresolved inventories 167 -> 115 -> 84 -> final GOT-only relocatable (normal linker resolves it), now zero final unresolved symbols.
- External libraries: kind 4 is intentionally refused until a proper pinned native provider loader and declared dependency closure exist. Linux .so or wheel native extensions are not loaded. No claim that stdlib or Python package support is general, that arbitrary hostile jobs are sandboxed, or that resource/time exhaustion is fully qualified. This is a native commissioning profile, not a general-purpose OS.

## Reproduce

    sha256sum -c SHA256SUMS
    make source-core-check CPY_SOURCE_ARCHIVE=/path/Python-3.13.5.tar.xz CPY_SOURCE_WORKDIR=/path/fresh-workdir
    make native-python-bios-check CPY_SOURCE_WORKDIR=/path/fresh-workdir QEMU=/path/qemu-umi BIOS=/path/umi-bios.bin

The first command checks exact package bytes. The source-core stage still includes the historical intermediate symbol inventory and deliberate intermediate link refusal; the second build stage actually produces the final native image, without bypassing missing symbols. For immediate replay, use commissioning/dev10/python-guest.bin as the guest argument in tests/python_bios3_check.py with the exact QEMU/BIOS above. The three test invocations accept default (max CPU), --negative, and --no-entropy --cpu qemu64. Build path metadata may change source archive bytes; no cross-workdir bit-identical CPython claim. The commissioning folder contains the built reduced source archives, final closure, ELF/BIN, source-derived frozen header, native libm and original licenses.

## Next gate

Common Claude-maintained UmiNativeHost multi-personality integration, KVM confirmation via Codex, explicit native platform configuration, broader resource/ABI and stress qualification, named source/library slots and dependency closure. This run was conducted using an independent test fixture, NOT a forked production ooRexx parent and NOT yet qualified using UmiNativeHost. Git/Autobuild remains outstanding. No claim of estate promotion beyond these receipts.

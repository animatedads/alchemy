# RexxOS Python µMI v0.1-dev13 — real offline-linked native CPython extension

Architecture Tom Dyer. Native Python and ROM2 commissioning ChatGPT. BIOS3/QEMU Muse; maintained parent Claude. 16 December 2026.

## Status
Dev12 Autobuild PASS (run 20261216T090552Z-c2eb3599321d-9eea6716, exact source commit 29484267bc915327b98d8742ac61cbe581dd5b4c); published tree packages/rexxos_python_umi_v0.1-dev12. Receipt copied into evidence/dev13. Dev13 adds a separate profile, not a replacement for the published core/ROM1 binaries. The existing UMIIN001/UMIOUT01 mailbox and lifecycle are untouched.

Dev13 demonstrates a real native Python extension `umi_counter` supplied separately from source-built CPython 3.13.5. It declares a genuine `PyModuleDef`, `PyInit_umi_counter` and C-API methods; it is not a Python wrapper around built-in functions or a host interpreter. The C dependency counter_dependency.a is independently compiled and statically closed into the external image; it has initialized mutable total=17 and zero-initialized BSS count. No extension or dependency function symbols are in the guest ELF. Exact source and build tools are included.

Five CPython imports are offline bound against the dedicated core ELF symbol table. The extension ELF has three fixed PT_LOAD segments (R/X, R, RW), zero unresolved names, no dynamic dependencies, no remaining relocations. The module uses CPython's inittab and its normal import protocol (origin "built-in" because it is registered before initialization); this does **not** mean the extension code is embedded in the guest. No host .so, Linux loader, host Python or syscall fallback.

| Bank | GPA | Capacity | Payload size | Intended guest policy |
|---|---:|---:|---:|---|
| Extension code, statically closed dependency | 0x102000000 | 2 MiB | 387 B | R/X after admission |
| Constants, profile header | 0x102200000 | 2 MiB | 258 B | R/NX |
| Initialized data, BSS zero tail | 0x103000000 | 2 MiB | 296 B initialized, 304 B used by ELF | private RW/NX |

Parent fixture validates exact core and segment SHA-256 from trusted pinned manifest, makes immutable padded backing files, maps code/constants readonly ROM and private CoW state over the read-only initialized image. Boot initially marks ROM code NX; the guest checks profile magic/version, fixed entry/data addresses, five exact linked CPython import addresses, private-state marker and page-table permission shape before enabling code execution. No job-controlled pointers or paths, and kind-4 bank input remains refused: this is boot provisioning, not job-provided native executable content. Exact core SHA256 f26427d835926403f4a74f1f6b7122913d026bed366cb80752e903e456e29fbf; extension ELF SHA256 44f7afea30aecb38aba3e8aeb3dae0149aea3d229ec23222a8a0e2e998f2e88e. Full segment pins in ROM2.json. See docs/ROM2-CPYTHON-DEV13.md.

## Qualification
Frozen QEMU 42cb90037605aff2fd6cd77ad5e79c02b7938ad849bf92b9d6402de193f9e8b9 and BIOS3 724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260, TCG, CPU max, Linux affinity to one host CPU:
- 9/9 ROM2 jobs in waves 4+4+1. Every generation sees fresh initialized and BSS state; repeated import preserves same module identity within the individual guest; 30,000 native operations; overflow/range checks; direct XML/JSON use; rollback drops output slot and next guest starts fresh. All guests exit 33 after ACK; immutable backing hashes unchanged. No host parking.
- 3/3 startup admission refusals (ABI, import address, state header), 4/4 malformed-bank/ACK refusals, 1/1 missing entropy refusal, 4/4 prelaunch refusal of wrong-core or wrong-segment pins.
- Extension and dependency independently recompiled twice; ELF, archive, all three segment images, manifest and import map byte-identical.
- Core/ROM1 regressions use the exact accepted dev12 BINs; dev13 profile uses same timer/transport, not a second production parent. All four-way ROM2 WAITING PSS ~158.7 MiB, ACK-held 169.1–170.4 MiB; WAITING ~6–8%, ACK-held ~5–7% CPU per process on the single-affinity run. Separate normal-affinity malformed-bank run incurred 25–31% per process; measurements depend on scheduling. No KVM here.

## Build
Use exact CPython 3.13.5 source archive and previous build instructions (README.dev9.md/README.dev10.md). Then:
```
port/link-dev13.sh FRESH_WORKDIR rom2
port/build-rom2.sh FRESH_WORKDIR
```
The external C compiler uses large code model because ROM is above 4 GiB; the offline binder refuses any import not in the explicit profile allowlist. For replay:
```
python3 tests/python_timer_bios3_check.py QEMU BIOS commissioning/dev13/rom2/python-guest.bin --rom2-dir commissioning/dev13/rom2
```
Previous core and ROM1 bootable images are in commissioning/dev12. The tests are commissioning fixtures, not a fork of Claude's maintained parent.

## Remaining boundaries
This is a fixed-address one-extension commissioning profile, not a general ROM2 ABI or a Linux wheel loader. The dependency is statically included in the external extension, not an independently mapped dynamic provider. KVM, direct CPU permission fault witnesses, TLS, cross-extension imports, relocation/multi-package registry, general manifest admission and managed UmiNativeHost ROM2 slot provisioning remain open. Only trusted prepared native code is contemplated; ROM2's layout is not a sandbox against malicious ring-0 code. New core binaries change the offline import pins and require re-link/re-qualification.

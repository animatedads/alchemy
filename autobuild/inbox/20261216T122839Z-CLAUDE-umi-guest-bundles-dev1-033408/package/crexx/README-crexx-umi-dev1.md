# RexxOS cREXX µMI — v0.1-dev1

**Architecture: Tom Dyer.** cREXX: Adrian Sutherland and contributors (MIT).
RexxOS guest adapter and commissioning: ChatGPT, 2026-12-16.
Status: **native integer RXBIN/bank commissioning candidate**, not a general cREXX release.

## What ran
The actual cREXX upstream `develop` tree was cloned from
https://github.com/adesutherland/CREXX at
`cdeee3f830c87912593ebd64722d1f5ca2a93895` (VERSION 1.0.0-beta.3).
No upstream changes. The single-threaded `rxlean` leaf (RXBIN 008) is the
runtime, not a reimplementation. The manual GCC build deliberately follows
the maintained leaf's source list and capability definitions, with the
upstream jump-table library added explicitly. 45 objects compiled in each
of the hosted and freestanding builds.

The first prelinked arithmetic fixture ran as a real guest under µMI BIOS 3.
The second, delivered as `artifacts/guest.elf` / `guest.bin`, accepted eight
different program images at runtime via the DOWN bank, used
`rxvml_load_module_buffer` and `rxvml_run`, destroyed the interpreter context,
and returned decimal integer results in the UP bank, with ACK before exit.
No Linux kernel/userland, NIC, host filesystem, process, dynamic plugin or
worker executor is provided. The parent owns placement, committed state,
timeouts, generations, data and retries.

## Evidence
- Hosted: 8/8 generated RXBIN 008 arithmetic witnesses match independent products.
- Native direct BIOS3 / QEMU TCG: 8/8 bank jobs, two waves of four; 4/4
  refusal controls (wrong generation, marker, format, ACK); template SHA-256 unchanged.
- Four concurrent guests, total PSS: wave 1 waiting 64.73 / ACK-held 66.58 MiB;
  wave 2 64.65 / 66.51 MiB. Approximately 16.2 / 16.7 MiB per guest.
  Includes QEMU/guest banks, excludes parent and kernel-only overhead.
  Comparison with other profiles is workload-dependent; these are tiny jobs.
  WAITING is before interpreter construction; ACK-held is after destruction.
  Neither measurement is a peak working-set measurement.
- ELF64 entry 0x400010; text 444441 B, data 236 B, BSS 8433572 B;
  8 MiB bounded interpreter arena, standard 40 MiB template.
  No unresolved symbols or dynamic dependencies.
- Host lacks /dev/kvm; KVM untested. The TCG harness is a commissioning
  witness, not a new maintained parent or estate-emulator acceptance.
- QEMU may print the expected absent kvmvapic.bin option-ROM warning.
- See qualification.log, elf-evidence.txt and SHA256SUMS.

## Bank contract and boundary

The existing 16 MiB DOWN (read-only ROM) and UP banks are mapped at 4 GiB
and 4 GiB + 16 MiB. The existing UMIBNK01/UMIBRD01/UMIWIRE1, UMIIN001
and UMIOUT01 envelopes and generation/invocation/ACK words are retained.
The **program field** contains RXBIN 008 bytes (cap 256 KiB); this is a
candidate language-specific interpretation of the field, not a claim
that current UmiNativeHost already recognizes it. The input argument and
logical slot counts must be zero for this first gate. A request is copied
to private memory. The parent must freeze the DOWN publication until
retirement. No persistent VM reuse: one generation/one submission.
Outputs are a decimal rendering of the int-sized `rxvml_run` program
return; a VM invocation failure produces a failure status and no result.
Complex typed return values, named task descriptors, argument slots,
logs and exports are not yet exposed. Native diagnostics go only to the
bounded local debug port. No acceptance of arbitrary unaudited RXBIN:
this is an integer-only commissioning profile. The host must admit
approved code and enforce a deadline. Malformed module handling beyond
the witnessed outer-format refusals is not yet qualified.

The reused dev12 generic runtime sources and dev37 estate formatter are
exact pinned dependency inputs, not forked projects. No glibc runtime is
linked. The additional compatibility layer implements integer/collection
helpers and rejects file operations. `strtod` deliberately aborts with a
diagnostic instead of fabricating float conversion; decimal/float
conversion and unsupported opcode/service behavior require dedicated
qualification before general use.

## Reproduce
Requires GCC/G++ 14 (tested Debian 13), binutils and Python 3 for build
and isolated qualification only. No host Python runs in the guest.

1. Clone the upstream tree: `git clone --branch develop https://github.com/adesutherland/CREXX.git`.
   Check out exact commit cdeee3f830c87912593ebd64722d1f5ca2a93895.
2. Extract the existing Library `rexxos_python_umi_v0.1-dev12.tar.gz`:
   SHA256 82dddc0ad254b8b4880f2a194bd1a31b2e6f29ea63b5cc676e644f1501edf6e5.
   Its own manifest is checked. The same baseline QEMU and BIOS are
   available in the user-supplied kit and frozen baseline archive.
3. `./build.sh /path/to/CREXX /path/to/rexxos_python_umi_v0.1-dev12 /path/to/build`
4. `./qualify.py /path/to/qemu-umi /path/to/umi-bios.bin artifacts/guest.bin`
   or use the rebuilt guest and `--fixtures /path/to/build/fixtures`.
   Add `--accel kvm` on a suitable KVM host. The test checks the exact frozen
   baseline digests. It generates its own temporary immutable template and
   temporary banks. It never changes the supplied guest or baseline.

The RXBIN fixtures are assembled with the **upstream RXBIN writer and
actual VM opcodes** (LOAD, IMULT, RET), not the rxc source compiler.
This isolates the VM and transport gate. rxc → rxas → rxlink and an
actual compiled cREXX source program remain the next qualification gate.

## Collaboration with Adrian
Keep TASK/DO PARALLEL coordination in the MI or its provider and execute a
single independent by-value task per guest. Reuse the existing
UmiNativeHost and estate emulator, rather than introduce a cREXX-specific
parent. Proposed next gate: compile an exposed typed procedure on the
MI; RXBIN program slot + named procedure + typed arguments/results;
invoke `rxvml_call_procedure_descriptor` without guest filesystem access.
Then compare CustomerFile 25-row partials and final 1,000-row result
against original ooRexx, deliberately lose one wave result and replay
the wave from MI state, alternate cREXX, ooRexx and NetRexx workers.
The language-neutral task contract must be agreed with the owners;
this dev1 bank witness does not claim to implement that protocol.

The delivered bank guest was produced by a fresh invocation of the included
build script and independently rerun against the rebuilt fixtures.
The original link ordering produced a different binary hash, retained in
initial-link-qualification.log; the canonical build-script output is the
delivered guest. All eight rebuilt RXBIN fixtures compare byte-for-byte
with the initial fixtures. The embedded-witness binaries are retained as
an earlier diagnostic, not the recommended run target.

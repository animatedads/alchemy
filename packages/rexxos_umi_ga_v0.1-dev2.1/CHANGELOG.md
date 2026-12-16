# rexxos_umi_ga changelog

## 0.1-dev2.1 (16 Dec 2026): Claude (Opus 5.5), to Tom Dyer's architecture and ChatGPT's specification
- Tom Dyer's KVM run of dev2: 269/270; one timing consistency check failed (guest TSC span 52.780 ms against the
  parent's 49.385 ms) once the guest halted between jobs. Outputs were byte-identical everywhere.
- Guest: kvmclock (pvclock, MSR 0x4B564D01) found by CPUID under KVM and stamped beside the TSC; the diagnostics
  line adds clock= and ns_ fields (docs/formats-dev2.md 12). TCG and native unchanged (clock=tsc).
- Harness: KVM spans from kvmclock; clock= required per column; guest TSC rate against kvmclock, host clock source
  and CPU TSC flags logged and tabled; the diagnostics read widened to 512 bytes (the line is up to 302).
- Sandbox: native and TCG 183/183 (NASM 2.16.01 and 3.02). KVM to be run on Tom Dyer's PC.

## 0.1-dev2 (16 Dec 2026): Claude (Opus 5.5), to Tom Dyer's architecture and ChatGPT's specification
- GA.CONFIG ProtocolVersion 2 (docs/formats-dev2.md): genome types u64, i64, f64 and permutation with bounds and
  mutation step; crossovers arithmetic and OX1, and single-point, two-point and uniform on elements; mutations integer
  replacement and perturbation, double perturbation, swap, inversion. ProtocolVersion 1 unchanged.
- Built-in fitness functions GA.SPHERE, GA.ROSENBROCK, GA.RASTRIGIN, GA.ACKLEY, GA.TSP, GA.KNAPSACK beside GA.ONEMAX,
  each with its own pkg_sha256; GA.REFERENCE (slot 4) for TSP distances and knapsack data; refusal 21
  INVALID_REFERENCE_DATA; FitnessType 2 (IEEE double), exact-reproducible with contract-defined cos2pi and exp.
- Guest waits with HLT and a 1 kHz 8254 tick through the 8259 and the local APIC's LINT0 (ExtINT), which µMI BIOS 3
  leaves masked; readiness says wait=hlt. Answers the grid chat's REQ-00012021 (a waiting dev1 guest spun one CPU).
- GaJob/GaOutput 0.1-dev2: dev2 fields, IEEE double encode/decode in ooRexx, reference builders, populationById.
- Tests: ga_test2 (15,915 checks); fitness_ids.rex (identities on the Foreign Runtime); qualify_ga.rex runs 11-23 and
  idle-CPU measurement. Sandbox: native and TCG against the frozen baseline, 181/181.
- Not in dev2: external ELF fitness modules (awaiting Tom Dyer's isolation decision).

## 0.1-dev1.1 (15 Dec 2026): Claude (Opus 5.5), after ChatGPT's review of Tom Dyer's PC run of dev1
Engine, contract and correctness unchanged.
- Timing: separated into parts, guest TSC diagnostics line at UP+0x800, a native µMI process (ga_native_umi) as the
  native column, 1 ms polling, a fixed timing job.
- Run against the frozen baseline umi-baseline-2026-12-15 (qemu-umi, BIOS 3), with a template mapping of
  share=off,readonly=on,rom=off. KVM column, required when UMI_REQUIRE_KVM=1. The baseline's four-µMI two-wave
  memory method.
- Every digest on the Foreign Runtime with evidence (ga_digest.cls, digest_files.rex); sha256sum removed; output
  digests.
- NASM relocation announcements logged and every relocation of every guest object verified in the linked image
  (qualify_link.rex); build report of tools and per-object sizes; image-size difference attributed to the C++
  compiler.
- README: dev1's incorrect timing and hashing statements withdrawn and corrected.
- Qualified on Tom Dyer's PC against the baseline with KVM required: 104/104 checks (native, TCG, KVM). The image-size
  difference is confirmed as the C++ compiler (g++ 16.2 against 13.3), with identical NASM objects.

## 0.1-dev1 (15 Dec 2026): Claude (Opus 5.5), to Tom Dyer's architecture and ChatGPT's specification
Scalar assembler engine, packed binary genomes, deterministic xoshiro256**, OneMax; GA µMI personality on µMI BIOS 3 and
the ABI 2 banks; job contract (docs/formats.md); GaJob/GaOutput; hosted differential qualification against an
independent C model; QEMU qualification with crypto on the Foreign Runtime and oorexx_logging progress.

Build (same day, before submission): NASM warning policy in tests/build.sh. Every warning is an error except the two
section-crossing relocation notes newer NASM issues for the static guest's intended .text to .rodata/.bss references.
Tom's PC run (all passing, with about 100 of those notes in the log) added as evidence.

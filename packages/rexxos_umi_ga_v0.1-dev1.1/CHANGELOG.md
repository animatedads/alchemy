# rexxos_umi_ga changelog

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

## 0.1-dev1 (15 Dec 2026): Claude (Opus 5.5), to Tom Dyer's architecture and ChatGPT's specification
Scalar assembler engine, packed binary genomes, deterministic xoshiro256**, OneMax; GA µMI personality on µMI BIOS 3 and
the ABI 2 banks; job contract (docs/formats.md); GaJob/GaOutput; hosted differential qualification against an
independent C model; QEMU qualification with crypto on the Foreign Runtime and oorexx_logging progress.

Build (same day, before submission): NASM warning policy in tests/build.sh. Every warning is an error except the two
section-crossing relocation notes newer NASM issues for the static guest's intended .text to .rodata/.bss references.
Tom's PC run (all passing, with about 100 of those notes in the log) added as evidence.

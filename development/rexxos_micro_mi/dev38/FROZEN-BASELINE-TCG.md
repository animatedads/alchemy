# Frozen USB-free QEMU and BIOS 3 baseline — local TCG
2026-12-15. Architecture Tom Dyer. QEMU and BIOS MuSE. Guest/parent ChatGPT.
Architect supplied umi-baseline-2026-12-15.tar.gz.
Archive SHA256 ff36ea6b7d055a52d6294a40d2772a446e5d9322a97459690bfe541aa8433c0b.
All nine SHA256SUMS entries passed, including the QEMU build script.
Exact USB-free QEMU 8.2.2 binary SHA256
42cb90037605aff2fd6cd77ad5e79c02b7938ad849bf92b9d6402de193f9e8b9.
BIOS rebuilt in separate directory from archive source, byte-identical:
724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260.
Actual local TCG execution with ooRexx 5.3.0 r13938, pinned Standard 16/40
guest.elf SHA256 b16596fd55457392595dc0ec4b6ae0d3c09b659f1adccee645bba522b06a44a2.
Used prior direct-ROM test driver changing only ROM path to frozen archive;
local driver blob 9e17f51fa642f78b5650036a815618378dc419a6, rexxc PASS.
No SeaBIOS, -kernel, trampoline or firmware directory supplied.
QEMU emitted unused kvmvapic.bin option ROM missing warning.
| Wave | Waiting PSS MiB | Completed-held PSS MiB | Results |
|---|---:|---:|---|
| 1 | 56.98 | 132.44 | 49,55,3,42 |
| 2 | 56.90 | 132.39 | 121,210,5,42 |
8/8 PASS, all exits 33, all five guest artifact hashes verified before/after
each wave and at end. Per-worker mean 14.235/33.10375 MiB. QEMU process PSS
only, excludes parent/kernel-only overhead, not peak.
Local evidence /tmp/umi-frozen-test.IoMAKN.
Evidence archive umi-frozen-baseline-tcg-evidence.tar.gz SHA256
a1a744a9ddab215995900816f6164cef7938e22249ff2d149ec20126c83a4903.
Contains exact local driver, rebuilt ROM/source, manifests, run log, exits
and raw smaps; excludes bank payloads.

Corrections to archive BASELINE.md: syntax and PID fixes are already
committed (266d34b8202996d3067e9a7c70e9ee82eebdc30d); selectable direct ROM
profile still outstanding. Prior ChatGPT BIOS3 PSS used earlier QEMU
4f2d4bee..., not this exact USB-free binary. The new measurements qualify
the exact frozen pair locally. Prior Codex KVM report pins BIOS3 but does
not give full QEMU SHA256; exact frozen pair KVM pin to verify externally.
No /dev/kvm here. QEMU binary not rebuilt from source in this run.
Production ABI2 and Autobuilder acceptance remain open.

# Frozen baseline — exact KVM qualification
2026-12-15. Architecture Tom Dyer. Reduced QEMU and BIOS MuSE.
Native interpreter and parent ChatGPT. KVM qualification Codex.
Source: Architect-supplied host transcript.

Exact frozen archive manifest 9/9 verified by Codex.
QEMU SHA256 42cb90037605aff2fd6cd77ad5e79c02b7938ad849bf92b9d6402de193f9e8b9.
BIOS SHA256 724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260.
Standard heap16/RAM40 preloaded bank guest, direct -bios, no -kernel.
Explicit KVM. Temporary direct-ROM parent variant, not unchanged committed
parent. Syntax/PID corrections already present in branch commit
266d34b8202996d3067e9a7c70e9ee82eebdc30d.

| Wave | Waiting PSS MiB | Completed-held PSS MiB | Results |
|---|---:|---:|---|
| 1 | 67.62 | 107.52 | 49,55,3,42 |
| 2 | 68.74 | 108.64 | 121,210,5,42 |

PASS 8/8, exit-status and all five bundle digest checks passed.
Host evidence /tmp/umi-bank-frozen-qemu-kvm; raw files not independently retrieved.
Average per-worker waiting 17.045 MiB, completed-held 27.02 MiB.
These are QEMU PSS measurements, not whole-system memory or peaks.
Companion exact TCG report FROZEN-BASELINE-TCG.md commit
94a8b8eee75ce795b806f0411af62702e44e1d96: 8/8, four-worker waiting
56.98/56.90, completed 132.44/132.39 MiB. Exact QEMU and ROM hashes now
match across reported accelerator trials. Cross-host comparison is not
a controlled accelerator-only experiment.

Qualification of the frozen boot combination is complete for these job
fixtures. Remaining release gates: selectable direct-ROM parent profile,
artifact publication/pins, emulator integration, independent ABI2 witness
and Autobuilder acceptance. No reset/reuse or production ABI2 claim.

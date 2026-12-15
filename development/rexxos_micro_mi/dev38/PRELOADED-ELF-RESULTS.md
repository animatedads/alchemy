# Cold preloaded ELF: first genuine ooRexx memory qualification
2026-12-15. Architecture Tom Dyer; implementation ChatGPT; host qualification Codex.
Source: Architect-relayed host result. Stock QEMU 11.1.3, explicit TCG, 4 workers,
16 MiB interpreter arena, 40 MiB configured guest RAM each, four fixtures,
readiness/dispatch/completion evidence. All three backings pass 4/4.
Preloaded backing digest unchanged. No reduced-QEMU binary available on this host.

| Backing | Waiting PSS MiB | Dispatch sampled peak PSS MiB | Completed held PSS MiB |
|---|---:|---:|---:|
| Anonymous | 405.72 | 434.88 | 434.95 |
| Blank private file | 404.21 | 417.75 | 417.60 |
| Preloaded ELF | 131.62 | 190.86 | 188.51 |

Preloaded PSS reduction vs anonymous: waiting 67.56%, dispatch sampled
peak 56.11%, completed 56.66%. Per-worker pool averages 32.905, 47.715,
47.1275 MiB respectively. Savings are total mapped-process PSS, not exclusively
shared interpreter text. The difference exceeds the guest image size alone;
inspect raw smaps grouping and private anonymous allocations before attributing
all savings. Dispatch peak is sampled, not a guaranteed maximum.
No parent/kernel-only overhead in PSS. No physical DOWN/UP banks in this
serial phase harness. WAITING is before RexxStart. This is a cold preloaded ELF,
not a captured/restored warm interpreter object heap.

Evidence directories (host-local, not independently retrieved):
- anonymous /tmp/umi-phase-59u9p9p8
- blank private file /tmp/umi-phase-7xaxnuku
- preloaded ELF /tmp/umi-phase-e2727f4r

## Next qualification
Repeat both fixture waves with N=1,4,8,16 as capacity permits; record exact
guest, trampoline, backing, QEMU and firmware hashes. Repeat under KVM and
MuSE reduced QEMU, comparing matched configurations, without assuming either
accelerator has lower PSS. Compare per-category raw smaps (guest-ram-file,
anonymous-unresolved, host heap, other file-backed) and private dirty pages.
Record latency and CPU use independently of memory savings. Verify template
unchanged and no cross-generation or cross-residency sharing. Retain cold
preloaded mode as candidate; no change to accepted dev37 or production default.
Separate integration with actual ooRexx parent and directional banks remains
a gate. No Autobuilder acceptance claimed.

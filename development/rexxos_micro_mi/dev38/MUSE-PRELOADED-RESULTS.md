# Reduced QEMU cold preloaded ELF qualification
2026-12-15. Architecture Tom Dyer. Native guest/preload implementation ChatGPT.
Reduced QEMU and independent host qualification MuSE (Muse Spark 1.3).
Source: Architect-relayed MuSE report. Candidate branch umi-dev38-qemu-commissioning.
TCG, genuine Standard heap16/RAM40, reduced QEMU 8.2.2 with ISA diagnostics.
All reported configurations passed their jobs.

| Backing | Workers | Waiting total PSS MiB | Completed held total PSS MiB |
|---|---:|---:|---:|
| Anonymous | 4 | 352.8 | 387.6 |
| Blank private file | 4 | 340.4 | 375.2 |
| Cold preloaded ELF | 4 | 70.6 | 144.7 |
| Cold preloaded ELF | 8 | 133.4 | 277.7 |
| Cold preloaded ELF | 16 | 259.1 | 543.3 |

16 workers PASS 16/16. Preloaded reductions vs same reduced emulator anonymous
at N4: waiting 79.99%, completed 62.67%. Incremental N8 to N16:
15.7125 MiB waiting, 33.2 MiB completed per additional worker.
Stock QEMU 11.1.3 TCG previous N4 preload 131.62/188.51; cross-host comparison,
not a controlled emulator-version-only attribution. No physical mailbox banks
or parent/kernel-only memory accounted for in these phase tests.

MuSE reports completed anonymous-unresolved 332 MiB for four workers and
attributes the extra footprint to retained full-image fw_cfg Multiboot staging
plus guest RAM and TCG allocations. Consistent with source analysis and measured
preload saving; smaps anonymous category alone does not uniquely identify each
allocation. Cold trampoline removes need for full original ELF loader blob.
General DMA skip-identical patch not needed for this mechanism.
No warm interpreter snapshot claim. WAITING precedes RexxStart.

Portability flags now integrated; no wrappers needed. Evidence filled 512 MiB
tmpfs mid-run, cleaned and rerun; reported figures from clean runs. Keep evidence
on adequately sized private host storage. Raw logs, exact hashes, template
digest and mapping evidence not independently retrieved in this conversation.

Remaining gates: matched KVM comparison, real ooRexx parent with DOWN/UP banks,
ABI2 convergence, failure/replacement tests and Autobuilder acceptance.
Maintain per-parent and per-residency immutable backing; never share writable
job state. No change to accepted dev37 or production defaults.

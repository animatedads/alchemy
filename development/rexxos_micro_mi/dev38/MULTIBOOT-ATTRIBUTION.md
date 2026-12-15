# Multiboot staging memory attribution — 2026-12-15
Architecture Tom Dyer. Cold preloaded ELF trampoline: ChatGPT.
QEMU source analysis and independent controlled experiment: MuSE (Muse Spark 1.3).
Source: Architect-relayed MuSE report; candidate qualification only.

MuSE verified in QEMU 8.2.2 hw/i386/multiboot.c that mb_buf is allocated,
filled with kernel image and zeroed BSS, and registered with
fw_cfg_add_bytes(FW_CFG_KERNEL_DATA,...). It is retained for reset reload.
Experiment used separate env-gated qemu-umi-skip binary; source restored
afterward. Conventional -kernel, preloaded RAM backing, four workers,
WAITING PSS totals MiB:

| Configuration | Total | Per worker |
|---|---:|---:|
| No patch | 341.0 | 85.25 |
| Skip identical DMA writes | 340.8 | 85.20 |
| Skip plus free fw_cfg kernel entry | 210.6 | 52.65 |
| Earlier cold ELF trampoline control | 70.6 | 17.65 |

Freeing the retained blob after the skip trial recovered 130.2 MiB total,
32.55 MiB/worker, versus predicted 32.93 MiB load span (difference 0.38 MiB).
Strong experimental evidence for staging retention. Skip-only difference
0.2 MiB total is negligible in this experiment. Exact contribution of other
boot writes and anonymous allocations remains unisolated; do not attribute
all remaining difference uniquely to physical sharing.

Decision: retain unmodified-QEMU cold preloaded ELF trampoline as candidate.
No adoption of general DMA compare/skip or freeing fw_cfg kernel entry.
The latter can invalidate reset/reload semantics; experimental binary is not
a production dependency. No dedicated custom loader justified by these results.
No claim of warm heap snapshot, KVM bank-integrated qualification, or
Autobuilder acceptance. Raw source/patch, exact hashes, logs and mappings
were not independently retrieved here. Earlier reported trampoline control
was not rerun in this particular experiment.

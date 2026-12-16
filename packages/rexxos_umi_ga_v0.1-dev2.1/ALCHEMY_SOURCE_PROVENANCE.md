# Source provenance: rexxos_umi_ga v0.1-dev2.1

Architecture: Tom Dyer.  Specification: ChatGPT.  Written by Claude (Opus 5.5), 15 Dec 2026.
Reused files, copied from git commit 058a9ef1d6e8133086b2624c95111249b9f0057e, unchanged:

| File here | From | Author | SHA-256 |
|---|---|---|---|
| vendor/umi_mail/envelope.cpp | packages/rexxos_micro_mi_v0.1-dev37/mailbox/ | ChatGPT | 50e4561e2189e49e5aad51e506e76c35c3c27fd87491d2e2e10669c6dfd3750d |
| vendor/umi_mail/envelope.hpp | packages/rexxos_micro_mi_v0.1-dev37/mailbox/ | ChatGPT | 6390b618eb9b7d8faed0a8a7e75dbe7233af00a9a11644b92e7195c1f796957a |
| src/boot.S | packages/umi_abi2_witness_v0.1-dev4/src/ | ChatGPT, 4-5 GiB mapping Claude | bfbbcc7c868f92650128c0f4f3c2108af557580f9f4de982b7cf9a73cef4989f |
| bios/umi-bios.bin (+ .S, .ld, build script) | packages/umi_abi2_witness_v0.1-dev4/bios/ | Muse (Muse Spark 1.3) | 724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260 |

src/link.ld is ChatGPT's umi_shared_image link.ld, based at 0x400000 and with `_end` added (Claude).
Everything else in this package is new, by Claude (Opus 5.5).

dev1.1: run against the frozen µMI baseline umi-baseline-2026-12-15.tar.gz (Tom Dyer's Downloads; not part of this
package): qemu-umi 8.2.2, binary 42cb90037605aff2fd6cd77ad5e79c02b7938ad849bf92b9d6402de193f9e8b9 (Muse), BIOS 3 as
above. Its SHA256SUMS verify on the Foreign Runtime.

dev2 (16 Dec 2026): the reused files above are unchanged. The local-APIC finding (docs/formats-dev2.md 10) was
diagnosed by measurement and confirmed against QEMU v8.2.2's hw/i386/x86.c and hw/intc/apic.c, read from the QEMU
GitHub repository; no QEMU source is part of this package.
dev2.1 (16 Dec 2026): the reused files above are still unchanged.

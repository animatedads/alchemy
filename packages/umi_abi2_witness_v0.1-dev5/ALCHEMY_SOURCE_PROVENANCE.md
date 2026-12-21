# Provenance: umi_abi2_witness

## dev1 (13 Dec 2026)

Architecture: Tom Dyer. `src/boot.S` and `src/link.ld`: ChatGPT (umi_shared_image v0.1-dev1); `boot.S` changed by Claude (Opus 5.5) to identity-map 4-5 GiB. `src/abi2_witness.cpp`, `tests/`: Claude (Opus 5.5).

## dev2 (15 Dec 2026)

New:
- `bios/umi-bios.S`, `bios/umi-bios.ld`, `bios/build-umi-bios.sh`: Muse (Muse Spark 1.3), copied unchanged from umi-bios.tar.gz (SHA-256 dbdf17c4479ab81665c610ca7c05cdffbdb8d1c457d1d5c3670bfb5852a8f776). Rebuilt at test time; the ROM must be SHA-256 3abe2734b9de82f12c32a581b7ed6da6249c03dd3579220503bb078d4784cc1e.
- `tests/build_preload.sh`: Claude (Opus 5.5).

Changed by Claude (Opus 5.5): `tests/qualify_abi2.rex` (UMI_BOOT=bios, UMI_BIOS, UMI_PRELOAD, UMI_QEMU), `tests/run.sh`, `README.md`, `integration.json`.

## dev3 (15 Dec 2026)

`bios/` replaced by Muse's BIOS 3, copied unchanged from umi-bios(3).tar.gz (SHA-256 9295862c02ab25cface2b9d8f19f1512dd122004e7ac72b12e94bb2b0e4e365e); the ROM rebuilt at test time must be SHA-256 724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260. `tests/run.sh`, `README.md`, `integration.json` changed by Claude (Opus 5.5).

## dev4 (15 Dec 2026)

New: `bios/umi-bios.bin`, Muse's BIOS 3 ROM copied unchanged from umi-bios(3).tar.gz, SHA-256 724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260; it is the ROM the test boots. The rebuild from source is reported, not required (dev2 failed at Autobuild run 20261215T175236Z-864e033f9bbe-a0be9f54 when that host's rebuild differed). Changed by Claude (Opus 5.5): `tests/run.sh`, `README.md`, `integration.json`.

## dev5 (21 Dec 2026)
- bios/umi-bios.S, umi-bios.ld, build-umi-bios.sh: from packages/rexxos_java_umi_v0.1-dev42/commissioning/ (Muse),
  unchanged except the first comment line ("BIOS 4 candidate" -> "BIOS 4"). BIOS 4 change proposed by Claude
  (REQ-00012089), written by Muse, adopted by Tom Dyer 19 Dec 2026.
- bios/umi-bios.bin: built here from that source (GNU as/ld 2.42), SHA-256 a3cf30dbb74363ba7562145db1dbfd838bc38998ba9194796760b1a1e53bb4a2,
  identical to Muse's local build.
- tests/run.sh: the pin moves to BIOS 4 (Claude).

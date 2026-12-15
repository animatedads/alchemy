# Provenance: umi_abi2_witness

## dev1 (13 Dec 2026)

Architecture: Tom Dyer. `src/boot.S` and `src/link.ld`: ChatGPT (umi_shared_image v0.1-dev1); `boot.S` changed by Claude (Opus 5.5) to identity-map 4-5 GiB. `src/abi2_witness.cpp`, `tests/`: Claude (Opus 5.5).

## dev2 (15 Dec 2026)

New:
- `bios/umi-bios.S`, `bios/umi-bios.ld`, `bios/build-umi-bios.sh`: Muse (Muse Spark 1.3), copied unchanged from umi-bios.tar.gz (SHA-256 dbdf17c4479ab81665c610ca7c05cdffbdb8d1c457d1d5c3670bfb5852a8f776). Rebuilt at test time; the ROM must be SHA-256 3abe2734b9de82f12c32a581b7ed6da6249c03dd3579220503bb078d4784cc1e.
- `tests/build_preload.sh`: Claude (Opus 5.5).

Changed by Claude (Opus 5.5): `tests/qualify_abi2.rex` (UMI_BOOT=bios, UMI_BIOS, UMI_PRELOAD, UMI_QEMU), `tests/run.sh`, `README.md`, `integration.json`.

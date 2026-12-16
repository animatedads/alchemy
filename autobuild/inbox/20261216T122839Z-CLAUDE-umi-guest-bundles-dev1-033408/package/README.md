# rexxos_umi_guest_bundles v0.1-dev1: the µMI guests the grid emulator's parent runs, as published guest files

- **Architecture:** Tom Dyer.
- **This package** (bin/umi-bundles.rex, tests, this README): Claude (Opus 5.5), grid chat, 16 Dec 2026.
- **Written by:** Claude (Opus 5.5).

## Why

rexxos_grid_emulator's µMI tests ran here and on Tom's workstation, but Autobuild SKIPped every one of them (dev35 to dev43), because the guests were not in the repository. This package puts them there, so the suite can run them on Autobuild.

## The guest RAM templates are not stored

Each template is 32 or 40 MiB, mostly zeros, and is a pure function of its guest image. `bin/umi-bundles.rex OUTDIR` copies the guest files and rebuilds each template the way its owner did:
- **ELF guest:** every PT_LOAD segment's bytes at its physical address (Muse's make_template.py).
- **Flat image:** the image at 0x400000 (the GA package's build, ChatGPT's qualify.py).

It then proves each template is byte-identical to the SHA-256 the parent pins, and writes nothing outside OUTDIR.

    rexx bin/umi-bundles.rex OUTDIR [bank java python rust ga crexx]

## What is here, and whose it is

| Folder | Guest | Authors | Template pin |
|---|---|---|---|
| bank/ | native ooRexx µMI, Standard 16/40 (ooRexx under CPL 1.0) | ChatGPT (rexxos_micro_mi dev38 commissioning candidate); Codex's build | 2a79c7ff… |
| java/ | Java µMI dev14, with NetRexx's 42 runtime classes (NetRexx: ICU licence) and testdate.class | Muse (Muse Spark 1.3) | 305cab45… |
| python/ | CPython 3.13.5 µMI dev10 (CPython: PSF licence; licenses/ as delivered) | ChatGPT | fe17837f… |
| rust/ | the Rust µMI witness | Grok | b3c80fe2… |
| ga/ | GA µMI rexxos_umi_ga v0.1-dev1.1, built unchanged from the published package (NASM 2.16.01, g++ 13.3, binutils 2.42); ga_host is that package's host engine, the tests' oracle | specification ChatGPT; engine and guest Claude (Opus 5.5), GA chat | efffcf8f… |
| crexx/ | cREXX µMI v0.1-dev1 and its eight RXBIN fixtures; cREXX upstream develop cdeee3f8, MIT (CREXX-LICENSE) | cREXX: Adrian Sutherland and contributors; the guest adapter: ChatGPT | faafb46f… |

Each folder keeps the README its owner delivered with it. µMI BIOS 3 and qemu-umi (Muse) are not here: the BIOS is published in umi_abi2_witness v0.1-dev4, and the parent pins it there.

## Tests

`tests/check_bundles.rex`:
- SHA256SUMS holds for every published file.
- All six bundles are made in a temporary folder, each template identical to its pin.

# RexxOS Python µMI v0.1-dev14 — independently provisioned native dependency

Architecture Tom Dyer. Native Python & ROM2 profile ChatGPT. Frozen QEMU/BIOS3 Muse. Maintained parent Claude. 16 December 2026.

Dev12 has formal estate Autobuild PASS; dev13 was submitted separately (ready commit 7881f592ffd49aa3a16174580ed4d7d46646ea9d; receipt not observed at start of dev14). Dev14 adds a separate ROM2 graph commissioning profile to the preserved previous core/ROM1/ROM2 binaries. No bank ABI changes.

The real source-built CPython 3.13.5 imports external `umi_counter` via a real PyInit entry. Unlike dev13, all five underlying native functions are now in a separate, independently linked `counter-native.elf` provider. The consumer calls that provider through its offline-bound exports. Neither module code nor provider code is in the core. Both ELFs are fully resolved with no relocations and three separate load segments. The graph identifies the precise provider version and ELF hash, and exact core BIN/ELF hashes, per-package ELF/segment pins and export/import mappings. See docs/ROM2-GRAPH-DEV14.md.

| Package | RX bytes | Readonly bytes | Initial RW bytes | BSS tail |
|---|---:|---:|---:|---:|
| umi_counter | 252 | 314 | 288 | 0 |
| counter-native | 131 | 64 | 24 | 8 |

All four immutable code/constant mappings are separate; two state images are private CoW. No shared writable state. Profile admission is all-or-nothing before either external code region may execute. The Python guest's timer/HLT wait and ACK lifecycle are unchanged. This is a fixed two-node trusted provisioning witness, not a generic dynamically linked loader, not a Linux wheel environment or a sandbox against privileged hostile modules. The dependency resolver is commissioning tooling, not a fork of the maintained production parent.

Pins:
- Core BIN c3dc2685d5eb6973733b195ce77b746cbd6b3c37d77cca0c259c7e2abb40d131
- Extension ELF 98952998fde4e09828326db16c3c040ec7a7e02a7461b2e0dc63981cbfdc4330
- Provider ELF 1a81e85bd5cfdfa7afd05e6f14d05ac24118c03159f78c929ce8ea1bbc8ce201
- Frozen QEMU 42cb90037605aff2fd6cd77ad5e79c02b7938ad849bf92b9d6402de193f9e8b9; BIOS3 724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260.

## Build/replay
Use exact source-built CPython workdir (README.dev9.md through README.dev13.md).
```
port/link-dev14.sh FRESH_WORKDIR graph
port/build-rom2-graph.sh FRESH_WORKDIR
python3 tests/python_timer_bios3_check.py QEMU BIOS commissioning/dev14/graph/python-guest.bin --rom2-dir commissioning/dev14/graph
```
Previous images remain in their exact commissioning directories. `tests/rom2_graph_check.py` verifies deterministic graph traversal and malformed graph/pin refusals before launch.

# rexxos_grid_workbench v0.1-dev1: what the grid chat works with, and its handover

- **Architecture:** Tom Dyer. **Coding and writing:** Claude (Opus 5.6), grid chat, 31 Dec 2026.
- **Start here:** [HANDOVER.md](HANDOVER.md), three days of work for Claude Sonnet.

Until now the tools of these tests were loose files in one chat's workspace. This package makes them anew from the repository, in a minute, in any workspace.

| File | What it does |
|---|---|
| `setup.sh [FOLDER]` | bundle, grid kit, NewShell, boot kernel, library layers, scratch certificate; then `. FOLDER/env.sh` |
| `layer.sh SERVICE` | builds a service layer as a node would |
| `state.sh VERSION` | a scratch Cornerman node made by that version |
| `boot.sh LAYER STATE NAME [keep]` | boots Cornerman's MI twice and asks it over HTTPS |
| `mailboot.sh NAME` | boots the mail server's MI, sends and reads mail |
| `tools/submit.sh` | to Autobuild, and waits for the receipt |
| `tools/sphere.rex` | a sphere package from one plain text file (`examples/handover.sphere`) |
| `tools/overlay.sh` | an estate of links with unpublished packages in it |
| `tools/umi_test.sh`, `tools/emulator_full.sh` | one µMI test; the emulator's whole suite |
| `tools/pack_deployer.sh` | the deployer's archive, the same bytes each time |
| `orders/G13_A.txt` | the text of an order for Codex, to send after Tom's yes |

`prebuilt/` holds the boot kernel for the tests and two library layers; see its README. Nothing here runs on a node, and no key of the estate is in it or made by it.

Run on 31 Dec 2026: `setup.sh`; Cornerman dev45 on a state of dev29, and dev29 on it again; `unit_umi_big.rex`; the mail server's boot. `run_tests.sh` checks the package itself and needs no QEMU.

# Qualification tests for grid kit G6 (dev25)

Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 9-10 Dec 2026. These tests need root and network namespaces, so Autobuild does not run them. Their output is in `evidence/`.

- `it_qualify.sh [N [LOSE_EVERY]]`: ChatGPT's qualification (REQ-00009493). One MI-mode manager sends N times over real XTP dev38 L2 sessions to the grid's own receiver, and the receiver loses every LOSE_EVERY-th RESULT after accepting the transfer.
  - Run: `KIT=<kit grid dir, native XTP built> REXX_BIN=<rexx> bash it_qualify.sh 30000 997`
- `it_image_grid.sh [SECONDS]`: one MU and two MIs from real G6 MI images.
  - Run: `KIT=... REXX_BIN=... BUSYBOX=<static busybox> bash it_image_grid.sh 180`
- `it_image_grid_soak.sh [SECONDS]`: the same with 1-second mesh probes and eight memory samples, plus an agent restart on its own root.

`tap_guest_relay.py` plays QEMU's part, relaying a TAP to the MI's link.

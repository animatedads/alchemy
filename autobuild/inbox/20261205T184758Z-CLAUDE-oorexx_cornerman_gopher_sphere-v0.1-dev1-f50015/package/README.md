# Cornerman sphere (cornerman v0.1-dev1)

Architecture: Tom Dyer. Code: Claude (Opus 5.5). Sphere written by Claude (Opus 5.5), 2026-12-05.

Canonical package: `packages/oorexx_cornerman_v0.1-dev1`, which extends `packages/oorexx_slam_sleeperhold_v0.3`.
Cornerman is the Sleeper Hold MCP product: an assistant for AI assistants, with BYOK second opinions that the hold gates and the user confirms. It is separate from the Rasen Falcon agent mailbox.

Start with `cornerman.start`. Requests go to Rasen Falcon lane `sleeper-hold`.

Status: package Autobuild PASS, run 20261205T184612Z-d39547738fe5-1747e769, 34 of 34 sealed expectations.
`SOURCE_MANIFEST.json` pins the receipt and every file an article cites.

Test:

```
rexx tests/test_sphere.rex
```

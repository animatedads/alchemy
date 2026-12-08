# Cornerman sphere (cornerman v0.1-dev9)

Architecture: Tom Dyer. Code: Claude (Opus 5.5). Sphere written by Claude (Opus 5.5), 2026-12-05.

Canonical package: `packages/oorexx_cornerman_v0.1-dev9`, which extends `packages/oorexx_slam_sleeperhold_v0.3`.
Cornerman is the Sleeper Hold MCP product: an assistant for AI assistants, with BYOK second opinions that the hold gates and the user confirms. It is separate from the Rasen Falcon agent mailbox. dev3 added the corporate policy layer and the sovereign zone (`cornerman.policy`); dev4 added Sovereign Fronted (`cornerman.fronted`); dev5 added C8, OAuth for MCP clients (`cornerman.oauth`); dev6 put both front doors through roles and the Security Manager (`cornerman.secured`); dev7 moves files by one-use transfer tickets and seals them at rest (`cornerman.files`); dev8 adds the company admin's Wire console under zonal role authorization, with a zone file Tom signs and TOTP elevation (`cornerman.admin`); dev9 moves the MCP and web doors onto the same zonal authorization (`cornerman.doors`).

Start with `cornerman.start`. Requests go to Rasen Falcon lane `sleeper-hold`.

Status: package Autobuild PASS, run 20261206T203351Z-a75eb6051df7-101d29d7, 143 of 143 sealed expectations.
`SOURCE_MANIFEST.json` pins the receipt and every file an article cites.

Test:

```
rexx tests/test_sphere.rex
```

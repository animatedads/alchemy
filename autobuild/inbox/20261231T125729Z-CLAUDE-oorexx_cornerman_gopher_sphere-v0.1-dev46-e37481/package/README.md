# Cornerman sphere (cornerman v0.1-dev45; sphere v0.1-dev46, which adds the article for the core v0.1-dev44)

Architecture: Tom Dyer. Code: Claude (Opus 5.5). Sphere written by Claude (Opus 5.5), 2026-12-05. dev18 edit Claude (Fable 5.2), 2026-12-10; dev24 and dev26 to dev29 edits Claude (Fable 5.2); dev46 edit Claude (Sonnet 5.6), 2026-12-31 (cornerman.faults); dev45 edit Claude (Fable 5.2), 2026-12-31; dev30 to dev43 edits Claude (Opus 5.6), dev25 edits Claude (Opus 5.6), dev19 to dev23 edits Claude (Opus 5.5), 2026-12-11 to 2026-12-21 (dev20 corrects this heading, left at dev17 by the dev18 and dev19 edits).

Canonical package: `packages/oorexx_cornerman_v0.1-dev17`, which extends `packages/oorexx_slam_sleeperhold_v0.3`.
Cornerman is the Sleeper Hold MCP product: an assistant for AI assistants, with BYOK second opinions that the hold gates and the user confirms. It is separate from the Rasen Falcon agent mailbox. dev3 added the corporate policy layer and the sovereign zone (`cornerman.policy`); dev4 added Sovereign Fronted (`cornerman.fronted`); dev5 added C8, OAuth for MCP clients (`cornerman.oauth`); dev6 put both front doors through roles and the Security Manager (`cornerman.secured`); dev7 moves files by one-use transfer tickets and seals them at rest (`cornerman.files`); dev8 adds the company admin's Wire console under zonal role authorization, with a zone file Tom signs and TOTP elevation (`cornerman.admin`); dev9 moves the MCP and web doors onto the same zonal authorization (`cornerman.doors`); dev10 routes work a model cannot do (transcription first) to a competent service in zone, through ChatGPT's provider gateway (`cornerman.services`); dev11 gives the operator a tool to check and sign zone.book and services.book with zone.key, and dev12 a per-node script that drafts and signs a node's zone.book from a facts file (`cornerman.books`, with the run sheet); dev13 makes sign-in links name the node, so cornerman-sovereign works, and ships london1's facts (`cornerman.sovereign`); dev14 sends sign-in mail through the SMTP Secure Stack in the same RexxOS MI (`cornerman.mail`); dev15 adds a read-only key check for the nodes (`cornerman.keys`); dev16 removes every shell call so the service runs in a RexxOS MI (`cornerman.noshell`); dev17 uses the estate's own tools where earlier work had copies beside them (`cornerman.estate`).

Start with `cornerman.start`. Requests go to Rasen Falcon lane `sleeper-hold`.

Status: package Autobuild PASS, run 20261209T205205Z-d3d86637fe1c-c64a6f6b, 317 of 317 sealed expectations.
`SOURCE_MANIFEST.json` pins the receipt and every file an article cites.

Test:

```
rexx tests/test_sphere.rex
```

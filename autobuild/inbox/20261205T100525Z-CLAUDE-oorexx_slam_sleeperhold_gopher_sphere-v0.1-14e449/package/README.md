# Sleeper Hold sphere (slam-sleeperhold v0.1)

Architecture: Tom Dyer. Code: Claude (Opus 5.5).
Sphere written by Claude (Opus 5.5), 2026-12-04.

Canonical package: `packages/oorexx_slam_sleeperhold_v0.1`.
This sphere records what Sleeper Hold decides and what it leaves to others, the
system-side checks, the session folder and challenge format, escalation by
premise fork, and its qualification and limits. It is not a copy of the code.

Start with `slam-sleeperhold.start`. Requests go to Rasen Falcon lane `sleeper-hold`.

Status: package accepted, Autobuild PASS run 20261205T100438Z-04e490e93d1b-2795ed96;
`SOURCE_MANIFEST.json` pins its receipt and every file an article cites.

Structure: `packs/slam-sleeperhold` (sphere, access policy, articles, a continuity
corpus), `profiles/slam-sleeperhold.json`, `SOURCE_MANIFEST.json`, `tests/test_sphere.rex`.

Test:

```
rexx tests/test_sphere.rex
```

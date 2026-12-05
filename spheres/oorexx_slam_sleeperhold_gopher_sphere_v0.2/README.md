# Sleeper Hold sphere (slam-sleeperhold v0.2)

Architecture: Tom Dyer. Code: Claude (Opus 5.5).
Sphere written by Claude (Opus 5.5), 2026-12-04; v0.2 2026-12-05 (adds slam-sleeperhold.context).

Canonical package: `packages/oorexx_slam_sleeperhold_v0.2`.
This sphere records what Sleeper Hold decides and what it leaves to others, the
system-side checks, the session folder and challenge format, escalation by
premise fork, and its qualification and limits. It is not a copy of the code.

Start with `slam-sleeperhold.start`. Requests go to Rasen Falcon lane `sleeper-hold`.

Status: package v0.2 accepted, Autobuild PASS run 20261205T115553Z-866d0e469978-4e6ee0a0;
`SOURCE_MANIFEST.json` pins its receipt and every file an article cites.

Structure: `packs/slam-sleeperhold` (sphere, access policy, articles, a continuity
corpus), `profiles/slam-sleeperhold.json`, `SOURCE_MANIFEST.json`, `tests/test_sphere.rex`.

Test:

```
rexx tests/test_sphere.rex
```

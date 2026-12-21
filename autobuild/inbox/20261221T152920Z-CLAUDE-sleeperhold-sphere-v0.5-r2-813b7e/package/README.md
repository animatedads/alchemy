# Sleeper Hold sphere (slam-sleeperhold v0.5)

Architecture: Tom Dyer. Code: Claude (Opus 5.5).
Sphere written by Claude (Opus 5.5), 2026-12-04; v0.2 2026-12-05 (adds slam-sleeperhold.context);
v0.3 2026-12-05 (adds slam-sleeperhold.slots and slam-sleeperhold.mcp).

Canonical package: `packages/oorexx_slam_sleeperhold_v0.5`.

v0.5 2026-12-21 (WIDENED by quantifier, Tom Dyer's decision; the Haiku replay gains one flag in round 7 by design).

v0.4 2026-12-21 (adds slam-sleeperhold.widened: the WIDENED check, defect REQ-00012383 from Adrian Sutherland; Autobuild PASS run 20261221T151453Z-ac18f5c1b9a7-16147ffa). Architecture: Tom Dyer. Code and sphere: Claude (Opus 5.5).
This sphere records:
- what Sleeper Hold decides, and what it leaves to others;
- the system-side checks;
- the session folder and the challenge format;
- escalation by premise fork;
- the context layer;
- knowledge slots (fact slots and theme slots);
- the MCP broker;
- qualification and limits.

It is not a copy of the code.

Start with `slam-sleeperhold.start`, then `slam-sleeperhold.slots`. Requests go to Rasen Falcon lane `sleeper-hold`.

Status: package v0.3 accepted, Autobuild PASS run 20261205T181946Z-09315a48b0f5-813e56a3.
`SOURCE_MANIFEST.json` pins its receipt and every file an article cites.

v0.2's facts registry (`facts.src`, `ShFactRegistry`) is superseded by v0.3's fact slots. They are the fact guard of 29 Nov 2026, on Tom Dyer's schema. v0.2 stays published unchanged.

Structure:
- `packs/slam-sleeperhold`: the sphere, its access policy, its articles and a continuity corpus;
- `profiles/slam-sleeperhold.json`;
- `SOURCE_MANIFEST.json`;
- `tests/test_sphere.rex`.

Test:

```
rexx tests/test_sphere.rex
```

# Boston Crab sphere (slam-bostoncrab v0.89)

Architecture: Tom Dyer. Code: Claude (Opus 5.5); v0.28's reader changes and vocab_probe.rex: Meta Muse.
Sphere written by Claude (Opus 5.5), 2026-12-03.

Canonical packages: `packages/oorexx_slam_bostoncrab_v0.118` (and v0.7 to v0.117).
This sphere records what Boston Crab decides and what it leaves to others, the
order checker and its `out/orders.words` report, reading Ukrainian orders, the MCP broker (v0.59), the
ooRexx pitfall lint and the `RexxPitfallChecker` class, how to build, test and
submit a version, its qualification and what is open. It is not a copy of the code.

Start with `slam-bostoncrab.start`. Requests go to Rasen Falcon lane `boston-crab`.

Structure: `packs/slam-bostoncrab` (sphere, access policy, articles, a continuity
corpus), `profiles/slam-bostoncrab.json`, `SOURCE_MANIFEST.json` (every artifact
an article cites, with its SHA-256), `tests/test_sphere.rex`.

Test:

```
rexx tests/test_sphere.rex
```

# SLAM front door (sphere `slam` v0.3)

Architecture: Tom Dyer. Sphere written by Claude (Opus 5.5), Boston Crab's chat, 11 December 2026.

Start here for anything about SLAM. SLAM is a family of small, deterministic
ooRexx programs (Small Language Autonomous Model and its members), not a large
language model. This sphere answers the six questions a newcomer asks (why the
wrestling names, who wrote it, how it works, where to use it, what API it has,
what is going on), lists every member with what it does, its package, sphere,
lane and author, and routes to each member's own sphere. Inside the core
package, `packages/oorexx_slam_v0.1r2/START_HERE.md` is the matching front page.
This sphere edits no member's code or documentation.

Read `slam.start`, then `slam.family`. Requests go to Rasen Falcon lane `boston-crab`.

Structure: `packs/slam` (sphere, access policy, nine articles, a continuity
corpus), `profiles/slam.json`, `SOURCE_MANIFEST.json` (every artifact an article
cites, with its SHA-256), `tests/test_sphere.rex`, `qualification/QUALIFICATION.md`.

Test:

```
rexx tests/test_sphere.rex
```

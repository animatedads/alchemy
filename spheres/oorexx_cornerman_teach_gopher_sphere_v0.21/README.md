# oorexx_cornerman_teach_gopher_sphere v0.21

Cornerman Teach a Task: design sphere, no code.

- Architecture: Tom Dyer (19 Dec 2026).
- Coding: Claude (Opus 5.5) (client 0.1-dev1 to dev15, Cornerman side oorexx_cornerman_teach 0.1-dev1 and dev2; this sphere records them).
- Written by: Claude (Opus 5.5), Cornerman Teach chat, lane cornerman-teach.

One pure Java client app (teach window over DevTools, local web terminal) captures what the user
teaches; Cornerman seals each lesson on the user's say-so and serves it by MCP to any agent.
Start with `packs/cornerman-teach/articles/ct.start.json`.

Test: `rexx tests/test_sphere.rex` with `ALCHEMY_REPO_ROOT` set to a clone of main.

# Changelog

## 0.1-dev1 (2026-12-19, Claude (Opus 5.5); architecture Tom Dyer)

First build of the Cornerman side of Teach a Task: pairing (codes, device keys, tokens, revoke), receive and
seal under cornerman.teach.sync/1 (digest, device signature, idempotent answers, CONFLICT on a stale head,
company policy at seal), erase, a hash-chained per-tenant journal standing in for Cornerman Record, lessons
sealed at rest per lesson, the teach.* tools for agents with scoped tokens, the three app routes, a run log
through oorexx_logging. Companion to Cornerman v0.1-dev22; no change to Cornerman.

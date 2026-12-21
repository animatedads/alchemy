# Changelog

## 0.1-dev1 (2026-12-19, Claude (Opus 5.5); architecture Tom Dyer)

First build of the Cornerman side of Teach a Task: pairing (codes, device keys, tokens, revoke), receive and
seal under cornerman.teach.sync/1 (digest, device signature, idempotent answers, CONFLICT on a stale head,
company policy at seal), erase, a hash-chained per-tenant journal standing in for Cornerman Record, lessons
sealed at rest per lesson, the teach.* tools for agents with scoped tokens, the three app routes, a run log
through oorexx_logging. Companion to Cornerman v0.1-dev22; no change to Cornerman.

## 0.1-dev2 (2026-12-21, Claude (Opus 5.5); architecture Tom Dyer)

Teach as the first Cornerman plugin, written to the sealed plugin contract (DESIGN.md v0.1): manifest
cornerman.plugin.json, surface CmTeachSurface (PROTECTED methods taking CmPluginContext), tenant export as a ZIP
and tenant erase, CmTeachMcp~callAs for a caller the context identified, errors on the core's code list, logging
through the core's logger, a readable JSON writer for the manifest, tools/plugin_hashes.rex, the context test
double and tests/unit_plugin.rex (TP01-TP11). Business rules unchanged: unit_teach 46 PASS, interop 12 PASS
against client 0.1-dev8. Interim G1-G4 pending REQ-00013641. Known: ZIP entry dates (TP08d).

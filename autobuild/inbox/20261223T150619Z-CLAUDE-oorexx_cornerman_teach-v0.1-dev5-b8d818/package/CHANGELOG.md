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

## 0.1-dev3 (2026-12-21, Claude (Opus 5.5); architecture Tom Dyer)

Teach loads and runs in the real Cornerman core v0.1-dev23. Manifest rewritten to the core's checker; surface
subclasses CmPluginSurface; CmTeachCtxSpace keeps lessons and journal in the context's stores; JSON text fields
for results and draft; plain-data answers with bodyJson and summaries for oversized lists; Record events.
tests/unit_core.rex and tests/run_core.sh (TC01-TC09) replace dev2's stand-in tests, the context double and the
schema checker. Teach's own ZIP export is removed: under the core, export and erase are the core's. File mode
unchanged: unit_teach 46, interop 12 against client 0.1-dev9.

## 0.1-dev4 (2026-12-23, Claude (Opus 5.6); architecture Tom Dyer)

Meters teach.lookups, teach.reports, teach.proposals, teach.synced: facts only, no weight and no price (MT01-MT05,
REQ-00014275). Tested in core v0.1-dev32 and with client 0.1-dev15. Tool behaviour is that of dev3.

## 0.1-dev5 (2026-12-23, Claude (Opus 5.6); architecture Tom Dyer)

Qualified in core v0.1-dev33 against its real WLU rate card (RT01-RT06, REQ-00014299). Records Tom's decisions on the end
of a subscription and on SR05. No product code changed except version strings.

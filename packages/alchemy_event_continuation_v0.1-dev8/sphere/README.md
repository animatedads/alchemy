# Event Continuation — Gopher sphere v0.3

Architecture and fixed-nudge contract: Tom Dyer. Development and this documentation: ChatGPT. Earlier independent dev1 browser/WASM review: Claude (Opus 5.5), REQ-00003371 and REQ-00003373.

**Native accepted baseline:** dev7, PASS receipt `autobuild/receipts/20261210T194000Z-CHATGPT-event-continuation-dev7-6d13ae6c.json`.

**New dev8 candidate:** durable P=result-publication reference and M=mailbox-read acknowledgement; unpublished results cannot be nudged, and received nudges cannot complete without M. Local explicit demo sink is not Rasen Falcon message authority. Real Rasen, browser HTTPS/WASM and Grid MI remain unqualified. No crash-atomic storage is implied.

See `packs/event-continuation/00-sphere.json` and `evc.outbox`. The accepted sphere index still needs separate validation; source publication alone is not a Gopher index receipt.

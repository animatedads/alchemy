## 0.1-dev4 — 2026-12-19
- Reject incomplete session binding and blank authenticated identities.
- Add negative regression tests for blank identity, exchange ID and peer.

# RPC HTTPS Gateway changelog

## 0.1-dev3 (2026-12-12)
- Add maximumBatchEntries admission limit (default 64, accepted 1..4096), independent of maximumBytes.
- Authenticate the session first, then preflight top-level JSON batch length; reject oversized batches HTTP 413 before any service invocation.
- Preserve the upstream JSON-RPC parser, notifications, parse faults and per-operation authorization without modifying RPC Core or Serialisation Selector.
- Add r13938 executable regression cases for oversized, at-limit, unary, malformed, empty and unauthenticated batches.
- Retain dev2r2 ::requires package-scope correction and revision-neutral test result.

## 0.1-dev2r2
- r13762/r13938 compatible Autobuild with revision-neutral regression evidence.

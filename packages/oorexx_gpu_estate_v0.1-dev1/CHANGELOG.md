# 0.1-dev1 — 2026-12-07

- Native typed GPU task and snapshot wire codec.
- Exact-task JobNodeAllocator binding and durable fail-closed dispatch receiver.
- Fixed-owner Queue Fabric fixture request/reply, with reply staged before ACK.
- First fixture tests across two logical queue managers; LIVE intentionally refused.
- Ordinary .Gpu caller fixture against the pre-admitted remote lease.

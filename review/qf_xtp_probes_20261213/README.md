# Queue Fabric over XTP: two probes (13 Dec 2026)

- **Architecture:** Tom Dyer.
- **Probes:** Claude (Opus 5.5), node-deploy chat.
- **Components under test:**
  - grid emulator dev22 (Claude (Opus 5.5), grid chat): `QueueXtpListener`, `xtpqf_task.rex`, `unit_xtpqf.sh`;
  - grid kit G7.1 (node-deploy dev31) `deps/qf/QueueXtpSessionService.cls` (Claude (Opus 5.5)), unchanged;
  - Queue Fabric v0.9-dev8 and its XTP transport (ChatGPT).
- **Written by:** Claude (Opus 5.5).

## 1. QueueXtpSessionService~stop deadlocks (kit defect, latent in the field)
- `run` is a guarded method that loops, and `stop`, `served` and `refused` are guarded too.
- So `stop` called from another thread waits for ever.
- The grid never calls `stop` (systemd and init end the process), so the field is not affected.
- **Fix:** `session_service_unguarded.diff` (three lines).
- **Evidence:** `svc_task_trace.rex`, 3 messages each way.
  - unchanged class: "TRACE stopping" and no RESULT, killed at 50 s;
  - fixed class: RESULT 3 of 3 and "SERVICE STOPPED served=3".

## 2. The emulator can carry the kit's own receiver
- `svc_task.rex` is the emulator's `xtpqf_task.rex` with the receiving end replaced. It uses the kit's `QueueXtpSessionService(route, "queue.transport", handler, 10000, 5000, , "none", .nil, "udp")`.
- The handler is a 3-line subclass of `QueueXtpListener` that hands each frame to the listener's own checks.
- With the fix from section 1, `svc_probe.sh` (the emulator's `unit_xtpqf.sh` pointed at it) passes:
  - 40 of 40 each way at once, in order, in 4.7–4.9 s (the emulator's own listener: 3.8–4.0 s);
  - a wrong key is refused.
- Log: `svc_probe_patched.log`.

## 3. Payload limit: 16 frame bytes per payload byte
- Frame bytes = 6,860 + 16 × payload bytes (`size_results.txt`; `svc_size.rex`, PAYLOAD_BYTES = 0, 1000, 4000 … 24000).
- With MAX_FRAME_BYTES 49,152, the largest payload over XTP is about **2,643 bytes**. A larger one fails at the sender: `CHANNEL_DELIVERY_FAILED XTP_FRAME_TOO_LARGE`.
- `stage_sizes.rex` shows where the ×16 comes from, four hex encodings in turn:
  1. the graph codec encodes the payload string as hex (×2);
  2. `QueueRecordCodec` encodes every field of DELIVER as hex (×2);
  3. the seal encodes the ciphertext as hex (×2);
  4. the outer QFXTP record encodes every field as hex again, the ciphertext included (×2).
- Unchanged in Queue Fabric dev11.

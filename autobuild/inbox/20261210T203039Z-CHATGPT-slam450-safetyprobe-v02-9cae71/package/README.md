# SLAM 450 safety-preflight observation probe v0.2

Architecture: Tom Dyer. Implementation: ChatGPT GPT-6. Native qualification: 10 December 2026, supplied ooRexx 5.3.0 **r13938** (Ubuntu 24.04 binary executed from extracted prefix on Debian 13).

## Scope

Pure **read-only** diagnostic companion to SLAM 450. It does not replace or alter SLAM's `Slam450Gpws`, flight controls, collision referee, sensor activation or battery debit. It has no access to world geometry, target truth, pilot positions, oracle files or another aircraft's sensors. Each pilot constructs its own `Slam450SafetyPreflight` instance. A caller can choose to log the result; no controller change is imposed.

Both functions use only requested `(yaw, forward, climb, side)` and the pilot's own `Slam450World~scan` rays, if scanner ON, and radio-altimeter AGL if ON:

- `assess(command, scan=.nil, agl='OFF', craft='QUAD')`: a stateless observation; returns a Directory with `RISK`, reasons (`CODES`), nearest valid scanner ray, indicative TTC, presence flags and an unchanged *copy* of controls.
- `assessObserved(tick, command, scan=.nil, agl='OFF', craft='QUAD')`: same output plus per-pilot **bounded temporal state** consisting of last tick, nearest scanner ray and azimuth, and last AGL. It reports *possible* scanner closure/TTC from adjacent observed frames and AGL rate/one-step extrapolation. `reset` clears all history.

No dynamic memory allocation proportional to elapsed simulation time; only the last observation is kept. Duplicate/out-of-order ticks are refused as temporal evidence without overwriting state. Missing/empty scanner evidence never implies clearance. Turning more than 2 degrees in a proposed control makes the range trend abstain; a different reflector could still account for apparently constant bearings, hence these are *warnings*, not proofs.

`OBSERVED_CLEAR` means only **no hit in the reported scanner fan**; it is not an aircraft-clearance certificate. No real wind compensation, no solid-body geometry, no predicted physical trajectory, and no detailed terrain knowledge are inferred. Risk names: `UNKNOWN`, `OBSERVED_CLEAR`, `CAUTION`, `CRITICAL`. Existing GPWS remains advisory; this probe is *also advisory*.

## Native qualification

Run from package root:

```sh
REXX_PATH="$PWD/src${REXX_PATH:+:$REXX_PATH}" rexx tests/test_preflight450.rex
REXX_PATH="$PWD/src${REXX_PATH:+:$REXX_PATH}" rexx tests/test_preflight_stress450.rex
```

- v0.1 original regression: 16/16 PASS under r13938, reconstructed from the immutable GitHub Autobuild submission 20261210T193705Z-CHATGPT-slam450-safetyprobe-8c45e1.
- v0.2 focused suite: **38/38 PASS**, including sensor-on/off, distinct aircraft instances, terrain and sea approach, time ordering, observed closure and abstention when turning.
- v0.2 deterministic three-pilot stress: **3,617/3,617 PASS across 900 observed turns**.
- `integration.json` declares both native tests. Evidence output and source hashes in `evidence/native_r13938.log` and `SHA256SUMS`.

**Boundary:** the screenshot captions from Sonnet's v0.92 crashes do not include the raw historical scanner/altimeter streams. Synthetic test situations are therefore illustrative, **not** a verified replay of those actual incidents. Only a replay of the original sensor trace, with sensor ON/OFF states and timestamps, could establish whether a warning would have appeared before a crash. This is a standalone class; grid-emulator MI/service failover qualification is not relevant until it is deliberately deployed as an MI service.

## Source provenance

Uses the current estate's scanner-field contract (`Slam450Gpws.cls` in `oorexx_slam450_v0.92`) but does not duplicate its GPWS controller or maths/physics engine. The accepted PowerSLAM geometry, the latest SLAM450 development submission and other estate components remain unmodified. Native runtime testing is performed with the user-supplied interpreter, not a pure Python model or a synthetic Rexx parser.

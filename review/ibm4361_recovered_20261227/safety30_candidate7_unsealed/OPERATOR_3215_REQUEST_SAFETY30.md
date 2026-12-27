# Safety30 candidate2 — IBM 3215 physical REQUEST / attention experiment

This candidate tests the hypothesis that the silent MVT loop is polling the selected 3215 console for an operator/device attention condition.

The IBM 3215 REQUEST key does **not** directly modify guest storage. It creates an unsolicited device attention condition. With I/O interruptions disabled, System/370 `TEST I/O` can retrieve that condition synchronously: CC1 and a CSW at absolute location X'40' whose unit-status byte contains ATTENTION X'80'.

The sealed Safety29/Safety30-candidate1 3215 had connected/read/write behavior but no unsolicited attention state. Candidate2 adds a durable `attentionPending` state and explicit physical-operator actions.

`run_mvt_operator_request.sh` attaches the exact Jay Maynard MVT seven-DASD topology and 3215, then presses the emulated physical REQUEST key once at a configurable guest instruction count (default 1,000,000). The action is logged as `OPERATOR_REQUEST`; no guest memory or MVT control block is directly changed. Subsequent SIO/TIO/TCH evidence shows whether the guest consumes the attention and leaves the periodic loop.

Example:

```sh
./run_mvt_operator_request.sh /path/to/TURNKEYMVTJAY1\(1\).zip evidence/mvt_operator_request.log 12h 3000000 100000 1000000
```

Candidate only. Do not seal until the full interrupt/status/freeze contract is qualified.

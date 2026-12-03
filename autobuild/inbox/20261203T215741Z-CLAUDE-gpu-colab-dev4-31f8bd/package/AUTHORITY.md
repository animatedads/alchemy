> **0.1-dev2 (Claude, Opus 5.5):** this interface is now implemented inside the
> package by `ColabGpuProvider` on `oorexx_gpu_provider_kit`, `ColabSessionControl`
> and `bin/colab_worker.rex`. See README "Why 0.1-dev2" for the mapping. The
> text below is ChatGPT's original specification (0.1-dev1), kept as the
> requirement the implementation answers to.

# Named Colab session authority boundary

The adapter is not a replacement for Job-to-Node, WLU, Storage Fabric, Secret Broker, or Remote Compute MU. That existing controller selects/leases a real named Colab runtime with an exact workload requirement and entitlement. It owns durable dispatch identity, resource reservation, worker process budget/lifecycle, session release, and final commit.

Authority constructor dependency:
- begin(task,id): atomic, durable exact request fingerprint binding. Reject unsupported placement/quota before dispatch. Return DISPOSITION=EXISTING with SNAPSHOT for existing exact ID, or DISPOSITION=DISPATCH with a valid exclusive named SESSION, unique lowercase alphanumeric NAMESPACE of 8-64 chars, and HARD_BUDGET_BOUND=YES only when real authority can enforce the declared requirement. No secrets in permit. Claim must persist before possible effects.
- launch(task,id,permit,factory): durable, fenced, asynchronous managed ooRexx worker launch. Persist launch identity before side effect, return authoritative queued/running snapshot. Execute bin/colab_worker.rex as the r13704+ worker with authority-owned private paths; do not launch Python. Factory is composition metadata/fixture route, not the request fingerprint. A test fixture may run ColabGpuWorker directly, never claim LIVE. If launch result is unknown use exact reconciliation.
- lookup(task,id,timeoutSeconds): verify binding, non-dispatching status, bounded timeout.
- uncertain(task,id,code): reconcile attempted dispatch after ambiguous launch or inability to honour a claimed permit; retain reservation until release confirmed. No blind resubmit.
- cancel(task,id): idempotent authority cancellation and actual session cleanup; no terminal CANCELLED just because a signal was sent.
- quota(): authoritative quota Directory as defined by common Gpu contract. Colab native account balance and hourly consumption are in compute units. Seconds are UNKNOWN unless verified separately.

Worker observation envelope: ID, STATUS=UNCOMMITTED_OBSERVATION, EVIDENCE Directory (DEVICE_KIND, DEVICE_NAME, GPU_SECONDS, ACTUAL_PRECISION, METER_SOURCE, CHARGED_SECONDS, VRAM_BYTES, SESSION, ENDPOINT, RESULT of typed tensors). Launch path is private, bounded. Authority must independently verify exact identity, output dtype/shape and bytes/digest, confirm cleanup/lease release, verify evidence of actual accelerator execution and durable Storage Fabric commit, and settle actual usage before returning authoritative SUCCEEDED. If output receipt or launch is uncertain, do not repeat effects. Provider result includes RECEIPT and actual precision, as required by core v0.1-dev2. Named session owner deallocates; worker socket disconnect is not deallocation.

A Colab library execute timeout in the inspected release is an idle-message limit. It is not a hard limit on kernel residence, charging or runtime. Process termination alone also does not prove the remote kernel stopped. Production authority must establish an appropriate enforceable budget plus actual session teardown; if it cannot, reject before dispatch. This package intentionally does not fabricate such a binding. The first real test is an independently authorised bounded named-session canary followed by observed release and actual provider usage.

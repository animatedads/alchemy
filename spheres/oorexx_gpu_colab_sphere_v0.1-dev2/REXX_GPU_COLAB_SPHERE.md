# Rexx GPU Colab sphere v0.1-dev2

Architecture: Tom Dyer. Coding: ChatGPT (0.1-dev1); Claude (Opus 5.5), owner from 0.1-dev2. Python bridge: Josep Maria Blasco.

## ownership
Architecture Tom Dyer. ChatGPT wrote 0.1-dev1 (transport, kernel, operation, fixtures). Claude (Opus 5.5) owns the package from 0.1-dev2 on Tom's instruction (3 Dec 2026); ChatGPT moved to Hugging Face.

## scope
A script gives .Gpu a GpuTask; the provider allocates a Colab session for the job, runs it through the resident library transport, releases the session with confirmation, and commits a verified result. The script never names a session, GPU or Python.

## authority
ChatGPT's AUTHORITY.md interface is implemented in 0.1-dev2: kit journal (exact binding), detached r13704+ worker, kit status (LOST never resubmitted, budget kill), CANCELLED only after confirmed release, quota from colab_cli consumption info plus the owner's ledger.

## session
Replaces the estate runner oorexx_colab_job. Allocation calls google-colab-cli's own `new` through the bridge. Release calls the library `stop`, then requires the endpoint to be gone from list_assignments; if not, unassigns the recorded endpoint directly and checks again. The CLI's own stop does nothing when the local record is missing. Reaper releases only sessions this provider started.

## worker
Order: session name recorded before allocation; allocate; endpoint recorded; execute; release and confirm whatever happened; outcome last. SUCCEEDED only with a confirmed release; otherwise FAILED RELEASE_UNCONFIRMED with no result.

## execution
ChatGPT's typed library calls: no .py uploaded, hex-quoted strings (no injection), CUDA required, GPU model and VRAM checked, TF32 off (EXACT), CUDA events around the matmul in one request. 0.1-dev2: FLOAT32 inputs as exact canonical bytes via torch.frombuffer; output returned as values and as the VM's bytes.

## receipts
The provider checks every output value against the VM's bytes and hashes the bytes with the estate crypto package before committing; any mismatch FAILS OUTPUT_INTEGRITY. Storage Fabric not bound: RECEIPT is LOCAL-VERIFIED and says so.

## quota
Compute-unit balance, hourly rate and assignment count from colab_cli. CHARGED_SECONDS is UNKNOWN (no per-session charge reported). Session seconds, including failed jobs, go to the owner's daily ledger.

## interpreters
Provider class runs on r13196. Worker and control program need ooRexx r13704+ with Josep Maria Blasco's ooRexx/Python bridge and google-colab-cli in the bridge's Python (worker_rexx in the config).

## qualification
test_colab.rex 33 PASS (ChatGPT's, adapted). test_provider.rex 49 PASS (whole lifecycle, FIXTURE). test_release_library.rex 6 PASS (real colab_cli stop code). Lint clean. No live Colab run yet: CODEX-PC REQ-00007687 (named-session canary), then the full lifecycle.

## limits
EXACT FLOAT32 only; FLOAT64 needs its own receipt check. Inline tensors up to 65,536 elements. No Storage Fabric. Not yet live.

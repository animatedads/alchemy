# Rexx GPU Colab sphere v0.1-dev4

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
Order: session name and the account's assignments (endpoints_before.txt) recorded before allocation; allocate; endpoint recorded; execute; release and confirm whatever happened; outcome last. SUCCEEDED only with a confirmed release; otherwise FAILED RELEASE_UNCONFIRMED with no result. 0.1-dev3: if allocation fails, the endpoint is looked up in colab_cli's session store, else the account's assignments are compared with the list taken before; release is confirmed only with proof, and an endpoint that appeared but cannot be proved the job's is reported as SUSPECT_ENDPOINTS and never unassigned automatically. A worker condition after allocation still releases the session.

## execution
ChatGPT's typed library calls: no .py uploaded, hex-quoted strings (no injection), CUDA required, GPU model and VRAM checked, TF32 off (EXACT), CUDA events around the matmul in one request. 0.1-dev2: FLOAT32 inputs as exact canonical bytes via torch.frombuffer; output returned as values and as the VM's bytes.

## receipts
The provider checks every output value against the VM's bytes and hashes the bytes with the estate crypto package before committing; any mismatch FAILS OUTPUT_INTEGRITY. Storage Fabric not bound: RECEIPT is LOCAL-VERIFIED and says so.

## quota
Compute-unit balance, hourly rate and assignment count from colab_cli. CHARGED_SECONDS is UNKNOWN (no per-session charge reported). Session seconds, including failed jobs, go to the owner's daily ledger.

## interpreters
Provider class runs on r13196. Worker and control program need ooRexx r13704+ with Josep Maria Blasco's ooRexx/Python bridge and google-colab-cli in the bridge's Python (worker_rexx in the config). On Tom's workstation: source /home/hc3/alchemy-autobuild/rexxenv.sh, which puts /opt/oorexx-5.3.0-beta-17d0d8c/bin first on PATH; python.cls is found through PATH, so calling the beta rexx by absolute path without it fails with 'Could not find file python.cls'.

## qualification
test_colab.rex 33 PASS (ChatGPT's, adapted). test_provider.rex 58 PASS (whole lifecycle, FIXTURE, incl. orphaned assignment). test_release_library.rex 6 PASS (real colab_cli stop code). test_live_standin.rex 34 PASS: the LIVE code path end to end through the real bridge and real colab_cli, with only Google's client and the VM stood in. Lint clean. No real Colab run yet: CODEX-PC canaries pending.

## standin
tests/standin/sitecustomize.py replaces only Google's side: colab_cli's network client and the VM's Jupyter kernel, whose 'GPU' is plain Python arithmetic named 'STANDIN T4 (CPU test double, not a GPU)'. Active only when REXX_GPU_COLAB_STANDIN is set; HOME is a scratch directory, so the real colab-cli config is never touched. It is Python because what it replaces is Python. It found four defects before any compute unit was spent: .DateTime~now in ChatGPT's transport quota, None arriving as .nil from the bridge, outputs written as 19.0 (managed canary would have failed a correct run), and a false release confirmation after a failed allocation.

## live runs
First live runs on Tom's PC (3 Dec 2026, CODEX-PC): (1) google-colab-cli was not in the bridge's Python; Tom installed 0.8.0 with pip --user into /usr/bin/python3. (2) ChatGPT's named_session_canary.rex used `use strict arg` and failed on its command line (Error 40.3); one T4 session was created and stopped in 5 s, balance unchanged (240.00). (3) test_live_standin.rex moved HOME to a scratch directory, which also hid the pip --user install. 0.1-dev4: the examples parse their command line; run.sh keeps PYTHONUSERBASE on the real user site; the stand-in test runs the named-session example as the live brief does; a FIXTURE 'crash' behaviour proves the worker releases the session after an unexpected condition.

## limits
EXACT FLOAT32 only; FLOAT64 needs its own receipt check. Inline tensors up to 65,536 elements. No Storage Fabric. Not yet live.

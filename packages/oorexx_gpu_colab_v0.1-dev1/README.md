# ooRexx GPU — Colab library adapter v0.1-dev1

Architecture: Tom Dyer. Implementation: ChatGPT. Lane: rexx-gpu.
Dependency: oorexx_gpu_v0.1-dev2 (accelerator kinds and precision).

**Credentialed live Colab test: NOT RUN.** This increment provides the native application-facing provider, worker and actual resident-library transport to an already authorised named Colab session. The provider's production admission/launch/storage bindings are still required. It cannot allocate or buy a GPU itself. A fixture is not live evidence.

## No Python workload scripts

All workload logic, operations, error handling, submission, and output interpretation are ooRexx. The worker uses Josep Maria Blasco's upstream ooRexx/Python bridge (`::requires "python.cls"`), and calls `.py~import("colab_cli.runtime")`, the actual library object, not the CLI's Python entrypoint. Its `execute_code` Jupyter protocol transports individual typed library-call expressions and bound object references to the remote interpreter, where PyTorch/CUDA already run. No uploaded .py file, subprocess Python, shell-based Python invocation, or custom Python module. The remote language is unavoidable at that library's kernel protocol boundary, not a workload program being called from Rexx.

The isolated worker must run ooRexx r13704+ with the upstream bridge installed. The provider classes and offline tests run on 5.3.0 r13196. For that older runtime the alternative `ColabForeignTransport.cls` uses Alchemy Foreign Runtime v0.22.6 (`.ForeignPython~import`) and was exercised through actual resident CPython with standard-library Mock objects, not real Colab. Do not load both bridges into the same process; use the one configured for the worker.

Source inspected: googlecolab/google-colab-cli revision 5448102f77f977ce64cfae71627943246831fc94; upstream bridge 11020abea554d6392e2f27c3cd50b7be3ad102e3. These are observed API baselines, not claims of installed or live-tested package versions. Installed-library capability/version and credential checks are a deployment preflight; upstream CLI internals are not a stable public SDK. A compatible installed colab_cli and jupyter-kernel-client are required in the exact resident Python environment.

## Rexx programming surface

```rexx
gpu=.Gpu~new(provider) /* configured placement can also supply default */
a=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
b=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
inputs=.directory~new
inputs["A"]=a; inputs["B"]=b
task=.GpuTask~new("matrix.matmul@1",inputs,.array~of("C"),20,.directory~new,"ANY_GPU")
job=gpu~submit(task,"job-001")
job~wait(120)
if job~state=="SUCCEEDED" then say job~result["C"]~payload[1]
::requires "Gpu.cls"
```

Internally the worker uses the remote resident refs in Rexx:
```rexx
torch=kernel~module("torch")
cuda=torch~get("cuda")
available=cuda~invoke("is_available")~value
name=cuda~invoke("get_device_name",.array~of(0))~value
```
Tensor creation, dtype/device, shape, precision policy, CUDA events, matmul, synchronization, CPU transfer and tolist are managed as individual library calls. CUDA events bookend the matmul within **one** kernel execute request (not separated by network round trips). Only CUDA tensors and CUDA-measured output are eligible. Remote application code is not accepted via GpuTask.

Initial operation: matrix.matmul@1, two positive rank-2 FLOAT32/FLOAT64 inline tensors, matching dtype and inner dimension, 65,536 elements max per input/output. EXACT required; highest float32 matmul policy prevents implicit TF32. Artifact-backed inputs and other operations await Storage Fabric integration. Session is dedicated/exclusive because this operation sets remote precision policy. Model ANY/ANY_GPU or exact T4/L4/G4/A100/H100/NVIDIA_*; compare observed CUDA device name and actual VRAM before creating tensors.

## Actual operation / managed ownership

`ColabGpuProvider` inherits GpuProvider. Its constructor uses a configured factory whose executionMode is LIVE or FIXTURE and an injected authoritative controller. Authority methods are documented in AUTHORITY.md. Submit validates operation before admission and requests detached worker launch; status and cancel use the authoritative binding. The application does not load Python. The production launcher executes `rexx bin/colab_worker.rex REQUEST_JSON PRIVATE_OBSERVATION_FILE` using the newer worker interpreter; it is an ooRexx program. It connects to the leased named session and writes an **UNCOMMITTED_OBSERVATION**, not SUCCEEDED. The authoritative controller verifies result and release, commits to Storage Fabric, updates sequence and settles reservations.

`examples/request.example.json` is just the wire shape; it is not an authorised permit. The launcher must create the file from actual authorities. No default fake or hardcoded admission. Lost transport, timeout or commit ambiguity stays unresolved; no re-execution. Provider does not invent GPU usage from Colab CCUs or claim that an idle timeout is a GPU deadline. A hard budget permit must reflect real enforceable admission; standard Colab alone has not established hard kernel/residency/billing enforcement.

For a first operator-authorised, already-leased named session, `examples/named_session_canary.rex SESSION UNIQUE_NAMESPACE MAX_GPU_SECONDS` exercises the real library transport directly. This canary is not a managed job or committed result; the lease owner is responsible for actual budget enforcement and release. It checks C=19,22,43,50 and prints observed device and CUDA-event seconds. The example **does not create a session**. Control-plane allocation and release remain in the existing Colab/Remote Compute MU estate, not this new workload layer.
On r13196 with Alchemy Foreign Runtime installed, use `examples/named_session_canary_foreign.rex` with the same three arguments. Neither canary has yet been run on real Colab.

## Qualification
- Native interface fixture: 39 assertions on 5.3.0 r13196.
- Resident ForeignPython bridge: 5 assertions on 5.3.0 r13196, actual standard-library mock invocation and structured outputs.
- Upstream r13704+ transport/worker: authored against upstream API, cannot execute on available r13196; no native qualification claimed for that path.
- Actual credentialed runtime: not tested; no GPU minutes consumed.

For offline core: `REXX_PATH="$PWD/src:$GPU_ROOT/src" rexx tests/test_colab.rex`.
For resident bridge test add Foreign Runtime rexx path and compiled native libraries and run `rexx tests/test_resident_bridge.rex`.

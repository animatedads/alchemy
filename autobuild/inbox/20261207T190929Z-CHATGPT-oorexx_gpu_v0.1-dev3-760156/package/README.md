# Alchemy ooRexx GPU interface v0.1-dev3

Architecture: Tom Dyer. Implementation: ChatGPT. Lane: rexx-gpu.
Baseline: ooRexx 5.3.0 r13196.

**Scope:** provider-independent executable ooRexx accelerator class contract and deterministic conformance fixtures. Neither Colab nor Hugging Face is implemented or claimed to work with this release. No credentials, cloud deployment, allocation or spending take place. The fixture is opt-in and labelled FIXTURE.

Application code constructs native ooRexx tensors, artifact references and tasks, not Python sources, CLI commands, REST requests or Gradio parameter lists. The composition root binds a provider. No silent or live CPU fallback; explicitly opted-in CPU reference fixtures are supported.

```rexx
/* provider is supplied by the application composition root. */
gpu = .Gpu~new(provider)
a = .GpuTensor~new("FLOAT32", .array~of(2,2), .array~of(1,2,3,4))
b = .GpuTensor~new("FLOAT32", .array~of(2,2), .array~of(5,6,7,8))
inputs = .directory~new
inputs["A"] = a
inputs["B"] = b
task = .GpuTask~new("matrix.matmul@1", inputs, .array~of("C"), 20)
job = gpu~submit(task, "example-matmul-001") /* persist this unique ID before submit */
job~wait(120)
if job~state == "SUCCEEDED" then do
  c = job~result["C"]
  say c~payload[1] c~payload[2] c~payload[3] c~payload[4]
end
else say job~state
::requires "Gpu.cls"
```

The same source is used for either live provider; only composition changes.
The expected matrix is 19 22 43 50. That result is not evidence of real GPU execution by itself.

## API

| Class | Constructor / messages |
|---|---|
| Gpu | new([provider [, allowFixture=.false]]); configureDefault(provider) (class); capabilities; quota; submit(task, requestId); attach(task, requestId [, statusTimeout=10]) |
| GpuTensor | new(dtype, shapeArray, payload); dtype; elements; shape; payload |
| GpuArtifact | new(storageObjectId, sha256, bytes, mediaType); objectId; sha256; bytes; mediaType |
| GpuTask | new(operation, inputsDirectory, outputNamesArray, maxGpuSeconds [, parametersDirectory [, model="ANY" [, minVramBytes=0]]]); operation; inputs; outputs; parameters; maxGpuSeconds; model; minVramBytes; computePrecision |
| GpuJob | id; state; terminal; refresh([statusTimeout=10]); wait(timeoutSeconds [, pollSeconds=1]); cancel; evidence; result |
| GpuProvider | abstract id; executionMode; capabilities; quota; submit(task, requestId); status(requestId, task, timeoutSeconds); cancel(requestId, task) |

A job handle is returned for asynchronous operation. wait returns the job, not a boolean; expiry does not imply cancellation. Result access before verified SUCCEEDED is rejected. A submit exception is potentially ambiguous: persist the request ID, attach using that ID and exact original task, do not generate a fresh ID or blindly retry. Read the provider contract before writing an adapter.

Run offline qualification: `REXX_PATH="$PWD/src" rexx tests/test_contract.rex`.

See PROVIDER_CONTRACT.md for the task, lifecycle, quota and acceptance contracts. No attempt has been made to represent Colab or ZeroGPU as permanent RexxOS nodes.

## dev2 — Intel accelerator and common placement compatibility
- LIVE DEVICE_KIND is GPU, NPU or MATRIX_ENGINE, never plain CPU.
- ANY means any qualified accelerator; ANY_GPU is specifically GPU. Exact model tokens remain hard requirements.
- Task parameter COMPUTE_PRECISION is EXACT by default, or explicit BF16, FP16 or INT8. SUCCEEDED must report ACTUAL_PRECISION equal to the parameter; the declared input/output dtype remains unchanged.
- A configured composition root can bind an accelerator-placement composite using .Gpu~configureDefault(provider); all ordinary applications can then use .Gpu~new without naming a provider. No implicit config/environment scan or failover is introduced inside Gpu.cls.
- module_version and module_lastChanged available at class and instance level. Removed private method modifier and special RESULT variable collision.

Intel hardware result and 108 assertions were reported by Claude in REQ-00007411; these tests here are independent interface fixtures only (81 assertions). No Intel hardware qualification is asserted by this package.

## dev3 — sandbox reference execution

CPU success is allowed only in explicit FIXTURE mode with TEST_FALLBACK=CPU_REFERENCE, EXACT, ANY, zero minimum VRAM, zero GPU_SECONDS and CHARGED_SECONDS, and CPU_WALL_SECONDS with METER_SOURCE=CPU_REFERENCE_WALL. Never live accelerator qualification.
The optional placement dev3 CPU reference provider uses estate Maths; the core does not implicitly install or select it.

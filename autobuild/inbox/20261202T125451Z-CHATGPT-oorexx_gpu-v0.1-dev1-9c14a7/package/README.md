# Alchemy ooRexx GPU interface v0.1-dev1

Architecture: Tom Dyer. Implementation: ChatGPT. Lane: rexx-gpu.
Baseline: ooRexx 5.3.0 r13196.

**Scope:** provider-independent executable ooRexx class contract and deterministic conformance fixtures. Neither Colab nor Hugging Face is implemented or claimed to work with this release. No credentials, cloud deployment, allocation or spending take place. The fixture is opt-in and labelled FIXTURE.

Application code constructs native ooRexx tensors, artifact references and tasks, not Python sources, CLI commands, REST requests or Gradio parameter lists. The composition root binds a provider. No silent CPU fallback.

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
| Gpu | new(provider [, allowFixture=.false]); capabilities; quota; submit(task, requestId); attach(task, requestId [, statusTimeout=10]) |
| GpuTensor | new(dtype, shapeArray, payload); dtype; elements; shape; payload |
| GpuArtifact | new(storageObjectId, sha256, bytes, mediaType); objectId; sha256; bytes; mediaType |
| GpuTask | new(operation, inputsDirectory, outputNamesArray, maxGpuSeconds [, parametersDirectory [, model="ANY" [, minVramBytes=0]]]); operation; inputs; outputs; parameters; maxGpuSeconds; model; minVramBytes |
| GpuJob | id; state; terminal; refresh([statusTimeout=10]); wait(timeoutSeconds [, pollSeconds=1]); cancel; evidence; result |
| GpuProvider | abstract id; executionMode; capabilities; quota; submit(task, requestId); status(requestId, task, timeoutSeconds); cancel(requestId, task) |

A job handle is returned for asynchronous operation. wait returns the job, not a boolean; expiry does not imply cancellation. Result access before verified SUCCEEDED is rejected. A submit exception is potentially ambiguous: persist the request ID, attach using that ID and exact original task, do not generate a fresh ID or blindly retry. Read the provider contract before writing an adapter.

Run offline qualification: `REXX_PATH="$PWD/src" rexx tests/test_contract.rex`.

See PROVIDER_CONTRACT.md for the task, lifecycle, quota and acceptance contracts. No attempt has been made to represent Colab or ZeroGPU as permanent RexxOS nodes.

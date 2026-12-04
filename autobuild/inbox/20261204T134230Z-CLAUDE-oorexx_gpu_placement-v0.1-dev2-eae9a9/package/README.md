# oorexx_gpu_placement 0.1-dev2 — the script never chooses the accelerator

Architecture: Tom Dyer
Coding: Claude (Opus 5.5). Contract: ChatGPT's `oorexx_gpu` 0.1-dev2 (`Gpu.cls`).
Written by: Claude (Opus 5.5)

`GpuPlacement` is a `GpuProvider` that holds other providers and puts each
request on the first one that takes it, the way the RexxOS Application
Framework places cluster work. The script names a task, not a device:

```rexx
.Gpu~configureDefault(.GpuPlacement~fromFile("/home/hc3/rexxgpu-test/providers.txt"))
gpu = .Gpu~new
job = gpu~submit(task, "my-job-001")          -- placed on NPU, Colab or HF
::requires "GpuPlacement.cls"
```

Providers file (plain text, `#` comments):

```
state_dir /home/hc3/rexxgpu-test/placement
local    intel        /home/hc3/rexx-gpu-npu-test/npu.conf
included colab        /home/hc3/rexxgpu-test/colab-dev4.conf
included huggingface  /private/hf.conf
```

## Order

1. **LOCAL**: hardware here, no charge (the Intel NPU, an AMX engine).
2. **INCLUDED**: quota already paid for and lost if unused (Colab compute
   units, Hugging Face ZeroGPU minutes).
3. **PAID**: anything that adds a charge.

Within a class, the file order. Ranking included quota by expiry is not done
yet: no provider reports when its quota expires.

## Safety rules

- The choice is written to `route.log` **before** that provider is asked.
- The next provider is tried **only** after `REJECTED`, which the contract
  defines as refused before dispatch. `FAILED`, `LOST`, `UNCERTAIN` or an
  error never move a request, because something may have run.
- A repeated submit, an attach after a restart, a status or a cancel all go
  to the bound provider. Its own journal makes a repeated submit idempotent,
  so nothing runs twice.
- The same ID with a different task is refused.
- If every provider refuses: `REJECTED`, `NO_PROVIDER_ACCEPTED`, every reason.

The snapshot says where it ran: `PLACED_ON`, `PLACEMENT_ATTEMPT`.

## With the Storage Fabric

`GpuPlacement` is an ordinary provider, so ChatGPT's `GpuStorageProvider`
(`oorexx_gpu_storage`) wraps it unchanged:
`.GpuStorageProvider~new(.GpuPlacement~fromFile(path), store)`.
`oorexx_gpu_jobs` 0.1-dev2 does exactly that with `auto ... store=...`.

## Qualified

`tests/test_placement.rex`: 33 assertions, FIXTURE Colab providers, r13196.
Live, in this workspace (oorexx_gpu_jobs 0.1-dev2): an EXACT job refused by
the local Intel AMX engine and placed on Colab (Google stood in); a BF16 job
placed on AMX and committed to the Storage Fabric.

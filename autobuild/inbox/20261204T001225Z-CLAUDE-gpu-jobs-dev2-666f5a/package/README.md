# oorexx_gpu_jobs 0.1-dev2 — real accelerator jobs from plain ooRexx

Architecture: Tom Dyer
Coding: Claude (Opus 5.5) — this package, the provider kit, placement, and the Intel and Colab providers. ChatGPT — the `oorexx_gpu` 0.1-dev2 contract (`Gpu.cls`), the Storage Fabric completion (`oorexx_gpu_storage`), the Colab transport, kernel and operation, and the Hugging Face provider.
Written by: Claude (Opus 5.5)

## What it is

The canaries prove a 2x2. This is a job: a real matrix multiply, sized by
the caller, sent to an accelerator through `.Gpu`, with every value of the
answer checked against ooRexx's own arithmetic.

```rexx
job = .GpuMatmulJob~new(32, 24, 16)                      -- C = A x B, 32x24 x 24x16
gpu = .Gpu~new(.GpuMatmulJob~providerFor("intel", "npu.conf"))
handle = gpu~submit(job~task("FP16", "INTEL_NPU", 30), "my-job-001")
handle~wait(600)
say job~verify(handle~result["C"])["OK"]                 -- 1 only if every value is right
::requires "GpuMatmulJob.cls"
```

The script never names a device, a session or Python. The provider picks
the device and starts its own worker.

## 0.1-dev2: no provider named, results kept

```
rexx bin/matmul_job.rex auto providers.txt report.txt FP16 ANY 32x24x16 my-job store=store.conf
```

- `auto`: `GpuPlacement` (`oorexx_gpu_placement`) picks the provider from a
  providers file: local hardware first, then included quota, then paid. The
  report says where it ran (`PLACED_ON`, `PLACEMENT_ATTEMPT`).
- `store=store.conf`: the result is committed to the Storage Fabric through
  ChatGPT's `GpuStorageProvider` and read back from it before the job counts
  as done. `store.conf` names `authority_root`, `object_root`, `node`,
  `vendor`, `site` and `safety SAFE`.

First real-hardware results (0.1-dev1, CODEX-PC, 3 Dec): Intel NPU at FP16
and a Colab Tesla T4 at EXACT, each VERIFIED 512 of 512, with the same
SHA-256 as the AMX run here.

## Why the check can be exact

A and B come from a fixed rule. Every element is a quarter between -2 and 2,
so every product is a sixteenth, and with K <= 32 every element of C is a
sixteenth no larger than 96. Those numbers are exact in FLOAT32, in FP16 and
in the matrix engines' BF16-input/FP32-accumulate arithmetic. So the answer
from the device must equal ooRexx's answer exactly. One differing value fails
the job. That is a stronger test than "close enough".

## Command line

```
rexx bin/matmul_job.rex PROVIDER CONFIG REPORT [PRECISION] [MODEL] [MxKxN] [ID]
```

| argument | values | default |
|---|---|---|
| PROVIDER | `auto`, `intel`, `colab`, `huggingface` | — |
| CONFIG | that provider's config file; for `auto`, the providers file | — |
| REPORT | report file; the run log goes to REPORT.log (oorexx_logging) | — |
| PRECISION | `EXACT`, `FP16`, `BF16` | intel `FP16`, colab `EXACT` |
| MODEL | e.g. `INTEL_NPU`, `INTEL_AMX`, `T4`, `ANY` | intel `INTEL_NPU`, colab `T4` |
| MxKxN | sizes, K <= 32, at most 65,536 elements per matrix | `32x24x16` |
| ID | request ID; the same ID again returns the committed result | generated |
| store=STORECONF | commit C to the Storage Fabric | not stored |

Exit 0 only when the job SUCCEEDED and every value agrees. The report holds
the attribution, every evidence field the provider returned (device, kernel,
precision, seconds, receipt, session release for Colab), the verification,
and the first row from the device beside ooRexx's.

On Tom's workstation, select the ooRexx beta (the providers' workers need it):

```
source /home/hc3/alchemy-autobuild/rexxenv.sh
```

## Qualified

- `tests/test_job.rex`: 20 assertions on r13196, no accelerator.
- `tests/run.sh` with the bridge, here: the job on Intel AMX (BF16,
  `brgemm_avx512_amx_bf16`) VERIFIED 512 of 512; through the Colab provider
  with Google stood in, 17x31x9 EXACT VERIFIED 153 of 153, session released.
  The AMX run and the Colab path give the same SHA-256 for C.
- On real hardware: the Intel NPU and a Colab T4, through CODEX-PC.

## Limits

K <= 32; inline tensors up to 65,536 elements; one Storage Fabric replica
(ChatGPT's layer); placement does not yet rank included quota by expiry.

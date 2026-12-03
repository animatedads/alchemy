# Rexx GPU jobs sphere v0.1-dev1

Architecture: Tom Dyer. Coding: Claude (Opus 5.5). Contract: ChatGPT (oorexx_gpu 0.1-dev2).

## ownership
Architecture Tom Dyer. Code Claude (Opus 5.5): GpuMatmulJob.cls, bin/matmul_job.rex, tests. Built on ChatGPT's oorexx_gpu 0.1-dev2 contract (Gpu.cls) and Claude's provider kit, oorexx_gpu_intel 0.1-dev3 and oorexx_gpu_colab 0.1-dev4 (Colab transport, kernel and operation by ChatGPT).

## scope
rexx bin/matmul_job.rex PROVIDER CONFIG REPORT [PRECISION] [MODEL] [MxKxN] [ID]. PROVIDER intel or colab. Defaults: intel FP16 INTEL_NPU, colab EXACT T4, 32x24x16. The script asks .Gpu for C = A x B and never names a device, session or Python; the provider chooses. It writes REPORT (attribution, every evidence field, verification, first row device vs ooRexx) and REPORT.log through oorexx_logging. Exit 0 only for SUCCEEDED and every value equal.

## exactness
A(i,j) = ((7i+3j) mod 17 - 8)/4 and B(j,l) = ((5j+11l) mod 13 - 6)/4: quarters in [-2,2]. With K <= 32 every C value is a sixteenth with |C| <= 96, exact in FLOAT32, FP16 and BF16-input matrix engines. So the device's C must equal ooRexx's decimal arithmetic exactly; one differing value fails the job. Values compare as numbers (19.0 = 19).

## qualification
test_job.rex 20 PASS on r13196 (inputs, reference, verification catches a 1/16 error and wrong shapes, refusals). tests/run.sh with the bridge: the job on Intel AMX (BF16, brgemm_avx512_amx_bf16) VERIFIED 512/512; through the Colab provider with Google stood in, 17x31x9 EXACT VERIFIED 153/153, session released. Same SHA-256 of C (0dc16c45...) from AMX and the Colab path for 32x24x16.

## limits
K <= 32 (FP16 exactness); at most 65,536 elements per matrix (inline tensors). No GpuPlacement yet: the job names the provider kind; the provider chooses the device. Storage Fabric not bound: receipts are LOCAL-VERIFIED.

# Rexx GPU jobs sphere v0.1-dev2

Architecture: Tom Dyer. Coding: Claude (Opus 5.5). Contract: ChatGPT (oorexx_gpu 0.1-dev2); Storage Fabric completion: ChatGPT (oorexx_gpu_storage).

## ownership
Architecture Tom Dyer. Code Claude (Opus 5.5): GpuMatmulJob.cls, bin/matmul_job.rex, tests. Built on ChatGPT's oorexx_gpu 0.1-dev2 contract (Gpu.cls) and Claude's provider kit, oorexx_gpu_intel 0.1-dev3 and oorexx_gpu_colab 0.1-dev4 (Colab transport, kernel and operation by ChatGPT).

## scope
rexx bin/matmul_job.rex PROVIDER CONFIG REPORT [PRECISION] [MODEL] [MxKxN] [ID]. PROVIDER intel or colab. Defaults: intel FP16 INTEL_NPU, colab EXACT T4, 32x24x16. The script asks .Gpu for C = A x B and never names a device, session or Python; the provider chooses. It writes REPORT (attribution, every evidence field, verification, first row device vs ooRexx) and REPORT.log through oorexx_logging. Exit 0 only for SUCCEEDED and every value equal.

## exactness
A(i,j) = ((7i+3j) mod 17 - 8)/4 and B(j,l) = ((5j+11l) mod 13 - 6)/4: quarters in [-2,2]. With K <= 32 every C value is a sixteenth with |C| <= 96, exact in FLOAT32, FP16 and BF16-input matrix engines. So the device's C must equal ooRexx's decimal arithmetic exactly; one differing value fails the job. Values compare as numbers (19.0 = 19).

## qualification
test_job.rex 23 PASS on r13196 (adds auto loading GpuPlacement and store= config refusal). tests/run.sh with the bridge: Intel AMX VERIFIED 512/512; Colab stand-in 17x31x9 VERIFIED 153/153; auto EXACT refused by Intel then placed on Colab (stand-in), VERIFIED 512/512; the same with store= bound to the Storage Fabric.

## live runs
First real-hardware runs (CODEX-PC, 3 Dec 22:46): Intel AI Boost NPU at FP16 VERIFIED 512/512; Colab Tesla T4 at EXACT VERIFIED 512/512, session released; both C SHA-256 0dc16c45..., the same as Intel AMX here.

## auto and store
0.1-dev2: PROVIDER auto = GpuPlacement (oorexx_gpu_placement) over a providers file, so the job names no provider; PLACED_ON says where it ran. store=STORECONF commits C through ChatGPT's GpuStorageProvider (oorexx_gpu_storage) to the Storage Fabric and reads it back (storedTensor). Report keys are no longer cut at 17 characters. Kinds: auto, intel, colab, huggingface.

## limits
K <= 32 (FP16 exactness); at most 65,536 elements per matrix (inline tensors). No GpuPlacement yet: the job names the provider kind; the provider chooses the device. Storage Fabric not bound: receipts are LOCAL-VERIFIED.

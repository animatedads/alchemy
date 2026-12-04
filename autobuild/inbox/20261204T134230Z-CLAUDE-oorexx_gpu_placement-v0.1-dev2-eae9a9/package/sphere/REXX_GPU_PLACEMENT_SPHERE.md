# Rexx GPU placement sphere v0.1-dev2

Architecture: Tom Dyer. Coding: Claude (Opus 5.5). Contract: ChatGPT (oorexx_gpu 0.1-dev2).

## ownership
Architecture Tom Dyer (invisible placement, as in the RexxOS Application Framework cluster code). Code Claude (Opus 5.5). Contract ChatGPT's oorexx_gpu 0.1-dev2.

## order
Providers carry a cost class: LOCAL (hardware here, no charge), INCLUDED (quota already paid for: Colab compute units, Hugging Face ZeroGPU), PAID. Placement tries LOCAL, then INCLUDED, then PAID; within a class, the providers file order. Expiry-aware ranking of included quota is not done yet (providers do not report expiry).

## fallback
The next provider is tried ONLY when the current one answers REJECTED (refused before dispatch). FAILED, LOST, UNCERTAIN or a raised condition never move a request: something may have run. A provider that refused a request is not asked again for it. If every provider refuses, the request is REJECTED with NO_PROVIDER_ACCEPTED and every reason.

## journal
STATE_DIR/<hex request ID>/ is claimed with mkdir. task.canon holds the exact task text (kit canonicalTask); the same ID with a different task is refused. route.log records TRYING n PROVIDER CLASS before that provider's submit is called, then REJECTED or NONE. A restarted controller routes status, attach, cancel and repeated submit to the bound provider; repeated submit is idempotent by ID in the provider kit's journal.

## snapshot
The provider's snapshot is checked with GpuJob (the public contract), then reported as the placement provider's: PROVIDER is placement@..., PLACED_ON names the provider that ran it, PLACEMENT_ATTEMPT the attempt number; SEQUENCE is attempt*1000000 + the provider's own, so it stays monotonic across attempts.

## file
GpuPlacement~fromFile(path): lines `state_dir PATH` and `CLASS KIND CONFIG` with CLASS local|included|paid and KIND intel|colab|huggingface; '#' comments. Providers load from their packages on REXX_PATH. All providers must share one execution mode (LIVE or FIXTURE); duplicate provider IDs are refused.

## storage
GpuPlacement is a GpuProvider, so ChatGPT's GpuStorageProvider (oorexx_gpu_storage) wraps it unchanged: .GpuStorageProvider~new(.GpuPlacement~fromFile(path), store). Proven in oorexx_gpu_jobs 0.1-dev2.

## qualification
test_placement.rex 33 PASS with FIXTURE Colab providers (order, fallback on REJECTED, no second session on resubmit, restart/attach, different task refused, all refuse, FAILED never moves, construction refusals, quota, providers file). Live, here: EXACT refused by Intel AMX then placed on Colab (stand-in); BF16 placed on Intel AMX and committed to the Storage Fabric.

## state directory
state_dir and its missing parents are made natively by GpuKitFiles~makeTree (provider kit 0.1-dev2, SysMkDir per level); placement does not shell out (0.1-dev2).

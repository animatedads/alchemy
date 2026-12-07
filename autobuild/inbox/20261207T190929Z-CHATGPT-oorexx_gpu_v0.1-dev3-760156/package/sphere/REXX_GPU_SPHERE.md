# Rexx GPU sphere v0.1-dev3

Architecture: Tom Dyer; implementation: ChatGPT.

## scope
Native ooRexx application interface; no provider-specific Python, shell, HTTP or Gradio logic at caller boundary. No live adapter in dev1.

## composition
Explicit provider or configured default placement composite. No provider-specific application code. ANY admits GPU, NPU, MATRIX_ENGINE; ANY_GPU requires GPU. No live CPU fallback; explicit CPU reference fixture only.

## tasks
Versioned allowlisted operations, typed inputs, outputs, explicit maxGpuSeconds, model, VRAM and compute precision EXACT/default or BF16, FP16, INT8. Provider checks hard eligibility before dispatch.

## tensor
Typed row-major tensor, finite numeric inline arrays or a Storage Fabric object ref; canonical contiguous little-endian binary for artifacts, verified independently.

## identity
Persist canonical request identity before effectful submit. Same request ID with same task resolves existing dispatch; differing payload rejected. Ambiguous submission may only be reconciled with exact original ID and task; no blind retry.

## lifecycle
Status is provider-authoritative and sequenced; uncertain/lost and cancel requested are not terminal. Terminal success only after verified output commit. Wait expiration does not cancel.

## quota
Report real account metering source and reset window, limit/available/reserved/consumed/charged seconds or UNKNOWN; observation is not admission. Explicit GPU budget and WLU reservation before dispatch; separate GPU seconds from billing and queue time.

## evidence
Truthful GPU/NPU/MATRIX_ENGINE kind, observed device, positive bounded accelerator seconds, actual precision matching task, separate charge, measured evidence and verified receipt. Real engaged kernel evidence, not merely device availability.

## integration
Existing authoritative services retain placement, lease, entitlement, secret, durability and reconciliation roles; do not create competing control plane. Reuse Colab Job v0.3-dev1 and HF Space Job v0.3-dev1.

## acceptance
Same matrix multiply on both actual authorised accounts: expected 19,22,43,50; observe device execution, usage before/after, exact identities and digest receipt, negative tests and verified release. Fixture acceptance alone cannot qualify either provider.

## placement
Composition root installs placement composite; hard eligibility before local / expiring allowance / paid ranking and authoritative admission. Persist provider binding before effects; no blind failover.

## CPU reference fixture

CPU success is allowed only in explicit FIXTURE mode with TEST_FALLBACK=CPU_REFERENCE, EXACT, ANY, zero minimum VRAM, zero GPU_SECONDS and CHARGED_SECONDS, and CPU_WALL_SECONDS with METER_SOURCE=CPU_REFERENCE_WALL. Never live accelerator qualification.

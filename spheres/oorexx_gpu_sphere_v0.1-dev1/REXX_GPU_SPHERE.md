# Rexx GPU sphere v0.1-dev1

Architecture: Tom Dyer; implementation: ChatGPT.

## scope
Native ooRexx application interface; no provider-specific Python, shell, HTTP or Gradio logic at caller boundary. No live adapter in dev1.

## composition
Provider is explicitly bound; same ooRexx application task for both. GPU is hard requirement. Never silently fall back to CPU. FIXTURE mode needs opt-in and is not live acceptance.

## tasks
Versioned allowlisted operations, typed inputs, output names, explicit maxGpuSeconds, model and VRAM constraints. Adapter validates operation signatures and allowlist; no arbitrary source or secret injection.

## tensor
Typed row-major tensor, finite numeric inline arrays or a Storage Fabric object ref; canonical contiguous little-endian binary for artifacts, verified independently.

## identity
Persist canonical request identity before effectful submit. Same request ID with same task resolves existing dispatch; differing payload rejected. Ambiguous submission may only be reconciled with exact original ID and task; no blind retry.

## lifecycle
Status is provider-authoritative and sequenced; uncertain/lost and cancel requested are not terminal. Terminal success only after verified output commit. Wait expiration does not cancel.

## quota
Report real account metering source and reset window, limit/available/reserved/consumed/charged seconds or UNKNOWN; observation is not admission. Explicit GPU budget and WLU reservation before dispatch; separate GPU seconds from billing and queue time.

## evidence
Successful job requires observed GPU name, positive bounded measured GPU time, meter source, distinct provider charge or UNKNOWN, and verified committed output receipt. Interface validates structure only; live acceptance needs independent evidence.

## integration
Existing authoritative services retain placement, lease, entitlement, secret, durability and reconciliation roles; do not create competing control plane. Reuse Colab Job v0.3-dev1 and HF Space Job v0.3-dev1.

## acceptance
Same matrix multiply on both actual authorised accounts: expected 19,22,43,50; observe device execution, usage before/after, exact identities and digest receipt, negative tests and verified release. Fixture acceptance alone cannot qualify either provider.

Authoritative package: oorexx_gpu_v0.1-dev1, PROVIDER_CONTRACT.md. Interface test evidence is fixture-only.

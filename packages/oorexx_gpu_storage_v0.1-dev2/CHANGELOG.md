# 0.1-dev2 — 2026-12-04

- Opt-in GpuStoragePipelineProvider for verified local Fabric artifact inputs.
- Exact original/translated task binding, preserved raw input snapshot, deterministic
  separate compute request ID, no replay and cancellation independent of original replica.
- Reuse native estate Foreign Runtime/OpenSSL SHA-256 without process-global switch.
- Old output-only API remains unchanged; artifact transport still materialises inline.

# 0.1-dev1 — 2026-12-03

- Common provider-neutral Storage Fabric completion gate for the current
  matrix providers, using the actual persisted Storage Fabric command
  authority and replica policy.
- Separate compute and storage commit, deterministic request binding,
  idempotent reattachment, independent physical byte verification,
  fixture/live distinction, typed artifact access, tamper refusal.
- Explicit single operator-designated SAFE local replica only. No real
  GPU or remote storage qualification.

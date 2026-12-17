# 0.1-dev5 — 2026-12-17

- Add a native `.GpuTask` to Job-to-Node request adapter with exact operation, precision, model and dedicated VRAM requirements.
- Add an external hard capability assessor using complete per-accelerator profiles; GPU and NPU facts cannot be combined across devices.
- Require a current zonal policy digest and preserve existing legal, jurisdiction, WLU and host resource requirements.
- Keep live provider reservation and remote dispatch as explicit integration gates; no GPU or residency qualification is implied.

# 0.1-dev4 — 2026-12-13

- Reuse existing native Atomic File FULL publication; remove journal mv/sync commands.
- Verify exact readback and owner-only file permissions, fail closed on incomplete durability evidence.
- Persist sibling claim marker before dispatch; refuse recreation if a marker survives its directory.
- Host native fixture and inherited tests use pinned estate dependencies; Crypto path updated to 0.8.6. No distributed durability claim.

# 0.1-dev3 — 2026-12-07

- Explicit CPU_REFERENCE last tier in FIXTURE only, after LOCAL and INCLUDED. Pure Alchemy Maths v0.21 matrix.matmul@1, EXACT FLOAT32 inline; model ANY, zero minimum VRAM. No fallback after possible dispatch. CPU wall time separate; zero accelerator seconds and charges. Never a live qualification.

# 0.1-dev2 — 2026-12-04

- Claude's published 0.1-dev1 remains unchanged. Preserve .GpuPlacement~fromFile,
  providers and PLACED_ON; explicit new authority configuration and empty root.
  Never reinitialize a dev1 journal.
- Native .GpuProvider composition: local-first and included-only selection.
- Exact request binding, persistent immutable route before single child
  dispatch, read-only planning, non-additive quota and per-route observation.
- Intel local, HF included and explicitly ineligible Colab included adapters.
- Fail-closed repeat, restart, uncertainty, cancellation and sequence checks;
  native real provider fixture composed with the actual Storage Fabric gate.

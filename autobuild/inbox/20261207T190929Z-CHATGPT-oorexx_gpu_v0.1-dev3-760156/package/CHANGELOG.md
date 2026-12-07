# 0.1-dev3 — 2026-12-07

- CPU success is allowed only in explicit FIXTURE mode with TEST_FALLBACK=CPU_REFERENCE, EXACT, ANY, zero minimum VRAM, zero GPU_SECONDS and CHARGED_SECONDS, and CPU_WALL_SECONDS with METER_SOURCE=CPU_REFERENCE_WALL. Never live accelerator qualification.

# Changes

## 0.1-dev2 — 2026-12-03
- Accept GPU, NPU and MATRIX_ENGINE with distinct truthful device evidence; plain CPU remains forbidden.
- Compute precision explicitly declared and verified; ANY_GPU constraint.
- Default composite-provider binding at the application composition root.
- Estate module version/date methods, no private method modifier, no RESULT variable collision.
- 81/81 native contract fixtures, including Intel compatibility shape.

## 0.1-dev1
- Native GPU interface and 66 fixture assertions.

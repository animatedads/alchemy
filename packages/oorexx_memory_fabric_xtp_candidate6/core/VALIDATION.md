# Validation — ooRexx Memory Fabric v0.1-dev9

Qualified 2026-10-08 against the supplied ooRexx 5.3.0 r13196 debug package.
The native memory-block connector was rebuilt against the supplied `oorexxapi.h`.

Environment qualification passes:

- memory.fabric/0.1
- object snapshot epoch semantics
- native MU memory-block connector
- provider lifecycle
- MI attachment/lifecycle fencing
- memory.fabric.paging/0.1 RexxOS large-page backing contract
- memory.fabric.sparse-array/0.1 arbitrary-ordinal multi-reader windows
- memory.fabric.horizon/0.1 live instance AT projection and selected-block event horizons
- memory.fabric.telemetry/0.1
- Memory Fabric -> Instrumentation Mesh v0.1-dev3 projection
- registered.job.economic/0.1
- multi-provider capacity planning
- registered.job.execution-context/0.1

Sparse-array qualification deliberately exercises two unprotected readers of the
same logical object at indexes separated by an enormous exact decimal distance.
Only the two requested resident windows consume logical resident capacity; the
gap is reference-only.  The suite also qualifies exact ordinal add/subtract,
per-cursor event horizons, overlap/adjacency coalescing, reader departure and an
80+ digit ordinal carry boundary without floating-point or dense Array indexing.

Instrumentation compatibility remains qualified against the Library baseline
`oorexx_instrumentation_mesh_v0.1-dev3`.  The integration is observational:
Memory Fabric owns authoritative facts and counters; Instrumentation Mesh owns
publication/history/query semantics.  Page payloads are never telemetry.

The dev9 horizon qualification verifies that enabling paging behaviour is an in-place instance projection: the reference and class identity remain unchanged before, during and after projection. `AT(20)` and `AT(199979)` do not emit movement requests for a `[1..200000]` selected block with distance 20; `AT(199980)` emits exactly one demand for `[200001..400000]`; later accesses reuse that outstanding demand; a second reader joins it; and the astronomically distant reader creates a separate demand without materialising the gap. Satisfaction plus window extension rearms the next horizon.

## v0.1-dev10 qualification

Qualified on Open Object Rexx 5.3.0 r13196 (64-bit internal test build supplied with the project) with Instrumentation Mesh v0.1-dev3 on the source path.

New qualification:
- adaptive horizon: 100,000 items/s * 100 ms * safety 2 => 20,000-item horizon, exact trigger at logical 180000 in a [1..200000] selected window;
- horizon remains silent before threshold and emits one coalesced demand at threshold;
- sparse backing: logical address above 10^80 with six 2 MiB DATA extents retains exactly 12 MiB physical backing;
- crunch elides the explicit astronomical HOLE descriptor, advances backing-map generation, and leaves a prior snapshot intact;
- transfer planning emits DMA_DATA / SYNTH_ZERO / RESOLVE_REFERENCE vectors instead of materialising a logically contiguous range.

Complete `tests/environment_test.sh` passed, including all dev1-dev9 regression coverage and the Instrumentation Mesh adapter.

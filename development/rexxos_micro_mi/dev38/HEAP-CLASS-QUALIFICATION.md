# µMI heap-class commissioning — 2026-12-15
Architecture: Tom Dyer. Implementation: ChatGPT. QEMU reduction experiments: MuSE.

Candidate only; no change to accepted dev37 package or transport v1. The native runner
is rebuilt in private scratch against the same accepted compiled interpreter archives.
Only its arena reservation changes (default 64 MiB retains original source).
No change to slot capacity (8 MiB), source/argument capacity (1 MiB each), worker
stacks, guest ROM or wire format. These are commissioning classes, not advertised
job scheduling guarantees. No fallback to a bigger heap, another accelerator or host Rexx.

| Class | Arena MiB | Initial test guest MiB |
|---|---:|---:|
| tiny | 4 | 32 |
| small | 8 | 32 |
| standard | 16 | 40 |
| extended | 32 | 56 |
| large | 64 | 96 |

Initial guest allocations are hypotheses (existing 85 MiB observed floor at 64 MiB
arena, plus headroom). ELF placement and allocator behaviour must be measured.
Failure is evidence; do not silently increase memory. Run from this directory:

```sh
DEV37=/absolute/path/to/accepted/packages/rexxos_micro_mi_v0.1-dev37
python3 -m py_compile mi-pool-test.py profile-pool-phases.py
for pair in '4 32' '8 32' '16 40' '32 56' '64 96'; do
    set -- $pair
    python3 mi-pool-test.py "$DEV37" --accel kvm --heap "$1" --ram "$2" --diagnostic-exit
    printf 'heap=%s ram=%s exit=%s\n' "$1" "$2" "$?"
done
```

This exercises two separate four-guest waves, arithmetic, loops, JSON, read-only input,
private work, output export and logs. A READY marker alone is not success.
Record actual ELF hash, PT_LOAD extent, guest RAM, exit, results and raw evidence.
No fixed production capacity follows from these small fixtures. Allocation high-water,
larger object graphs, exhaustion classification and bounded retry policy are separate
qualification requirements. The existing archive is not modified to instrument allocator
high-water in this experiment.

## Phase comparison
Choose a passing heap/ram pair from the first stage. Run both backings with the
same guest hash, same QEMU version, same explicit accelerator and same workload.
Use --wave 1 and --wave 2 separately; each run creates and disposes a new pool.
Start with 1 and 4 workers; opt into larger pools after checking host headroom.
Example, IF 32 MiB heap / 56 MiB guest passes:

```sh
for backing in anonymous private-file; do
    python3 profile-pool-phases.py "$DEV37" --accel kvm --heap 32 --ram 56 --workers 4 --backing "$backing"
done
```

Repeat at 1,4,8,16,32 workers as host capacity allows, and repeat with explicit
--qemu /path/to/qemu-umi (same accelerator). Record exact QEMU binary hash and version
outside the script. The profile performs an extra conservative 8 MiB ELF headroom
check; a refusal is not a guest execution failure. For each run capture full smaps
at WAITING and COMPLETED, sampled dispatch-window PSS/RSS, results, and template
digest equality. Pool sampling is sequential, not atomic; sampled peaks are not
guaranteed true peaks. Private-file backing is a blank template, NOT a restored
interpreter image; QEMU -kernel may materialise private copies. No DOWN/UP banks
in this serial commissioning harness. No KSM, shared writable template, or
cross-trust page sharing. Keep host Python strictly commissioning-only.

For the 1-worker run, use the square fixture as a density baseline; the full four
workloads require at least four workers. At larger sizes fixtures repeat with distinct
generation/invocation identities. Cross-worker state isolation requires additional
negative tests. Preserve failed evidence and report failures; do not publish a
production class until full qualification and Autobuilder acceptance.

# rexxos_umi_ga dev1 — job, result and execution contract

- **Architecture:** Tom Dyer.
- **Specification (v0.1):** ChatGPT.
- **This contract and its implementation:** Claude (Opus 5.5), 15 Dec 2026; diagnostics line added in dev1.1.

Status: dev1 contract. The logical slots are the spec's (§5). Their physical placement below (a slot directory in Bulk IN and Bulk OUT) is a **proposal**, to be resolved against the accepted µMI slot specification; nothing here assigns new mailbox offsets or GPAs.

All integers are little-endian and unsigned unless marked signed. Every reserved byte must be zero; a nonzero reserved byte is refused. Nothing is inferred from bytes: every field is declared.

## 1. Transport (unchanged estate interfaces)

- Boot, readiness, run and completion: µMI mailbox ABI 2 banks (DOWN/UP, 16 MiB each) under Muse's µMI BIOS 3, exactly as qualified by `umi_abi2_witness` dev4.
- Run request: the ABI 1 text envelope, parsed by the µMI's own `umi_mail::parse` (rexxos_micro_mi dev37, linked unchanged).
  - `op=RUN` only. `op=LOAD` is REFUSED in dev1 (the fitness is built in; ELF fitness modules are dev2).
  - `entry=GA.ONEMAX`.
  - `pkg_sha256` must be the built-in fitness identity: SHA-256 of the ASCII text `rexxos_umi_ga builtin fitness GA.ONEMAX v1`, which is `see README` (the guest compares the hex string; it computes no hashes).
  - `args_off`/`args_len` give the job input in Bulk IN; it starts with a slot directory.
  - `job` must equal GA.CONFIG's job identity.
- Response: the ABI 1 response envelope. `status=OK` with the output in Bulk OUT from offset 0; or `status=REFUSED`, output cleared, `out_len=0`, and the structured refusal in `msg`:
  `GA REFUSED reason=<n> <NAME> detail=<n>` (spec §18: the transport encoding follows the estate's refusal interface).
  `steps` is the number of completed generations.
- Diagnostics (dev1.1): before publishing each completion, the personality writes one text line at UP+0x800, inside the ABI 2 readiness/diagnostic page:
  `GA TIMING inv=<n> seen=<tsc> admitted=<tsc> engine_done=<tsc> published=<tsc>` (LF-terminated). The four values are the processor's TSC when the run's sequence word was seen, when the envelope had been parsed and admitted, when `ga_run` returned, and just before the completion was published. It is diagnostic only: no decision depends on it, and the parent converts it at the host TSC rate, checking it against its own clock.

## 2. Slot directory (`GADR`), at the start of the job input and of the output

| Off | Size | Field |
|---:|---:|---|
| 0 | 4 | magic `GADR` |
| 4 | 2 | version = 1 |
| 6 | 2 | entry count, 1..16 |
| 8 | 8 | total length of the blob, = args_len (input) |
| 16 | 24×n | entries: u32 slot id, u32 flags = 0, u64 offset (from the directory start), u64 length |

Rules: offsets 8-aligned; every range inside the blob and after the directory; no two ranges overlap; no slot id twice; unknown ids refused.

| Id | DOWN slot | dev1 | | Id | UP slot | dev1 |
|---:|---|---|---|---:|---|---|
| 1 | GA.CONFIG | required | | 0x101 | GA.RESULT | always |
| 2 | GA.POPULATION | optional | | 0x102 | GA.STATISTICS | always |
| 3 | GA.FITNESS | refused (dev2) | | 0x103 | GA.CHECKPOINT | dev3 |
| 4 | GA.REFERENCE | refused (dev2) | | 0x104 | GA.POPULATION | when requested |
| 5 | GA.CHECKPOINT | refused (dev3) | | 0x105 | GA.MIGRANTS | dev6 |
| 6 | GA.OPERATORS | refused | | 0x106 | GA.STATUS | always |
| 7 | GA.MIGRANTS | refused (dev6) | | | | |

Output order is fixed: directory, STATUS, RESULT, STATISTICS, POPULATION.

## 3. GA.CONFIG v1 (`GACF`), exactly 256 bytes

| Off | Size | Field | dev1 rule |
|---:|---:|---|---|
| 0x00 | 4 | magic `GACF` | |
| 0x04 | 2 | ProtocolVersion | = 1, else UNSUPPORTED_PROTOCOL_VERSION |
| 0x06 | 2 | descriptor length | = 256 |
| 0x08 | 8 | IslandIdentity | any; echoed |
| 0x10 | 64 | JobIdentity | printable ASCII, NUL-padded, = envelope `job` |
| 0x50 | 4 | PopulationSize P | 2..16777216 (above: POPULATION_SIZE_OVERFLOW) |
| 0x54 | 4 | GenomeType | 1 packed binary (2 uint, 3 sint, 4 IEEE 754, 5 permutation: dev2/dev3) |
| 0x58 | 4 | GenomeLength L | bits, 1..16777216 |
| 0x5C | 4 | ObjectiveCount | = 1 (multi-objective: dev8) |
| 0x60 | 4 | ObjectiveDirection | bit i: 1 maximise, 0 minimise objective i; bits ≥ count zero |
| 0x64 | 4 | SelectionMethod | 1 tournament, 2 rank (linear), 3 uniform |
| 0x68 | 4 | TournamentSize k | tournament: 2..64 and ≤ P; otherwise 0 |
| 0x6C | 4 | CrossoverMethod | 1 single-point (L ≥ 2), 2 two-point, 3 uniform |
| 0x70 | 4 | MutationMethod | 1 bit inversion |
| 0x74 | 4 | EliteCount E | 0..P−1 |
| 0x78 | 4 | MutationRate | Q31: probability = v / 2³¹, v ≤ 2³¹ (per bit) |
| 0x7C | 4 | CrossoverRate | Q31 (per pair) |
| 0x80 | 8 | GenerationLimit | policy bit 1; else 0 |
| 0x88 | 8 | EvaluationLimit | policy bit 2; else 0; ≥ P |
| 0x90 | 8 | RandomSeed | splitmix64 seeds xoshiro256** |
| 0x98 | 4 | RandomMode | 1 deterministic, 2 independent (estate-seeded; same engine path) |
| 0x9C | 4 | CheckpointInterval | 0 (dev3) |
| 0xA0 | 4 | MigrationInterval | 0 (dev6) |
| 0xA4 | 4 | MigrationCount | 0 (dev6) |
| 0xA8 | 8 | MemoryLimit | bytes of arena the job may use, > 0 |
| 0xB0 | 4 | InstructionSet | permitted profiles: bit0 scalar, 1 SSE2, 2 AVX2, 3 AVX-512; bit0 required, bits ≥ 4 zero |
| 0xB4 | 4 | TerminationPolicy | bit0 generation limit, bit1 evaluation limit, bit2 target fitness; bit0 or bit1 required |
| 0xB8 | 8 | TargetFitness | signed; policy bit 2; else 0 |
| 0xC0 | 4 | FitnessType | 1 signed 64-bit integer (2 IEEE 754 double: dev2) |
| 0xC4 | 4 | OutputFlags | bit0 return final population |
| 0xC8 | 4 | StatisticsInterval | 0: final record only; n: every n generations + final |
| 0xCC | 52 | reserved | zero |

The detail of a configuration refusal is the offset of the field refused.

## 4. Packed binary genome

`W = ceil(L/64)` little-endian u64 words; bit `i` is bit `i mod 64` of word `i div 64`. Bits ≥ L in the last word are zero; a supplied genome with any set is INVALID_GENOME_REPRESENTATION.

## 5. Population codec (`GAPO`), in and out

Header 64 bytes: magic `GAPO`, u16 version 1, u16 header length 64, u32 genome type, u32 genome length, u32 count, u32 stride (= 8W), u32 fitness type, u32 flags (bit0 fitness present), u64 island, u64 generation, 16 reserved. Then `count` records: u64 candidate id, i64 fitness (zero when absent), genome (stride bytes).

Input: count = P; type, length, stride and fitness type must match the configuration; ids nonzero and strictly increasing; supplied fitness is not trusted and every candidate is evaluated. Generated populations get ids 1..P. New candidates take the next id.

## 6. Results

- **GA.STATUS** (`GAST`, 64 bytes): magic, u16 1, u16 64, u32 outcome (1 completed), u32 termination bits (as TerminationPolicy: which condition ended the run), u64 generations, u64 evaluations, u64 island, u64 next candidate id, 16 reserved.
- **GA.RESULT** (`GARS`): 64-byte header — magic, u16 1, u16 64, u32 genome type, u32 genome length, u32 objective count, u32 fitness type, u64 candidate id, u64 generation, i64 fitness, 16 reserved — then the genome (8W bytes). The best candidate of the final population (ties: the earliest in population order).
- **GA.STATISTICS** (`GASS`): 32-byte header — magic, u16 1, u16 32, u32 record size 48, u32 count, 16 reserved — then records of u64 generation, u64 evaluations, i64 best, i64 worst, and the exact fitness sum as a signed 128-bit integer (u64 low, i64 high).
- **GA.POPULATION**: the codec of §5 with flags = 1.

## 7. Memory

Arena layout, each region 64-byte aligned, in order: engine state (4096), current and next population (P·8W each), current and next fitness (P·8 each), current and next identities (P·8 each), order and merge workspace (P·4 each), operator workspace (one genome, 8W: the second child of the last pair when P − E is odd). The engine computes the total with checked arithmetic before execution and refuses with ARENA_EXHAUSTION if it exceeds MemoryLimit or the arena. Population storage alone is `2·P·8W + P·M` with M = 32 bytes of per-candidate metadata (fitness and identity, double-buffered) plus 8 bytes of order workspace. Output capacity (all records, sized from the limits) is checked the same way: OUTPUT_CAPACITY_EXCEEDED. Population size is never reduced.

## 8. Execution order (the deterministic contract)

One xoshiro256** stream, seeded by splitmix64 from RandomSeed. `next()` is xoshiro256**. Derived draws:
- `uniform(n)`: t = (2⁶⁴ − n) mod n; repeat r = next() until r ≥ t; return r mod n.
- `chance(q)`: (next() >> 33) < q.

1. Generation 0: the supplied population, or for each candidate in order, for each word in order, `next()`, the last word masked. Evaluate every candidate in order. evaluations = P.
2. Record statistics for generation 0 if StatisticsInterval > 0.
3. Loop:
   1. Stop if generation ≥ GenerationLimit (bit0); or evaluations + (P − E) > EvaluationLimit (bit1); or the best fitness meets TargetFitness (bit2: ≥ when maximising, ≤ when minimising). Termination bits record every condition that holds.
   2. If E > 0 or rank selection: order = indices stably sorted best first (ties by index).
   3. Copy the first E of the order to the next population (genome, fitness, id; not re-evaluated).
   4. For i = E, E+2, … < P: parent a = select(), parent b = select(); if `chance(CrossoverRate)` cross a and b into two children, else copy; mutate child 1 then child 2; child 2 is kept only if i+1 < P (its draws are consumed regardless). Each kept child takes the next id.
      - tournament: best = uniform(P); k−1 times c = uniform(P), best = c if strictly better.
      - rank: u = uniform(P(P+1)/2); r = the largest r with r(r+1)/2 ≤ u; parent = order[P−1−r].
      - uniform: uniform(P).
      - single-point: c = 1 + uniform(L−1); bits [c, L) exchanged.
      - two-point: p = uniform(L), q = uniform(L), swapped if p > q; bits [p, q) exchanged.
      - uniform: per word m = next(); child 1 = (a∧m)∨(b∧¬m), child 2 = (b∧m)∨(a∧¬m); last word masked.
      - bit inversion: for each bit 0..L−1 in order, invert if `chance(MutationRate)`.
   5. Evaluate the kept children in order. evaluations += P − E. generation += 1. Swap.
   6. Record statistics if StatisticsInterval > 0 and generation mod StatisticsInterval = 0.
4. Record the final statistics unless the last record is already this generation.

OneMax: fitness = number of set bits.

## 9. Refusal reasons (stable)

| n | Name | | n | Name |
|---:|---|---|---:|---|
| 1 | UNSUPPORTED_PROTOCOL_VERSION | | 11 | INVALID_FITNESS_RESULT |
| 2 | MISSING_REQUIRED_SLOT | | 12 | CHECKPOINT_INCOMPATIBILITY |
| 3 | INVALID_CONFIGURATION | | 13 | CHECKPOINT_INTEGRITY_FAILURE |
| 4 | INVALID_GENOME_REPRESENTATION | | 14 | MIGRATION_INCOMPATIBILITY |
| 5 | POPULATION_SIZE_OVERFLOW | | 15 | GEOGRAPHIC_PLACEMENT_REFUSAL |
| 6 | ARENA_EXHAUSTION | | 16 | PROVIDER_FAILURE |
| 7 | UNSUPPORTED_PROCESSOR_PROFILE | | 17 | EXECUTION_BUDGET_EXHAUSTION |
| 8 | INVALID_EXECUTABLE_MODULE | | 18 | INVALID_SLOT_DIRECTORY (added) |
| 9 | FITNESS_ABI_MISMATCH | | 19 | OUTPUT_CAPACITY_EXCEEDED (added) |
| 10 | FITNESS_EXECUTION_FAILURE | | 20 | UNSUPPORTED_IN_THIS_RELEASE (added) |

dev1 can raise 1–8, 17–20.

### Validation order (both the engine and the reference model follow it; the first failure is reported)

1. Directory: length ≥ 16, magic, version (detail 4), count (6), directory fits, total = blob length (8). Then each entry in order, detail = the entry's offset: flags, id known, id not repeated, offset 8-aligned, after the directory, length > 0, inside the blob, no overlap with an earlier entry. Then the first entry with id 3..7: UNSUPPORTED_IN_THIS_RELEASE, detail = id. Then CONFIG present (detail 1).
2. CONFIG: slot length ≥ 8 and magic (detail 0), version (4), descriptor and slot length 256 (6). Fields in this order: 0x10, 0x50, 0x54, 0x58, 0x5C, 0x60, 0x64, 0x68, 0x6C, 0x70, 0x74, 0x78, 0x7C, 0xB4, 0x80, 0x88, 0xB8, 0x98, 0x9C, 0xA0, 0xA4, 0xA8, 0xB0, 0xC0, 0xC4, 0xC8, then reserved (detail = first nonzero byte). Job identity bytes must be 33..126.
3. POPULATION header (if supplied), detail = field offset in the header: length ≥ 64 (0), magic (0), version (4), header length (6), type (8), length (12), count = P (16), stride (20), fitness type (24), flags (28), reserved (48), slot length = 64 + P·(16 + 8W) (0).
4. Arena (detail 0xA8), then output capacity (detail 0).
5. POPULATION records, copied once into the arena: id nonzero, below 2⁶⁴−1, strictly increasing; padding bits zero. Detail = the record's offset in the slot.

Statistics capacity: maxgen = GenerationLimit (bit0), and/or (EvaluationLimit − P) div (P − E) (bit1), the smaller. Records = 1 + (StatisticsInterval > 0 ? maxgen div StatisticsInterval + 1 : 0). Every refusal happens before generation 0 is built; a refused job writes no output.

# rexxos_umi_ga dev2: extended genomes, operators and built-in fitness

- **Architecture:** Tom Dyer.
- **Specification (v0.1):** ChatGPT.
- **This contract and its implementation:** Claude (Opus 5.5), 16 Dec 2026.

This extends `formats.md` (dev1/dev1.1). Everything not restated here is unchanged. A ProtocolVersion 1 configuration behaves exactly as in dev1, byte for byte, for every job dev1 completes and every refusal dev1 gives, with one exception. A v1 job that also supplies a GA.REFERENCE slot was UNSUPPORTED_IN_THIS_RELEASE at 4 in dev1, and is now FITNESS_ABI_MISMATCH at 4, because the directory accepts slot 4. A v1 configuration's only fitness is GA.ONEMAX; any other entry with it is FITNESS_ABI_MISMATCH, detail 4.

## 1. Built-in fitness functions (the envelope's `entry`)

The fitness code is built into the personality; the jobs carry only data. Each function's `pkg_sha256` is the SHA-256 of the ASCII text `rexxos_umi_ga builtin fitness <entry> v1`.

| entry | ctx id | genome types | FitnessType | reference | notes |
|---|---:|---|---|---|---|
| GA.ONEMAX | 0 | 1 binary | 1 integer | none | number of set bits |
| GA.SPHERE | 1 | 2, 3 integer | 1 integer | none | Σ x²; every bound within ±2²⁰ |
| GA.SPHERE | 1 | 4 float | 2 double | none | Σ x² |
| GA.ROSENBROCK | 2 | 4 float | 2 double | none | L ≥ 2 |
| GA.RASTRIGIN | 3 | 4 float | 2 double | none | |
| GA.ACKLEY | 4 | 4 float | 2 double | none | |
| GA.TSP | 5 | 5 permutation | 1 integer | kind 1, n = L | closed tour length |
| GA.KNAPSACK | 6 | 1 binary | 1 integer | kind 2, n = L | L ≤ 2²⁰ |

- A genome type the function does not take: FITNESS_ABI_MISMATCH, detail 0x54.
- A FitnessType it does not produce: FITNESS_ABI_MISMATCH, detail 0xC0.
- A reference the function needs but the job lacks: MISSING_REQUIRED_SLOT, detail 4.
- A reference the function does not use: FITNESS_ABI_MISMATCH, detail 4.

## 2. GA.CONFIG ProtocolVersion 2

Same 256-byte layout as v1. Three reserved fields become defined; every other reserved byte is still zero.

| Off | Size | Field |
|---:|---:|---|
| 0xD0 | 8 | LowerBound |
| 0xD8 | 8 | UpperBound |
| 0xE0 | 8 | MutationStep |

These are interpreted by genome type: u64 for unsigned, i64 for signed, IEEE 754 double bits for float. For binary and permutation genomes they must be zero.

| GenomeType | element | L | bounds | step |
|---|---|---|---|---|
| 1 packed binary | bit | 1..2²⁴ | 0 | 0 |
| 2 unsigned integer | u64 | 1..2²⁰ | 0 ≤ lo ≤ hi ≤ 2⁶²−1 | perturbation: 1..2⁶¹; otherwise 0 |
| 3 signed integer | i64 | 1..2²⁰ | −(2⁶²−1) ≤ lo ≤ hi ≤ 2⁶²−1 | as above |
| 4 IEEE 754 double | f64 | 1..2²⁰ | finite, lo ≤ hi, both within ±2²⁰ | perturbation: finite, 0 < step ≤ 2²⁰; otherwise +0 |
| 5 permutation | u64, values 0..L−1 each exactly once | 2..2²⁰ | 0 | 0 |

- **Element genomes** (types 2–5) have W = L elements of 8 bytes, so G = 8L and there is no padding.
- **Integer arithmetic** is signed 64-bit for types 2 and 3 alike (unsigned bounds fit). Nothing can overflow within these bounds.
- **TargetFitness (0xB8):** i64 when FitnessType is 1; a finite double when it is 2.

### Operator compatibility

An incompatible combination is INVALID_CONFIGURATION, with detail at the operator field's offset (0x6C or 0x70).

| CrossoverMethod (0x6C) | types | | MutationMethod (0x70) | types |
|---|---|---|---|---|
| 1 single-point (L ≥ 2) | 1, 2, 3, 4 | | 1 bit inversion | 1 |
| 2 two-point | 1, 2, 3, 4 | | 2 integer replacement | 2, 3 |
| 3 uniform | 1, 2, 3, 4 | | 3 bounded integer perturbation | 2, 3 |
| 4 arithmetic | 2, 3, 4 | | 4 bounded double perturbation | 4 |
| 5 order-preserving (OX1) | 5 | | 5 permutation swap | 5 |
| | | | 6 permutation inversion | 5 |

### Validation order (v2; both the engine and the C model follow it)

1. The directory, as in dev1. Slot 4 is now accepted; the first entry with id 3, 5, 6 or 7 is UNSUPPORTED_IN_THIS_RELEASE.
2. GA.CONFIG: magic, version (1 or 2, else UNSUPPORTED_PROTOCOL_VERSION at 4), length, then fields in this order:
   - 0x10 job;
   - 0x50 P;
   - 0x54 genome type: v1 as dev1; v2 accepts 1–5, anything else is INVALID_GENOME_REPRESENTATION;
   - 0x58 L: within the table's range for the type;
   - 0x5C, 0x60, 0x64, 0x68;
   - 0x6C crossover: 1–5, then compatible with the type, then L ≥ 2 for single-point;
   - 0x70 mutation: 1–6, then compatible;
   - 0x74, 0x78, 0x7C, 0xB4, 0x80, 0x88;
   - 0xB8 target: zero unless policy bit 2; if 0xC0 holds 2, it must be a finite double;
   - 0x98, 0x9C, 0xA0, 0xA4, 0xA8, 0xB0;
   - 0xC0 fitness type: v1 as dev1; v2 accepts 1 and 2, anything else is INVALID_CONFIGURATION;
   - 0xC4, 0xC8;
   - v2 only: 0xD0, 0xD8, 0xE0, by type;
   - reserved bytes (v1: 0xCC–0xFF; v2: 0xCC–0xCF and 0xE8–0xFF).
3. Fitness compatibility (§1):
   - v1 requires GA.ONEMAX, else FITNESS_ABI_MISMATCH at 4;
   - an unknown fitness id is INVALID_EXECUTABLE_MODULE at 0;
   - then the genome type (0x54), the fitness type (0xC0) and the function's own limits: KNAPSACK L ≤ 2²⁰ and ROSENBROCK L ≥ 2 (detail 0x58); integer SPHERE |lo| then |hi| ≤ 2²⁰ (detail 0xD0, 0xD8).
4. Reference presence: required and missing is MISSING_REQUIRED_SLOT at 4; supplied and not used is FITNESS_ABI_MISMATCH at 4.
5. The reference header (§3) and the population header (the dev1 checks, with type, stride and fitness type taken from the configuration).
6. Arena, then output capacity.
7. Reference elements, copied once.
8. Population records, copied once.

For genome type 4, the bounds are compared as doubles and the step must be positive (+0 when unused). Integer bounds are compared as signed 64-bit; for type 2, lo ≥ 0 follows from reading it as u64 ≤ 2⁶²−1.

## 3. GA.REFERENCE (slot 4): `GARF`

32-byte header:

| Off | Size | Field |
|---:|---:|---|
| 0 | 4 | magic `GARF` |
| 4 | 2 | version 1 |
| 6 | 2 | header length 32 |
| 8 | 4 | kind |
| 12 | 4 | n |
| 16 | 8 | capacity |
| 24 | 8 | reserved |

Then the data:
- **kind 1 (TSP):** an n × n i64 distance matrix, row-major. Every element is in 0..2⁴⁰, and the diagonal is 0. Capacity is 0.
- **kind 2 (Knapsack):** n i64 weights, then n i64 values, each in 0..2⁴⁰. Capacity is in 0..2⁶².

Slot length = 32 + data. The kind must match the function, and n = L. The reference is copied once into the arena.

A failure is the new reason **21 INVALID_REFERENCE_DATA**. Its detail is the offset in the slot of the field or element at fault, checked in this order: 0, 4, 6, 8, 12, 16, 24, slot length (0), then each element in order.

## 4. Arena

dev1's layout, plus two regions that exist only when a job needs them, so a v1 job's requirement is exactly dev1's:
- one more genome of operator workspace, for permutation genomes only (OX1 and the permutation checks);
- the reference copy, only when GA.REFERENCE is supplied.

`4096 + 2·A(P·G) + 4·A(8P) + 2·A(4P) + A(G) + [type 5: A(G)] + [reference: A(reference length)]`, with A rounding up to 64.

## 5. Random draws (in addition to dev1's next, uniform and chance)

- `unit()`: (next() >> 11) × 2⁻⁵³, an exact double in [0, 1).

## 6. Generation 0

- **Types 2 and 3:** per candidate, per element in order: lo + uniform(hi − lo + 1).
- **Type 4:** per element: d = hi − lo (once per job); x = unit() × d; x = lo + x; clamp to [lo, hi].
- **Type 5:** per candidate, start from 0, 1, …, L−1. For i = L−1 down to 1: j = uniform(i + 1), then swap i and j.

A supplied population is validated by record: integers within [lo, hi]; doubles finite and within [lo, hi]; a permutation holding each of 0..L−1 exactly once. Failure is INVALID_GENOME_REPRESENTATION at the record.

## 7. Operators on element genomes

The decision `chance(CrossoverRate)` per pair is unchanged.

**Crossover:**
- **Single-point:** c = 1 + uniform(L − 1). Elements [c, L) are exchanged.
- **Two-point:** p = uniform(L), q = uniform(L), swapped if p > q. Elements [p, q) are exchanged.
- **Uniform:** per element, r = next(). If bit 63 of r is 1, c1 takes a and c2 takes b; otherwise c1 takes b and c2 takes a.
- **Arithmetic, integer:** no draw. c1 = floor((a + b) / 2) (arithmetic shift), c2 = (a + b) − c1.
- **Arithmetic, double:** α = unit(), once per pair. Per element: d = b − a; c1 = a + α·d; e = a − b; c2 = b + α·e. Clamp both.
- **OX1 (permutation):** p = uniform(L), q = uniform(L), swapped if p > q.
  - Child 1 keeps a[p..q) in place. The other positions are filled in order from position q, wrapping, with b's elements taken in order from index q, wrapping, skipping those already present.
  - Child 2 is the same with a and b exchanged.
  - p = q gives child 1 = b and child 2 = a.

**Mutation:** child 1, then child 2.
- **Integer replacement (2):** per element, if chance(rate): x = lo + uniform(hi − lo + 1).
- **Integer perturbation (3):** per element, if chance(rate): x = x + (uniform(2·step + 1) − step), clamped.
- **Double perturbation (4):** per element, if chance(rate): u = unit(); t = u × 2; t = t − 1; t = t × step; x = x + t; clamp.
- **Swap (5):** for i = 0..L−1: if chance(rate): j = uniform(L), then swap i and j.
- **Inversion (6):** once per child, if chance(rate): p = uniform(L), q = uniform(L), swapped if p > q. Reverse elements p..q inclusive.

Clamping is to [lo, hi]: below lo becomes lo, above hi becomes hi.

## 8. Fitness definitions

Every double operation is one IEEE 754 binary64 operation, rounded to nearest-even, with no fused multiply-add, done exactly in the order written.

| entry | definition |
|---|---|
| ONEMAX | number of set bits |
| KNAPSACK | Over the set bits in order: wt = Σ weight, v = Σ value. Fitness = v if wt ≤ capacity; otherwise capacity − wt (negative, so every infeasible candidate ranks below every feasible one when maximising). |
| TSP | Σ over i = 0..L−1 of d[g[i]][g[(i+1) mod L]], an i64 sum. |
| SPHERE, integer | Σ x·x, i64. |
| SPHERE, double | s = +0; for each x: s = s + x·x. |
| ROSENBROCK | s = +0; for i = 0..L−2: a = x[i+1] − x[i]·x[i]; a = a·a; a = 100·a; b = 1 − x[i]; b = b·b; a = a + b; s = s + a. |
| RASTRIGIN | s = 10 × (double)L; for each x: c = cos2pi(x); c = 10·c; t = x·x; t = t − c; s = s + t. |
| ACKLEY | s1 = +0; s2 = +0; for each x: s1 = s1 + x·x; s2 = s2 + cos2pi(x). n = (double)L; t1 = sqrt(s1 / n); t1 = −0.2·t1; t1 = exp(t1); t1 = −20·t1; t2 = exp(s2 / n); f = t1 − t2; f = f + 20; f = f + E. |

E is 0x4005BF0A8B145769. `sqrt` is IEEE square root (correctly rounded). A non-finite result is INVALID_FITNESS_RESULT (11) and the output is cleared. It is unreachable within the bounds above; it is a defence only.

### cos2pi(x), x finite, |x| ≤ 2²⁰

1. Reduce exactly:
   - k = x rounded to the nearest integer (ties to even); t = x − k (exact);
   - q = 4t rounded to the nearest integer (ties to even); r = t − q × 0.25 (exact);
   - θ = r × TWO_PI, with TWO_PI = 0x401921FB54442D18; z = θ·θ.
2. C = c8; then C = C·z + cₖ for k = 7..1; then C = C·z; C = 1 + C.
3. S = s8; then S = S·z + sₖ for k = 7..1; then S = S·z; S = S·θ; S = θ + S.
4. q mod 4: 0 → C; 1 → −S; 2 → −C; 3 → S. (q = −1 ≡ 3, q = −2 ≡ 2.)

Constants: cₖ = (−1)ᵏ/(2k)! and sₖ = (−1)ᵏ/(2k+1)!, nearest double:

| k | cₖ | sₖ |
|---|---|---|
| 1 | 0xBFE0000000000000 | 0xBFC5555555555555 |
| 2 | 0x3FA5555555555555 | 0x3F81111111111111 |
| 3 | 0xBF56C16C16C16C17 | 0xBF2A01A01A01A01A |
| 4 | 0x3EFA01A01A01A01A | 0x3EC71DE3A556C734 |
| 5 | 0xBE927E4FB7789F5C | 0xBE5AE64567F544E4 |
| 6 | 0x3E21EED8EFF8D898 | 0x3DE6124613A86D09 |
| 7 | 0xBDA93974A8C07C9D | 0xBD6AE7F3E733B81F |
| 8 | 0x3D2AE7F3E733B81F | 0x3CE952C77030AD4A |

### exp(x)

1. x < −708.0 gives +0.
2. Otherwise:
   - k = x × LOG2E rounded to the nearest integer (ties to even), with LOG2E = 0x3FF71547652B82FE;
   - r = x − k·LN2_HI; r = r − k·LN2_LO, with LN2_HI = 0x3FE62E42FEE00000 and LN2_LO = 0x3DEA39EF35793C76;
   - p = e13; then p = p·r + eⱼ for j = 12..1; then p = p·r + 1, with eⱼ = 1/j!;
   - the result is p × 2ᵏ, where 2ᵏ is built from the bits (k + 1023) << 52.

The exp constants, nearest double:

| j | eⱼ | j | eⱼ |
|---|---|---|---|
| 1 | 0x3FF0000000000000 | 8 | 0x3EFA01A01A01A01A |
| 2 | 0x3FE0000000000000 | 9 | 0x3EC71DE3A556C734 |
| 3 | 0x3FC5555555555555 | 10 | 0x3E927E4FB7789F5C |
| 4 | 0x3FA5555555555555 | 11 | 0x3E5AE64567F544E4 |
| 5 | 0x3F81111111111111 | 12 | 0x3E21EED8EFF8D898 |
| 6 | 0x3F56C16C16C16C17 | 13 | 0x3DE6124613A86D09 |
| 7 | 0x3F2A01A01A01A01A | | |

Accuracy against long-double libm is published by the qualification. These are exact-reproducibility definitions, not correctly rounded functions.

## 9. Results with FitnessType 2

- Fitness, best, worst and TargetFitness hold double bits.
- The statistics sum is a double, summed in population order: low 8 bytes are the bits, high 8 bytes are zero.
- Comparisons are IEEE ordered comparisons: maximise means >, minimise means <. Ties go to the earlier index, as in dev1.
- The result and population codecs carry the job's GenomeType and FitnessType.

## 10. Guest wait (dev2)

Between invocations the personality halts (HLT) with the 8254 PIT at about 1 kHz (divisor 1193) through the 8259 PIC (IRQ0 on vector 0x20, every other line masked). It re-checks DOWN+0x1000 at each wake. The sequence checks are unchanged. Interrupts are disabled during a job.

The 8259's output reaches the CPU through the local APIC's LINT0. µMI BIOS 3 leaves the local APIC as reset left it: globally enabled, software-disabled, every LVT masked. (SeaBIOS would set LINT0 to ExtINT; BIOS 3 does not.) With LINT0 masked, QEMU 8.2 under TCG drops every 8259 interrupt; this was found by measurement in dev2, where the first HLT never woke. Disabling the APIC in IA32_APIC_BASE does not help under QEMU 8.2 TCG, and KVM refuses an unmasked LVT write while the APIC is software-disabled. So the personality, before readiness:

1. maps the APIC page: a 2 MiB uncached page at 0xFEE00000 in the 3–4 GiB slot that `boot.S` leaves empty. If that slot is already mapped, it faults with `PAGE TABLES`;
2. software-enables the APIC with spurious vector 0x2F (an IRET-only gate);
3. sets LVT LINT0 to ExtINT, unmasked.

The IDT holds gates for 0x20–0x2F only: 0x20 sends the 8259 a non-specific EOI, and the others only return.

The readiness personality line gains `wait=hlt`. The native µMI process (a test vehicle, not a guest) sleeps 1 ms between checks and says `wait=sleep`.

## 11. Supplied populations and returned populations

A returned GA.POPULATION is in population order: elites first, best first, then the children. A supplied population must have strictly increasing ids (formats.md 5). So a returned population is a valid input only after its records are put in id order. `GaOutput~populationById` does that. Reordering changes generation 0's order and so the run; it is a defined transform, not a resume. Exact resumption is the checkpoint codec's job (dev3).

## 12. The guest's timing clock (dev2.1)

The diagnostics line at UP+0x800 keeps dev1's fields: `seen`, `admitted`, `engine_done` and `published` are TSC values. dev2.1 appends `clock=`:

- `clock=tsc`: the TSC fields are the only clock. The parent converts them at the host's calibrated TSC rate. This is used under TCG, and by the native process.
- `clock=kvmclock ns_seen=… ns_admitted=… ns_engine_done=… ns_published=…`: under KVM. Each `ns_` value is kvmclock nanoseconds, read at the same stamp as the TSC value beside it. The parent takes spans from these.

The guest uses kvmclock only when CPUID shows a hypervisor, leaf 0x40000000 reads `KVMKVMKVM`, and leaf 0x40000001 has KVM_FEATURE_CLOCKSOURCE2. It then writes MSR_KVM_SYSTEM_TIME_NEW (0x4B564D01) with a 32-byte aligned pvclock structure. If KVM leaves the multiplier zero, the guest stays on `clock=tsc`. It reads kvmclock as the pvclock ABI defines it: version-checked, ns = system_time + ((tsc − tsc_timestamp) shifted by tsc_shift) × tsc_to_system_mul / 2³².

Why: on Tom Dyer's PC, dev2's KVM column failed the consistency check. The guest's TSC span (seen to published, 52.780 ms at the host's 2,995.2 MHz) exceeded the parent's own clock around it (49.385 ms), and one transport figure came out negative (−3.395 ms). dev1.1, which spun, passed the same check on the same PC. A halting vCPU is descheduled and rescheduled by the host, and how KVM keeps a guest's TSC across that depends on the host (TSC stability, catch-up, scaling). kvmclock is the clock KVM maintains for exactly this.

The harness records the evidence each KVM run:
- the guest TSC's rate against kvmclock;
- the ratio of the TSC span (at the host's rate) to the kvmclock span;
- the host's clock source and CPU TSC flags.

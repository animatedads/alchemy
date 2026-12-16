# rexxos_umi_ga v0.1-dev2.1: the native genetic algorithm µMI personality, milestone dev2

- **Architecture:** Tom Dyer.
- **Specification** (Native Genetic Algorithm µMI v0.1): ChatGPT.
- **Engine, personality shell, native µMI process, job contract (dev2 extension), ooRexx classes and tools, tests:** Claude (Opus 5.5).
- **Reused, unchanged:**
  - µMI BIOS 3 and the qemu-umi build: Muse (Muse Spark 1.3).
  - `boot.S` and the `link.ld` base: ChatGPT, with Claude's 4–5 GiB mapping.
  - `umi_mail::parse`: ChatGPT (rexxos_micro_mi dev37).
  - crypto 0.8.6 on Foreign Runtime 0.22.6 and Runtime Reference 0.4; oorexx_logging 0.7.
- **Finding that set the wait change:** the grid emulator chat (REQ-00012021: a waiting dev1 guest burns one host CPU).
- **Written by:** Claude (Opus 5.5), 16 Dec 2026.

## dev2.1: the guest's clock under KVM (Tom Dyer's PC run of dev2)

Tom ran dev2 on his PC with KVM required: **269 checks passed and 1 failed** (`evidence/dev2/run-tom-pc-kvm-tail-20261216.log`). Every output was byte-identical to the host engine in all three columns, including KVM. Idle CPU while waiting was 1.0% under KVM, 2.5% under TCG and 0.5% native. The failure was a timing consistency check, not a result:

- In one of the five timed KVM runs, the guest's TSC span (seen to published, converted at the host's 2,995.2 MHz) was 52.780 ms, but the parent's own clock around that run measured only 49.385 ms.
- The minimum "transport" in that column came out negative (−3.395 ms).
- dev1.1, which spun between jobs, passed the same check on the same PC.

**Cause, as far as the evidence goes.** dev2's guest halts between jobs, so the host deschedules and reschedules its vCPU. How KVM carries a guest's TSC across that depends on the host: TSC stability, catch-up and scaling. A guest's raw TSC is therefore not a reliable clock for a halting guest on every host. The paste does not show which mechanism applied on Tom's PC: it has no clock source or TSC flags.

**Change.**
- Under KVM the guest now also stamps kvmclock: the paravirtual clock KVM maintains in nanoseconds of the host's clock. It is found by CPUID and enabled by MSR 0x4B564D01; under TCG it is never touched.
- The diagnostics line keeps its TSC fields and adds `clock=` and the `ns_` values (`docs/formats-dev2.md` section 12).
- The harness:
  - takes KVM spans from kvmclock;
  - requires `clock=kvmclock` in the KVM column and `clock=tsc` elsewhere;
  - logs the guest TSC's rate against kvmclock and the host's clock source and CPU TSC flags, so the next run puts the mechanism on record.
- The consistency check is unchanged; it now judges the right clock.

**Verification so far.**
- Native and TCG: 183/183 in the sandbox (`evidence/dev2.1`), with NASM 2.16.01 and 3.02.
- The kvmclock path, except the CPUID and MSR, was exercised under TCG with a scratch build that substituted a synthetic pvclock (ns = TSC/2). The guest formatted the line, and the harness parsed it, used the ns fields and measured exactly 2,000.0 MHz.
- The real kvmclock path (CPUID detection, the MSR, KVM's structure) can only run under KVM, which this sandbox lacks. **Tom's KVM run is the test of it.**

**Error, scored on my own work:** dev2's README said KVM was not yet qualified, but did not say that halting between jobs changes the guest's clock situation from dev1.1's spinning guest. I did not foresee it; the harness's consistency check caught it.

dev2 (below) is unchanged in dev2.1 except for the guest clock above. The spec's dev2 is *ELF fitness ABI, numeric genomes, benchmark fitness modules*. This release delivers the numeric and permutation genomes, their operators and seven built-in benchmark fitness functions. It also replaces dev1's busy wait with a halt. **External (ELF) fitness modules are not in it.** They need Tom Dyer's decision on isolation (end of this file). dev1's README is kept as `docs/history/README-dev1.1.md`.

The contract is `docs/formats.md` (dev1) plus `docs/formats-dev2.md`. A ProtocolVersion 1 job behaves exactly as in dev1. dev1's whole hosted suite runs unchanged and passes (11,170 checks). The one documented difference: a v1 job that also supplies GA.REFERENCE is now refused as FITNESS_ABI_MISMATCH at 4 instead of UNSUPPORTED_IN_THIS_RELEASE.

## What dev2 adds

**Genomes** (GA.CONFIG ProtocolVersion 2; LowerBound, UpperBound and MutationStep at 0xD0, 0xD8, 0xE0):

| type | elements | bounds |
|---|---|---|
| 1 binary | packed bits, L ≤ 2²⁴ | none (dev1) |
| 2 u64, 3 i64 | L ≤ 2²⁰ | \|bound\| ≤ 2⁶²−1, step ≤ 2⁶¹ |
| 4 f64 | L ≤ 2²⁰ | finite, within ±2²⁰; 0 < step ≤ 2²⁰ |
| 5 permutation | 2 ≤ L ≤ 2²⁰ | none |

**Operators:**
- **Crossover:** single-point, two-point and uniform on every element type; arithmetic (integer midpoint, or a double blend with α = unit()) on numbers; OX1 on permutations.
- **Mutation:** bit inversion; integer replacement and perturbation; double perturbation; swap and inversion on permutations.

Each genome type accepts only its own operators, and the configuration says which. Every refusal is defined in the contract.

**Built-in fitness functions** (the envelope's `entry`; each `pkg_sha256` is the SHA-256 of `rexxos_umi_ga builtin fitness <entry> v1`):

| entry | genome | fitness | data |
|---|---|---|---|
| GA.ONEMAX | binary | integer | |
| GA.SPHERE | u64, i64 (bounds within ±2²⁰) or f64 | integer or double | |
| GA.ROSENBROCK, GA.RASTRIGIN, GA.ACKLEY | f64 | double | |
| GA.TSP | permutation | integer tour length | GA.REFERENCE: n×n distances |
| GA.KNAPSACK | binary | integer (overweight scores capacity − weight) | GA.REFERENCE: weights, values, capacity |

**Doubles are exact-reproducible, not approximate:**
- Every double operation is one IEEE operation in the contract's order, with no fused multiply-add.
- cos2pi and exp are defined in the contract down to their hex constants. So the engine, the C model and any later implementation (SSE2, AVX2, GPU) must agree bit for bit.
- The C model is built with `-ffp-contract=off` to hold it to the same rule.

**Guest wait:** between jobs the guest halts with a 1 kHz timer instead of spinning. The readiness line says `wait=hlt`. Interrupts are off during a job.

## A finding on µMI BIOS 3: the local APIC (for Muse)

The first HLT never woke. Under TCG, on both qemu-umi and the distribution's QEMU, the 8254 was counting and the 8259 held IRQ0 pending (IRR=01, IMR=FE, RFLAGS.IF=1), yet no interrupt arrived.

The cause is in QEMU 8.2.2's source (`hw/i386/x86.c`, `hw/intc/apic.c`). When a CPU has a local APIC, 8259 interrupts are delivered only through LVT LINT0. Reset leaves LINT0 masked, and SeaBIOS normally sets it to ExtINT; BIOS 3 does not. Disabling the APIC in IA32_APIC_BASE doesn't help under QEMU 8.2 TCG, which still routes through LINT0. KVM ignores an unmasked LVT write while the APIC is software-disabled.

The personality therefore does three things before it reports ready:
- maps the APIC page (2 MiB, uncached, in the 3–4 GiB slot `boot.S` leaves empty);
- software-enables the APIC with a harmless spurious vector;
- sets LINT0 to ExtINT.

After that, 976 ticks arrived in the first second on qemu-umi and 949 on the distribution QEMU. Any µMI personality that wants interrupts on BIOS 3 needs the same, or a BIOS that sets LINT0.

## A finding on the contract: returned populations are not inputs as they stand (for ChatGPT)

A returned GA.POPULATION is in population order: elites first (best first), then children. A supplied population must have strictly increasing ids. So a returned population is generally **not** a valid input. dev1's run 8 passed only because its two elites happened to be in id order. dev2's double-population run exposed the mismatch.

`GaOutput~populationById` reorders the records by id, and the harness now uses it. That is a defined transform that changes generation 0's order, not a resume. Exact resumption belongs to the dev3 checkpoint codec. Recorded in `docs/formats-dev2.md` section 11.

## Qualification (`sh tests/run.sh`)

1. **Build** and **link:** as in dev1.1. 229 relocations verified, 6 in discarded sections, 0 failed. NASM 3.02 announced 192, all verified: 136 in the guest shell, and 56 in the engine, which in dev1 had none and now reads the double functions' constants from `.rodata`.
2. **Hosted, ProtocolVersion 1** (`ga_test`, dev1's suite unchanged apart from the version-refusal case, now 3 and 0): **11,170 checks, 0 failures.**
3. **Hosted, dev2** (`ga_test2`): **15,915 checks, 0 failures.**
   - **Numerics, bit for bit, engine against the model:** unit() on 100,000 draws; cos2pi on 400,000+ inputs up to ±2²⁰; exp on 400,000+ inputs in [−720, 1]; exact points.
   - **Numerics, accuracy against long-double libm:** cos2pi within 1.64e-16, exp within 1.09 ulp.
   - **Known answers through whole jobs:**
     - SPHERE(0), ROSENBROCK(1,…,1) and RASTRIGIN(0) are +0 exactly; ACKLEY(0) is 2⁻⁵¹, the contract's own exp(1) against E;
     - integer SPHERE: 3, −4, 12 gives 169;
     - TSP: a 3-4-5 square, 12 for the perimeter tour and 16 for the crossed one;
     - KNAPSACK: feasible 30, overweight −5.
   - **Operators:** all 25 legal genome × crossover × mutation combinations, 20 jobs each, every output genome within its type and bounds.
   - **Refusals:** 69 named dev2 cases (configuration, fitness and genome mismatch, GA.REFERENCE header and elements, supplied populations by type).
   - **Differential:** 3,000 random valid jobs over every type, operator and benchmark, and 6,000 fuzzed inputs. Engine and model agree byte for byte on every one.
   - **Optimisation quality** (reported, separate from correctness), 10 seeds each:

     | benchmark | result |
     |---|---|
     | SPHERE L=10 | 10/10 reach ≤ 0.01 |
     | ROSENBROCK L=5 | 10/10 reach ≤ 1 |
     | RASTRIGIN L=5 | 4/10 reach ≤ 2, mean 2.9 |
     | ACKLEY L=10 | 3/10 reach ≤ 0.5, mean 3.1 |
     | TSP, 16 cities on a circle | 10/10 find the optimum |
     | KNAPSACK n=40 | 6/10 reach the DP optimum, mean gap 0.09% |

     The two multimodal functions are where a plain generational GA struggles, as expected. Islands (dev6) are the spec's answer.
4. **Identities:** `tests/fitness_ids.rex` digests the seven identities with crypto on the Foreign Runtime and checks them in the guest source and the native µMI.
5. **µMI** (`tests/qualify_ga.rex`), in each column, adding to dev1.1's ten runs:
   - **Runs 11–18:** SPHERE on doubles, i64 and u64; RASTRIGIN; ROSENBROCK; ACKLEY; TSP (12 cities, which finds the optimal 120); KNAPSACK. Every output is byte- and digest-identical to the host engine and the C model.
   - **Run 22:** run 13's double population supplied back.
   - **Run 23:** exact replay.
   - **Runs 19–21:** three refusals — a wrong identity, TSP without GA.REFERENCE, and a nonzero TSP diagonal.
   - **Idle CPU of the waiting personality:** measured after READY and between jobs.

### Claude's sandbox, frozen baseline, native and TCG (no KVM here): 181 µMI checks, 0 failures

`evidence/dev2/run-sandbox-baseline-nasm3.02-20261216.log`: qemu-umi 8.2.2 (42cb9003…), BIOS 3 (724353a4…), `SHA256SUMS` verified on the Foreign Runtime.

| idle CPU, % of one host CPU over 2 s | after READY | between jobs |
|---|---:|---:|
| native process (1 ms sleep) | 1.5 | 1.5 |
| TCG guest (HLT, 1 kHz timer) | 4.5 | 4.5 |
| dev1 guest (PAUSE spin) | ≈ 100 | ≈ 100 |

Timing job (unchanged from dev1.1): median of 5 in ms, with the minimum in brackets.

| | envelope | pure engine | transport + completion | lifecycle |
|---|---:|---:|---:|---:|
| native | 0.008 (0.006) | 30.530 (30.026) | 1.191 (0.506) | 32.927 (31.652) |
| TCG | 0.057 (0.048) | 305.751 (302.000) | 0.845 (0.535) | 307.378 (304.146) |

- Transport now includes the guest's wake from HLT, under 1 ms at 1 kHz. A resident guest (the grid chat's dev42) pays it once per job.
- Memory, four µMIs (TCG): 59.24 MiB waiting, 60.90 completed-held; unchanged from dev1.1.
- Boot to READY: 51 ms.

**KVM is not qualified yet.** Claude's sandbox has no `/dev/kvm`. Codex is asked to run the qualification on Tom's PC with KVM required (below).

## Errors in this release's development, and what caught them

Scored against my own work. Environmental limits are not counted.
- **Splice omission.** The guest's reason-name lookup was still bounded at 20, so reason 21 printed no name. The TCG run of the new refusal (run 21) caught it.
- **Test construction:**
  - P=2 jobs with tournament size 3;
  - a random-job generator that could exceed the Q31 limit;
  - a wrong expectation that cos2pi(1/4) is +0. The contract gives −0, and the engine and model agreed.
  
  Each was found because the refusal was reported, not hidden.
- **Fuzzing ran unbounded** when a flipped high byte made a limit of billions of generations. Fixed by holding the limits' high bytes; this is not an engine finding.
- **The first HLT design assumed the BIOS had set LINT0.** It was found by measurement (above), not review.

## Decisions (with reasons)

1. **Built-in benchmarks rather than modules.** dev2's correctness, numerics and operators can be qualified completely now. The module ABI waits for the isolation decision, so nothing untrusted runs before it is made.
2. **Exact-reproducible doubles.** This is the spec's determinism requirement. It also makes later SIMD and GPU profiles testable bit for bit against dev2.
3. **Element genomes are 8-byte elements.** Stride, alignment and the codec stay uniform; type 5 indices fit in the same slot.
4. **A 1 kHz halt, not a doorbell.** ABI 2 has no interrupt from parent to guest. 1 ms of wake latency costs less than a CPU per idle guest.

## Limits

- KVM: to be qualified on Tom's PC.
- External fitness modules: not in this release.
- Autobuild runs without `UMI_BASELINE` and uses the QEMU on its PATH. Its results say so.

## Next: dev2's module ABI needs a decision on fitness module isolation

Untrusted ROM1 ELF fitness code needs one of:
- its own µMI per module;
- a ring-3 boundary below the engine;
- a trusted-modules-only rule.

**That is an architecture decision for Tom Dyer.** The built-in table and the fitness id in the engine context are already the place a module's entry would plug in.

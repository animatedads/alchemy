# rexxos_umi_ga v0.1-dev1: the native genetic algorithm µMI personality, milestone dev1

- **Architecture:** Tom Dyer.
- **Specification** (Native Genetic Algorithm µMI v0.1): ChatGPT.
- **Engine, personality shell, job contract, ooRexx classes, tests:** Claude (Opus 5.5).
- **Reused, unchanged:** µMI BIOS 3 by Muse (Muse Spark 1.3); `boot.S` and the `link.ld` base by ChatGPT (umi_shared_image), with Claude's 4–5 GiB mapping from umi_abi2_witness; the ABI 1 envelope parser `umi_mail::parse` by ChatGPT (rexxos_micro_mi dev37); crypto 0.8.6 on Foreign Runtime 0.22.6 and Runtime Reference 0.4; oorexx_logging 0.7.
- **Written by:** Claude (Opus 5.5), 15 Dec 2026.

dev1 in the spec's milestones: **scalar assembler engine, binary genomes, deterministic RNG, OneMax.** It is independently testable, and tested here.

## What it is

- `src/ga_core.asm`: the GA engine in NASM. 6,672 bytes of code with no data, globals or I/O. Baseline x86-64 only: it uses no POPCNT and no SSE. It provides xoshiro256** seeded by splitmix64 and checked validation of the whole job before anything runs. It lays out a bounded, double-buffered arena, evaluates OneMax, and implements tournament, rank and uniform selection; single-point, two-point and uniform crossover; bit-inversion mutation; elitism; three termination conditions; exact 128-bit statistics; and the result codecs.
- `src/ga_guest.asm`: the µMI personality shell in NASM. It runs on Muse's BIOS 3 → `boot.S` → long mode, and speaks the ABI 2 banks exactly as umi_abi2_witness dev4 qualified them: the boot descriptor, readiness, and run header with the sequence word last. Envelope validation goes through the µMI's own `umi_mail::parse` (via the 25-line shim `src/ga_envelope.cpp`), and the response uses the ABI 1 response envelope. There is no private boot, completion or acknowledgement protocol.
- Guest image: 12,416 bytes, loaded at 4 MiB with entry 0x400010. The arena is [8 MiB, 32 MiB) of the 32 MiB guest.
- `rexx/ga_job.cls`: `GaJob` builds a job and `GaOutput` reads a result. Both answer `~module_version` and `~module_lastChanged`. This is the estate side of the contract and the seed of dev5's controller.
- `docs/formats.md`: the contract, covering the slot directory, GA.CONFIG v1, the population codec, results, the arena, the exact execution order the RNG stream follows, the refusal codes, and the validation order.

## Qualification (`sh tests/run.sh`)

**Hosted: 11,167 checks, 0 failures.** These link the exact `ga_core.o` that goes into the guest.

| Spec stage | What passed |
|---|---|
| 1: known answers | splitmix64(0) = e220a8397b1dcdaf; xoshiro256** from {1,2,3,4} → 11520, 0, 1509978240; equal to Vigna's reference for 200 seeds × 1000 outputs; `uniform` and `chance` exactly as specified (20,000 draws each) |
| 1: operators | exchange, uniform crossover (bit conservation), mutation at rate 0 and 1, padding bits, OneMax = popcount (3,000 random cases) |
| 1: codec round trip | population in = population out (ids, genomes), output population accepted back as input, padding and duplicate ids refused at the record |
| 1: exact replay | same seed byte-identical; another seed differs |
| 1: differential | **1,500 random valid jobs**: the engine and an independent C reference model (`tests/host/ga_ref.c`, written from the contract with different algorithms: bit-by-bit crossover and fitness, qsort ordering, linear rank search, 128-bit sizing) agree byte for byte on every output, status, refusal and detail |
| 3: refusals | 45 named refusal cases, each matching the model, none leaving output; **4,000 corrupted inputs** with engine and model agreeing on every one (3,425 refused, the rest ran) |
| 2: quality (reported separately) | OneMax L=512, P=200: 10/10 seeds reach the optimum, mean 192 generations |

**QEMU (TCG), under Muse's BIOS 3 from the preloaded template: 30 checks, 0 failures.**

- Boot to READY; readiness in UP.
- Five completed jobs. Every output is byte-identical to the same `ga_core.o` on the host and to the C model, and run 9 replays run 1 byte for byte.
- Five refusals: configuration, unknown entry, wrong package identity, malformed envelope (rejected by `umi_mail::parse`) and `op=LOAD`. Each cleared Bulk OUT.
- 2²⁴ × 2²⁴ bits refused as ARENA_EXHAUSTION, never truncated.
- No guest fault; QEMU holds DOWN read-only; the template is unchanged after the run.
- Every envelope digest goes through crypto on the Foreign Runtime, and the harness checks the broker's evidence (`foreign.openssl.crypto`, COMPLETED) on each digest and fails rather than fall back. Progress is logged through oorexx_logging.

## Measurements (stage 6, as far as dev1 goes; this host, no KVM)

| | |
|---|---|
| Guest executable | 12,416 bytes (engine code 6,672) |
| Boot to READY | 460 ms, TCG, including QEMU start |
| QEMU PSS, waiting at READY | 30,857 kB (the whole TCG process, not the guest's pages) |
| QEMU PSS during a run (run 7) | 39,497 kB (same caveat) |
| QEMU PSS after the last completion | 39,505 kB (same caveat) |
| OneMax 512, P=200 to the optimum | 195 generations, 38,810 evaluations: 407 ms in the guest under TCG (polled every 50 ms), about 40 ms native |
| Population memory | `2·P·8W + P·40` bytes + 4 KiB state + one genome, computed before execution (docs/formats.md §7) |

Per-bit mutation dominates: one `next()` per genome bit per child, because that is the contract's canonical order. Concurrent-island scaling, durable checkpoint latency, migration and recovery latency are later milestones and are not measured here.

## Decisions taken in dev1, with reasons

1. **The tests are in C, the parent harness in ooRexx.** The engine's SysV entry points are called directly, and the oracle has to be an independent implementation, not the assembler run twice. Everything estate-facing (job building, the QEMU parent, crypto, logging) is ooRexx.
2. **The envelope parser is reused, not rewritten.** The spec says reuse the estate's interfaces. `umi_mail::parse` carries the µMI's malformed-record qualification. The C++ is freestanding and needs no runtime.
3. **Logical slots go into a slot directory at the start of Bulk IN and Bulk OUT.** This is a proposal: it assigns no mailbox offsets or GPAs, so the accepted µMI slot specification can still place them elsewhere.
4. **Probabilities are Q31** (v / 2³¹, with 2³¹ meaning always). That is exact, canonical, and makes both 0 and 1 representable.
5. **dev1 fitness is a signed 64-bit integer.** The descriptor carries FitnessType, so IEEE 754 in dev2 is a new value, not a redesign.
6. **Refusal codes 18 to 20 are added** (INVALID_SLOT_DIRECTORY, OUTPUT_CAPACITY_EXCEEDED, UNSUPPORTED_IN_THIS_RELEASE). Slots and fields reserved for later releases are refused, never silently ignored.
7. **The guest checks the built-in fitness identity as a hex string; it computes no hashes.** The identity is SHA-256 of `rexxos_umi_ga builtin fitness GA.ONEMAX v1` = `66951bc8…dfc8`. The parent owns digests (ABI 1).

## Limits

- TCG only: this host has no KVM. The stage-4 processor profiles beyond scalar are dev4.
- The guest console has no clock. Its lines are timestamped by the parent when relayed, as the µMI console route does.
- Readiness encoding is still unagreed in ABI 2. This uses the witness's line plus a `personality=` line.
- Not estate-qualified. The emulator scenarios are dev7, and per the spec nothing is described as estate-qualified until they pass.

## Next: dev2 needs a decision on fitness module isolation

dev2 brings ROM1 ELF fitness modules, numeric genomes and benchmark modules. Spec §9 says that read-only injection alone does not isolate native code at the same privilege level, and dev25's ROM1 profile says every admitted module must be trusted. Untrusted fitness code therefore needs one of these: its own µMI per module (the engine and module are then mutually distrustful only through the banks); ring 3 with the engine's pages supervisor-only and a syscall-free return path; or trusted modules only. **That is an architecture decision for Tom Dyer.**

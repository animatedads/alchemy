# rexxos_umi_ga v0.1-dev1.1: the native genetic algorithm µMI personality, milestone dev1, revised

- **Architecture:** Tom Dyer.
- **Specification** (Native Genetic Algorithm µMI v0.1): ChatGPT.
- **Engine, personality shell, native µMI process, job contract, ooRexx classes and tools, tests:** Claude (Opus 5.5).
- **Reused, unchanged:**
  - µMI BIOS 3 and the qemu-umi build: Muse (Muse Spark 1.3).
  - `boot.S` and the `link.ld` base: ChatGPT, with Claude's 4–5 GiB mapping.
  - `umi_mail::parse`: ChatGPT (rexxos_micro_mi dev37).
  - crypto 0.8.6 on Foreign Runtime 0.22.6 and Runtime Reference 0.4; oorexx_logging 0.7.
- **Review that led to dev1.1:** ChatGPT, on Tom Dyer's PC run of dev1.
- **Written by:** Claude (Opus 5.5), 15 Dec 2026.

dev1 in the spec's milestones is **scalar assembler engine, binary genomes, deterministic RNG, OneMax**. The engine, the contract and the correctness results are unchanged from dev1. dev1.1 corrects how dev1 measured and described itself, and qualifies its build properly. It runs against the frozen µMI baseline `umi-baseline-2026-12-15`.

## What dev1.1 corrects (ChatGPT's review of dev1, accepted)

| dev1 said or did | Fact | dev1.1 |
|---|---|---|
| "407 ms in the guest" | It timed the whole parent-side invocation: SHA-256, writing DOWN, 50 ms polling, reading UP. | Timing is separated into parts (below). Guest parts come from the guest's own TSC stamps, and the parent polls every 1 ms. |
| "About 10× native": 40 ms native against 407 ms TCG | A process-level `ga_host` run was compared with a full invocation. | Native, TCG and KVM run the same job through the same parent and the same protocol. The native column is a µMI process on the same bank files (`ga_native_umi`). |
| "Every hash goes through the Foreign Runtime" | False: `run.sh` checked the BIOS pin and the template with `sha256sum`. | Every digest, including the BIOS pin, the baseline's `SHA256SUMS`, the template, envelopes and outputs, goes through crypto on the Foreign Runtime, and the evidence is checked each time (`rexx/ga_digest.cls`, `tests/digest_files.rex`). Without the Foreign Runtime the run fails (rc 158). The native crypto classes remain the estate's degraded mode, never a test fallback. |
| Outputs compared by bytes only, `out_sha256` blank | The ABI makes the parent the owner of digests. | The parent digests every output on the Foreign Runtime and compares it with the host engine's digest, as well as the bytes. |
| NASM relocation warnings suppressed by name | No qualification behind the suppression. | Investigated, logged, verified and reconciled (below). |
| Guest image 960 bytes larger on Tom's PC | No explanation. | Attributed below. Every build now records its tools and per-object sizes. |

## Relocation warnings: investigated and qualified

- **What NASM is saying.** NASM's `reloc-*` warnings are off by default. In NASM ≥ 2.16.02, `-Wall` switches them on. They fire for each relocation NASM leaves for the linker, which means every reference from code to data in another section or to an external symbol. NASM's own description: "usually normal, but may not be handled by all possible target environments". The engine (`ga_core.asm`) has none, because all its state lives in the caller's arena.
- **Reproduced.** Built NASM 3.02 from source: the dev1 guest gives exactly the 21 absolute (64-bit) and 83 relative (32-bit) announcements in Tom's log. NASM 2.16.01 and 3.02 produce byte-identical object code.
- **A wrong fix, tried and reverted.** Moving the data into its own module doesn't help, because references to external symbols are announced too.
- **What dev1.1 does instead.** `tests/build.sh` still treats every assembler warning as an error. The `reloc-*` announcements are written to `build/nasm-relocations.log` rather than the terminal. `tests/qualify_link.rex` (ooRexx) then checks every relocation of every guest object, NASM's and the C++ compiler's alike:
  - it reads the target the linked image actually encodes;
  - it resolves the target independently, from the object's own symbols, the ld map's placement of each input section, or the final symbol table;
  - the two must be equal, and for merged strings the target bytes must be the original string;
  - every listed relocation must be accounted for;
  - the announced counts must equal the verified counts;
  - a one-byte corruption of a relocated field must be caught.
- **Result.** 164 relocations listed: 158 verified, 6 in sections the link discards (`.eh_frame`), 0 failed. NASM 3.02 announced 21 + 100 in `ga_guest.asm` (dev1.1's timing code adds 17), and all 121 were verified.

## Image size: attributed to the C++ compiler, confirmed on Tom's PC

| object | Claude's sandbox: g++ 13.3, NASM 3.02 | Tom's PC: g++ 16.2.0, NASM 3.02, binutils 2.45 |
|---|---:|---:|
| boot.o .text | 259 | 259 |
| ga_guest.o .text / .rodata | 1,841 / 1,577 | 1,841 / 1,577 |
| ga_core.o .text (the engine) | 6,672 | 6,672 |
| ga_envelope.o .text (shim) | 223 | 288 |
| envelope.o .text (`umi_mail::parse`) | 1,798 | 2,697 |
| guest image | 12,768 | 13,792 |

- Every NASM-built object is the same size on both hosts. NASM 2.16.01 and 3.02 were also shown to produce byte-identical objects.
- The whole difference is the two C++ objects. g++ 16.2 adds 899 bytes to the reused envelope parser and 65 to the shim, 964 bytes in all; the remaining 60 of the 1,024 is section alignment padding.
- In dev1 the same mechanism gave +960 (g++ 16.2 on Tom's PC against g++ 13 here; g++ 14 gives +480).
- The guest image is not claimed byte-reproducible across toolchains. The qualification compares outputs, and those are identical on both hosts.

## Qualification (`sh tests/run.sh`)

1. **Build:** the warning policy above, plus the build report.
2. **Link:** every relocation verified (above).
3. **Hosted:** 11,167 checks, 0 failures, unchanged from dev1. This includes 1,500 random jobs and 4,000 corrupted inputs, on which the engine and the independent C model agree byte for byte.
4. **µMI:** `tests/qualify_ga.rex`, in each column (native, TCG, KVM):
   - **Correctness:** ten invocations, with outputs byte- and digest-identical to the host engine and the C model, exact replay, five refusals that clear Bulk OUT, and DOWN held read-only by the process.
   - **Timing:** one fixed job, five times.
   - **Memory** (QEMU columns): the baseline's own method.
   - KVM is required when `UMI_REQUIRE_KVM=1`; otherwise its absence is recorded, not failed.

### On Tom's PC against the baseline, with KVM required: 104 checks, 0 failures

Run by Tom Dyer, 15 Dec 2026 (`evidence/dev1.1/run-tom-pc-baseline-native-tcg-kvm-20261215.log`).
- Platform: `umi-baseline-2026-12-15` (qemu-umi 8.2.2, binary 42cb9003…, BIOS 3, 724353a4…), its `SHA256SUMS` verified on the Foreign Runtime. openSUSE Tumbleweed, host TSC 2,995.2 MHz.
- Link: 163 relocations listed, 158 verified, 5 in discarded sections. NASM 3.02 announced 121 in `ga_guest.asm`, and all 121 were verified.
- Hosted: 11,167 checks, 0 failures.
- µMI: every column passes correctness, with outputs byte- and digest-identical to the host engine and the C model, and exact replay.

The timing job is OneMax with P=200, L=512, one elite, 200 generations and seed 7: 40,000 evaluations in every column. Figures are the median of 5 in ms, with the minimum in brackets.

| | input SHA-256 | envelope | pure engine | output SHA-256 | transport + completion | lifecycle |
|---|---:|---:|---:|---:|---:|---:|
| native | 0.273 (0.083) | 0.003 (0.003) | 46.345 (39.930) | 0.195 (0.152) | 0.613 (0.025) | 48.166 (41.230) |
| TCG | 0.206 (0.079) | 0.031 (0.022) | 547.786 (475.671) | 0.293 (0.191) | 0.505 (0.034) | 548.644 (477.104) |
| KVM | 0.213 (0.177) | 0.004 (0.004) | 48.583 (47.256) | 0.395 (0.344) | 0.928 (0.288) | 50.550 (49.223) |

- **Pure engine:** KVM is within 5% of native on the median (48.6 against 46.3 ms) and has the tightest spread. Native's best run (39.9 ms) was 16% faster than KVM's best. TCG is 11.8× native on the median (11.9× on the minimum) and 11.3× KVM.
- **Envelope processing:** 3 µs native, 4 µs KVM, 31 µs TCG.
- **SHA-256:** the parent-side digests cost 0.2–0.4 ms in every column, as they should, since they are the same parent-side obligation.
- **Transport + completion:** under 1 ms, bounded by the 1 ms polling.
- **TSC conversion:** checked against the parent's clock in every column (KVM: a 49.668 ms guest span inside the parent's 49.956 ms; TCG: 554.292 inside 554.924; native: 50.026 inside 50.639).
- **Boot to READY:** 51–52 ms in every column.

**Memory, the baseline's method** (four concurrent GA µMIs, readiness barrier, two waves of four jobs, whole QEMU processes' PSS; 8/8 outputs byte-identical to the host engine in each column):

| MiB | wave 1 waiting | wave 1 completed-held | wave 2 waiting | wave 2 completed-held | per µMI waiting | per µMI completed-held |
|---|---:|---:|---:|---:|---:|---:|
| GA µMI, TCG | 60.33 | 61.17 | 61.17 | 61.19 | 15.08 | 15.30 |
| GA µMI, KVM | 67.88 | 68.05 | 68.05 | 68.05 | 16.97 | 17.01 |
| Baseline Standard guest, KVM (Codex) | 68.82 | 108.71 | | | 17.21 | 27.18 |
| Baseline Standard guest, TCG (Codex) | 59.14 / 57.19 | 129.36 | | | | |

- **Waiting:** the GA µMI matches the baseline's Standard guest (KVM 16.97 against 17.21 MiB per µMI).
- **Completed-held:** stays flat, at 17.0 against 27.2 MiB per µMI, because a GA job touches a small arena.
- **One µMI alone:** 17.9 MiB under TCG and 21.2 under KVM at READY; 0.5 MiB for the native process.

### The same, in Claude's sandbox (no KVM): 69 checks, 0 failures, three runs

The platform is `umi-baseline-2026-12-15` (qemu-umi 8.2.2, binary 42cb9003…, BIOS 3, 724353a4…), with its `SHA256SUMS` verified on the Foreign Runtime. Host: Xeon at 2.1 GHz, constant and non-stop TSC.

The timing job is OneMax with P=200, L=512, one elite, 200 generations and seed 7: 40,000 evaluations in every column. Figures are the median of 5 in ms, with the minimum in brackets, from the third run.

| | input SHA-256 | envelope | pure engine | output SHA-256 | transport + completion | lifecycle |
|---|---:|---:|---:|---:|---:|---:|
| native | 0.542 (0.145) | 0.012 (0.008) | 36.177 (35.122) | 0.597 (0.436) | 0.477 (0.049) | 38.147 (36.869) |
| TCG | 0.255 (0.211) | 0.053 (0.048) | 350.187 (345.461) | 0.490 (0.348) | 0.787 (0.606) | 352.071 (347.171) |
| KVM | unavailable here | | | | | |

How each part is measured:
- **Input and output SHA-256:** parent-side, crypto on the Foreign Runtime, the same obligation in every column.
- **Envelope:** guest TSC from the sequence word seen to admitted, plus from engine done to published.
- **Pure engine:** guest TSC around `ga_run`.
- **Transport + completion:** the parent's time from publishing the sequence word to seeing the completion, minus the guest's span. It is bounded below by the 1 ms polling.
- **Lifecycle:** from input digest to output digest.
- **TSC check:** guest stamps are converted at the host TSC rate (QEMU's guest TSC runs at it), and every first run checks that the guest's span lies inside the parent's (TCG: 411.9 ms inside 412.5 ms).

**Run-to-run variance on this sandbox is large.** It is two shared cores. Across three full runs the pure-engine median was 427, 629 and 350 ms under TCG, and 43.3, 35.9 and 36.2 ms native. The TCG/native ratio here is therefore anywhere from 10× to 17× and is not a stable figure. Tom's PC run, above, is the one to quote.

**Memory, the baseline's method** (four concurrent GA µMIs, readiness barrier, two waves of four jobs, whole QEMU processes' PSS; 8/8 outputs byte-identical to the host engine):

| MiB | wave 1 waiting | wave 1 completed-held | wave 2 waiting | wave 2 completed-held | per µMI waiting | per µMI completed-held |
|---|---:|---:|---:|---:|---:|---:|
| GA µMI, TCG (this sandbox, three runs within 0.1 MiB) | 59.61 | 61.16 | 61.16 | 61.16 | 14.90 | 15.29 |
| Baseline Standard guest, TCG (Codex) | 59.14 / 57.19 | 129.36 | | | | |

Waiting is the same as the baseline's. Completed-held stays almost flat because a GA job touches a small arena, where the baseline's interpreter jobs touch much more.

One µMI alone: 19.6 MiB PSS at READY and 20.0 MiB after five timing runs (TCG). The native process is 0.3 MiB. Boot to READY is 53–55 ms under TCG and 52 ms native, with 1 ms polling.

## Finding for the baseline (Muse, Codex)

BASELINE.md describes the template mapping as `share=off, readonly=on`. On QEMU 8.2, `readonly=on` alone also makes `rom=auto` follow it: guest RAM becomes ROM, every write is discarded, and the guest never reaches READY (reproduced here with qemu-umi). A copy-on-write template needs `share=off,readonly=on,rom=off`, which is what dev1.1 uses. The baseline's parent script isn't in the archive, so this may be a summary omission rather than a script defect.

## Decisions (unchanged from dev1, with reasons)

1. **Tests in C, parent harness in ooRexx.** The engine's SysV entry points are called directly, and the oracle has to be an independent implementation. Everything estate-facing is ooRexx.
2. **The envelope parser is reused, not rewritten.** `umi_mail::parse` carries the µMI's malformed-record qualification.
3. **Logical slots go into a slot directory in Bulk IN and Bulk OUT.** A proposal, pending the accepted µMI slot specification.
4. **Probabilities are Q31.** Exact and canonical, with 0 and 1 both representable.
5. **dev1 fitness is a signed 64-bit integer.** FitnessType makes IEEE 754 a value, not a redesign.
6. **Refusal codes 18 to 20 are added.** Later-release slots and fields are refused, never ignored.
7. **The guest computes no hashes.** The parent owns digests (ABI 1).
8. **New in dev1.1: diagnostics only at UP+0x800.** It sits inside the ABI 2 readiness/diagnostic page, adds no new mailbox offsets, and no decision depends on it.

## Limits

- KVM is qualified on Tom's PC only. Claude's sandbox has no `/dev/kvm`.
- Autobuild runs without `UMI_BASELINE` and uses the QEMU on its PATH. Its results say so.
- The guest console has no clock. The parent timestamps relayed lines.
- Not estate-qualified: the emulator scenarios are dev7.

## Next: dev2 needs a decision on fitness module isolation (unchanged)

Untrusted ROM1 ELF fitness code needs one of:
- its own µMI per module;
- a ring-3 boundary below the engine;
- a trusted-modules-only rule.

**That is an architecture decision for Tom Dyer.**

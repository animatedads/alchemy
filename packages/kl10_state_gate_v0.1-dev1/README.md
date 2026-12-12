# KL10 state-gate — v0.1-dev1 (estate candidate)

An independent, **native ooRexx** read-only acceptance gate for the existing KL10 `KL10_STATE/1` architectural checkpoint format. It is designed to assist the authentic TOPS-20 V7 / KL10B 512K-memory replay, **not** to replace the KL10 CPU, simulate a power device, or fabricate a guest boot.

## Correct engineering frontier

The current KL10 sphere (`kl10.current-continuation`, v0.1-dev3) reports that a 256K configuration NXM at 071724/071730 was caused by insufficient installed core, not malformed PNRCOD. An authentic replay explicitly provisioned with 512K words ran another 10,848 instructions and arrived at a CST-age-zero fetch fault at 041342 (UPT vector 044414, ICOUNT 1253190). The previously preserved pre_041342 checkpoint **converges at the event but not as a full machine state**: APR and some AC left halves diverge. The original source baseline remains `f8a304b` until a newer KL10 package has been qualified.

The latest KL10 emulator *published on GitHub main* inspected during development was `packages/kl10_ipl_oorexx_v0.31-dev5-journal1`. The Library also contains a sha256 record for an independent `v0.31-dev6-memoryprofile1` artifact. This package **does not claim to incorporate or supersede** unpublished dev6 source, and makes no updates to the CPU, Massbus, journal or memory subsystem.

## What this gate does

`KL10StateGate.cls` reads complete `KL10_STATE/1` **text** freezes using only ordinary ooRexx and bounded sequential I/O. It validates known structural markers, accounts for all 8x16 AC words, required CPU/APR/PI/PAG records, BUSCOUNT/BUS, optional DTE/RH20/MBTAPE attachments, PAGE/WORD counts and 36-bit numeric ranges, and compares all serialized architectural fields **including the *declared* memory SHA-256 value**. `profileBounds()` checks whether a parsed page set stays within an explicitly supplied 256K or 512K physical-page boundary; the caller must prove that installed-core profile separately.

It does **not** recompute `MEMSHA256` or load devices, validate the provenance of the source state, compare unrecorded microarchitectural or UPT/TLB details, or authorize checkpoint promotion. When serialized records match, the strongest result is `CANDIDATE_ONLY` with `qualified=0`. To promote, call the authentic `KL10State~load` path to verify digest/schema/attachment contents, replay from the authorized 512K image, and independently compare complete CPU/APR/PAG/PI/UPT/CST state and page-fault frame.

## Native ooRexx r13938 / estate emulator use

```sh
./run_tests.sh
rexx bin/kl10-compare.rex /path/authentic.kl10state /path/candidate.kl10state
```

The CLI returns 0 for candidate equality **only**, 1 for divergence, 2 for usage and 3 for invalid input. Never promote a checkpoint because the CLI returned 0; its output explicitly warns that guest memory digest is unverified. No historical tapes, host private keys, native libraries, guest binaries or checkpoint files are bundled.

For an estate emulator MI, copy the source package into an admitted working directory with installed `rexx` and `rexxc` (5.3.0), run `./run_tests.sh` without root or networking, and record the ooRexx version, host and profile along with the test result. The same scripts work in ordinary Linux as in a guest MI, with no host-path assumptions. Real guest boot and device access remain outside this package.

## Review gates

Source-reference invariants: no synthetic NXM recovery pages, no forced registers, no replay of tainted future checkpoints, no unqualified `pre_041342` machine-state promotion, no baked-in tape/media, no hidden guest instruction effects, and no implicit 512K default in the existing KL10 emulator.

See `docs/QUALIFICATION.md` for observability, limitations and the next acceptance step. Technical architecture: Tom Dyer. Additive ooRexx qualification tool: ChatGPT GPT-6.

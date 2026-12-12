# Reasoned Thought v0.2-dev4 — source-excerpt binding and estate grid

Architecture: Tom Dyer. Implementation and qualification: ChatGPT GPT-6.
Public corpus: MAH (Egypt) v SSHD [2023] EWCA Civ 216 (official National Archives Find Case Law).

## Accepted baseline / immutable source boundary

This dev4 delivery is an additive overlay on accepted `oorexx_reasoned_thought_v0.2-dev2` (Git tree 7822a5042383f9d6d0223166bcd4f57101b14707, Autobuilder receipt `20261212T095900Z-CHATGPT-oorexx_reasoned_thought-v0.2-dev2-admission.json` status PASS). Nothing in existing EvidenceCombiner, EvidenceAdmissionAudit, Ground, Proposition, ProofBundle, FactsMatrix, MAH JudgmentReasoningLedger, StandardApplicationAudit or test fixtures has been modified.

## New classes

- `JudgmentAnchorAudit.cls` supplies a **quote-lookup** gate from `JudgmentReasoningLedger~node(id)` to a caller-loaded paragraph excerpt. It refuses a substituted paragraph, a missing paragraph, a quote absent from the declared excerpt, and duplicate binding IDs. `auditLedger` reports one deterministic, detached result per ID sorted by ID. It does **not** fetch source documents or authenticate their digest.
- `GridJudgmentAnchorJob.cls` is a pure ooRexx class implementing the *actual grid emulator job API* `init(data,rows) / steps / zero / add / compute(k) / report(total)`. Transport input has a header then rows of `source-paragraph|claimed-paragraph|anchor|declared_excerpt`. The emulator drops the header. The output is four nonnegative additive counts: MATCH, WRONG_PARAGRAPH, ANCHOR_ABSENT, INVALID_ROW. The final report contains `truth-certified=NO`. Every step is deterministic and the count addition is associative/commutative, so replay/failover cannot change the semantics if the Grid/RTO2 platform is correct.

## Critical scope ceilings

1. Source paragraphs and quoted excerpts are **caller supplied**. The class does NOT verify the National Archives text, source identity, cryptographic hash, completeness or interpretation. A match is `EXCERPT_MATCH_ONLY`, **not** proof that a legal claim follows from the quotation.
2. `SOURCE_PARAGRAPH_NOT_SUPPLIED` means a *limited search* cannot decide the relationship. It does not prove a quote or an event does not exist.
3. The public test uses six short official-court phrase fragments and intentionally incomplete/synthetic excerpts. It is not a verbatim full-judgment corpus.
4. `CA_OUTCOME` remains an externally recorded decision, never one computed by the model.
5. This package contains no private application evidence. The UK-RESIDENT sample is synthetic. The public MAH sample is labelled ANY; labels do not indicate any factual confidentiality classification.
6. The returned source digest string is **declared**, not hash-checked. This is not source authentication and not a signed court record.

## Native qualification with user-supplied r13938

```
export LD_LIBRARY_PATH=/path/to/extracted-deb/usr/local/lib
export REXX_BIN=/path/to/extracted-deb/usr/local/bin/rexx
sh tests/run_judgment_anchor.sh
```

Expected three source/job suites: 17 quote-binding guards, 10 grid-job method guards, 7 actual fixture transport guards, all PASS. The separate `sh tests/test_emulator_wrapper.sh` checks only POSIX wrapper-to-Bash launch and missing-dependency refusal (2 guards); it is NOT a Grid execution. Uses the existing `corpus/mah_egypt/src/JudgmentReasoningLedger.cls` from the accepted dev2 tree.

## Real estate emulator (not a replacement/mock)

The qualification scenario is `examples/mah_grid_failover.scn`. Its JOB lines point at the *actual class file* `../src/GridJudgmentAnchorJob.cls` and request two RTO2 parts. Public MAH paragraph anchors are ANY; an entirely synthetic second job is UK-RESIDENT, with a live MI kill during step 3 and a probe of US MI-NYC. The accepted grid is `packages/rexxos_grid_emulator_v0.1-dev17` and must be run with accepted Foreign Runtime/Storage/Queue dependencies, not a replacement transport.

```
cd /path/to/alchemy/packages/oorexx_reasoned_thought_v0.2-dev4
REPO_ROOT=/path/to/alchemy REXX_BIN=/path/to/rexx \
  sh tests/run_grid_emulator.sh
```

Set `GRID_EVENTS` to retain logs. The scenario has explicit `EXPECT PASS`, `EXPECT PROMOTED`, `EXPECT REFUSED`, and `EXPECT AUDIT UK-RESIDENT items on non-UK MIs: 0` gates; `EXPECT-NOT JOB ERROR`, `SPLIT BRAIN`, `FAIL`. It is VIRTUAL clock, seed 42 and should be replayed twice with a byte-equal event digest. **Do not mark the emulator gate PASS from the unit tests.** An absent exact dependency returns BLOCKED, never an invented pass.

## Autobuilder / source of truth

This package is submitted only as `autobuild/inbox/<submission-id>/package` with `integration.json` and a final second-commit `ready.json`, via the canonical Git sender or the documented provider-API fallback when the sandbox cannot reach GitHub. A receiver result and terminal receipt are needed before calling the dev4 package accepted on main. The integration test suite only runs deterministic, dependency-light native qualification; the full Grid scenario requires the separate estate closure and is an explicit host qualification, not silently skipped.

## Negative/adversarial cases

- Wrong cited paragraph containing a tempting shared phrase: refused by claim-citation list gate.
- Correct paragraph but missing exact quote: `ANCHOR_NOT_IN_SUPPLIED_EXCERPT`.
- Source excerpt not loaded: `INCOMPLETE_SOURCE_SNAPSHOT`, never negative truth.
- Caller mutating a ledger snapshot or an audit result: original record preserved.
- Reversed part-combination order, repeat of any step, and zero identity: identical aggregate.
- REAL grid live kill: expect a lawful promotion and unchanged final aggregate; non-UK delivery must remain zero.

## Not yet qualified

A complete official judgment parser/anchoring service, source authentication via native Crypto, proof of semantic warrant, real multi-site grid run on the accepted estate host, signed authority/residency policy, and any form of automated refugee-status decision.

## Submission correction

The initial immutable dev3 Autobuilder submission used `sh` to invoke Grid Emulator's Bash entrypoint. That would fail because the entrypoint uses `set -o pipefail`. It is superseded by a new immutable submission with `exec bash`, an explicit launcher smoke test, and no changes to the accepted parent source. Do not modify or reuse an already READY branch; use the successor submission ID.

## Supersession and admission status

An initial immutable v0.2-dev3 submission was ready with an incorrect shell handoff to the Bash Grid launcher. The sender does not alter ready branches. v0.2-dev4 is the corrected successor, targets a new published tree, adds a transport smoke gate and requires its own terminal receipt. The old submission is not equivalent and must not be treated as fully emulator-qualified.

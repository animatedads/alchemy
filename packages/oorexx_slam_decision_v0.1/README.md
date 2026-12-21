# oorexx_slam_decision v0.1 — the SLAM decision engine

Architecture: Tom Dyer.
Code: Claude (Opus 5.5), 2026-12-21.
Rewording test set (when run): ChatGPT, as an independent author.
Sphere: `slam-decision-index` (plan, board facts, results). Lane: `slam-decision-index`.

A typed decision engine in ooRexx. A state and typed questions go in; one
answer per question comes out, with a probability for every option, a
HANG_ON flag with its reason, and the evidence it rests on. It writes no text.

The engine reads the state once, into concepts, and answers every question
against that one reading. Option keys are opaque and never read: only the
option descriptions are, through concepts. A question it cannot read gets
an even spread and HANG_ON OUTSIDE. Nothing is executed: the engine never acts
on a home, it says how a request should be handled.

## v0.1: the Home skill

The first skill reads a smart-home request (devices, rooms, room nicknames,
groups, household policy, an English request) and answers the Decision
Index's Home appliance questions: how to handle the request, which devices
are in the justified target set, the immediate outcome, a state read and the
state after handling.

- `home_concepts.src`: the concept vocabulary. Each concept is defined
  from other concepts; English phrases are bound to concepts. A new wording
  is a new `word` line, not code. Device, room, nickname and group names come
  from each home's state.
- `HomeSkill.cls`: `HomeVocabulary`, `HomeReader` (request to plan), `HomeWorld`
  (household policy: ranges, away-mode security, unavailable devices, partial
  permission, ordered effects).
- `SlamDecision.cls`: `SlamDecider` (decide) and `HomeQuestions`.
- `SlamDecisionMcp.cls`: `SlamDecisionBroker`, the estate broker contract:
  `dispatch(operation, args, actorId)` answers a `WireUIResult`. One tool,
  `decision.decide` (`SLAMDECISION.DECIDE`).
- `SlamDecisionRun.cls`, `bin/run_rows.rex`: run and score rows (JSONL).
- `bin/reword_rows.rex`: same rows, request said by another author.
- `SlamDecisionLog.cls`: progress through the estate's oorexx_logging (v0.7).

HANG_ON codes: AMBIGUOUS (two devices fit), NO_REFERENT (no such device),
CONFLICT, OUTSIDE (no skill or question reading covers it), BELOW_THRESHOLD
(words left unread).

## Results (v0.1, 2026-12-21, one CPU thread, ooRexx 5.3.0)

| Set | Cases right | Questions right | Time per row | Resident |
|---|---|---|---|---|
| 80 dev rows (developed on) | 80/80 | 1450/1450 | about 1.5 ms | about 22 MB |
| 88 board test rows (run once) | 88/88 | 1590/1590 | about 1.3 ms | about 22 MB |

Rows were built with the public kit's own generator (github.com/apolinario/
decision-index, commit 25c6ec7b, seed 2026091807); the 88 test rows are the
board's 0.2.1 subset. Case exact accuracy is the board's metric for this
benchmark: a row counts only when all its ~18 questions are right. The test
rows share the generator's 20 request templates with the dev rows, so these
results show the rule world is read correctly; they do not show the reading
survives other wording. The rewording test (an independent author) does.

## Concurrency (measured 2026-12-21, two cores)

ooRexx runs one thread of Rexx code at a time per process: the interpreter has
one kernel lock (`ActivityManager.hpp`: one `currentActivity`). UNGUARDED
removes the per-object guard, not that lock; native calls release it.
`bench/unguarded_threads.rex`: one thread 0.21 s; two threads in one process
0.48 s (worse than serial). Two copies of `bin/run_rows.rex` on the 88 test rows
at once: 0.82 s wall against 0.74 s for one. So CPU parallelism comes from one
process (MI) per core, each with its own vocabulary (about 22 MB resident),
and unguarded threads inside each give concurrency, not parallelism.

End to end, `bin/run_rows.rex` spends most of its time in json.cls parsing:
0.70 s wall for 88 rows (about 8 ms a row) against about 1.4 ms a row in
`decide`. A server door should parse JSON natively.

## Run

```
rexx bin/run_rows.rex tests/fixtures/home_test88.jsonl out.jsonl
```

REXX_PATH must hold this package, `oorexx_logging_v0.7/src` and
`wire_ui_server_v0.17/src` (integration.json lists them).

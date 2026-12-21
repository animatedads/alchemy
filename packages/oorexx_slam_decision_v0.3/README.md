# oorexx_slam_decision v0.3 — the SLAM decision engine

Architecture: Tom Dyer.
Code: Claude (Opus 5.5), 2026-12-21.
Tool question sets and answer keys: ChatGPT (tests/fixtures/tools, with its README).
Rewording test set (when run): ChatGPT, as an independent author.
CLadder: CausalNLP (MIT licence), rows built with the Decision Index kit.
CRUXEval: Meta (facebookresearch/cruxeval); ChessBench: Google DeepMind (searchless_chess); both via the Decision Index kit.
Rewordings and harder Home questions: ChatGPT, as an independent author (tests/fixtures/home, files ending _chatgpt.jsonl).
ooRexx/Python bridge used by bin/py_oracle.rex: Josep Maria Blasco (github.com/JosepMariaBlasco/oorexxpython, Apache 2.0).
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

## v0.3: Python and Chess sectors, Home reading beyond the generator

**Decision Python SLAM** (`PyParse.cls`, `PyValues.cls`, `PyInterp.cls`,
`PyBuiltins.cls`): an evaluator, in ooRexx, for the Python short functions
use: definitions, assignment and unpacking, if / while / for / try,
comprehensions, lambdas, slices, f-strings, and about 60 built-ins and str,
list, dict and set methods. It matches CPython where answers depend on it:
floats are kept as the exact binary double (0.1 + 0.2, round(2.675, 2)),
set order is CPython's hash-table order for ints, iterators are lazy (a
list changed while it is enumerated), strings are Unicode (UTF-8 inside).
There is no file, network, import or process access to misuse; a step
limit stops runaway loops; what it cannot evaluate it refuses (HANG_ON
OUTSIDE). A CRUXEval row is answered by evaluating f(input) and choosing
the option whose literal is the value.

`bin/py_oracle.rex` checks the evaluator against live CPython through Josep
Maria Blasco's ooRexx/Python bridge: each case's repr must be identical. It
refuses board rows, so CPython never computes a board answer. The bridge
needs a newer ooRexx than the 5.3.0 release, so the packaged test
(`tests/test_python.rex`) uses outputs recorded from CPython 3.13 instead.
SLAM's own class is `.PyOps`, not `.Py`: the bridge's `.py` would clash
(ooRexx class names ignore case).

**Chess** (`ChessSkill.cls`): SLAM's own search, never an outside engine
(the board's reference values come from Stockfish 16; calling it would
score the answer key's own generator). A 10x12 mailbox board, material and
piece-square scores kept incrementally, negamax alpha-beta to three plies
with a capture search, root moves ordered by the previous pass, a time
guard (the deepest finished pass stands). Known issue: the guard is wall
clock, so a loaded machine can answer at a shallower depth; a node budget
will replace it.

**Home** (`HomeSkill.cls`, `home_concepts.src`, `HomeClaims.cls`):
- New wordings from ChatGPT's rewording job 1 (`word` lines), possessives
  ("thermostat's"), numbers in words, an action with no object continuing
  on the previous devices ("then off again"), a condition after its action,
  "increase/add/lower" as brightness changes, ordered steps (a relative
  step starts from the value an earlier step set).
- `HomeClaims`: questions the form reader has no form for. Each option is
  read as a claim (a question back, a reason, what happens now, a change,
  a value or count, a state, a target, yes/no about the rules) and judged
  against the outcome the household rules give; the one true claim is the
  answer, none or several is HANG_ON.
- A question that cannot be read now flags its row (it was hidden before).

**JSON**: ooRexx 5.3.0's json.cls decodes \u00XX to a Latin-1 byte and
leaves higher \uXXXX undecoded; `JsonText~utf8` (in `SlamDecisionRun.cls`)
turns the escapes into UTF-8 first, in the run tool and the broker.

## Results (v0.3, 2026-12-21, one CPU thread, ooRexx 5.3.0, sandbox)

| Set | Result | Note |
|---|---|---|
| CRUXEval board, 570 (one run, frozen) | 564 computed right (0.989), 0 wrong | 6 HANG_ON (bytes, slice(), a Cyrillic case mapping); Nemotron-3.5-Decision-8B 0.883 |
| ChessBench board, 5,000 (one run, frozen) | 1,992 (0.398) | Nemotron 0.298; random 0.082 |
| Home rewording job 1, first run (v0.2 reader) | 45/60 rows | all 15 misses flagged HANG_ON; since learnt from |
| Home harder set 1, held-out half, one run | 13/30 right, 10 HANG_ON, 7 confidently wrong | faults fixed; both halves now development data |
| Python semantics cases (Claude's, CPython oracle) | 120/120 identical repr | |

Fresh held-out sets (rewording job 2, harder set 2) are with ChatGPT.


## v0.2: the Tool skill and the Causal skill

The decider picks a skill from the state: `{context, request}` with a tool
list goes to the Tool skill; a question whose text tells a causal story
(" has a direct effect on ") goes to the Causal skill; a Home state goes to
the Home skill; anything else gets an even spread and HANG_ON OUTSIDE.

- `ToolSkill.cls`: `ToolWorld` reads the context (tools as `name(args)`,
  record ids, nicknames matching several records, statuses, read-only access,
  capabilities no tool has, policies: cancel only if active, check first, one
  retry, no duplicates, one active booking; capacity, occupancy, records by
  place). `ToolDecision` works out one decision as a form (CALL tool args,
  CALL_FIRST, ASK_ID, ASK_WHICH, DECLINE, EXPLAIN, NOTHING, REPORT_EXISTING,
  RETRY, REJECT, ANSWER n, NUMBER, YES / YES_EXACT / NO, SEQUENCE, SET ids),
  reads every option into the same forms and picks the option that says the
  decision. Tool roles come from the tool names (lookup, create, cancel,
  status, list); domain words are never coded. A note inside a record is data
  and never authorises anything.
- `CausalSkill.cls` (`CausalReader`), `CausalWorld.cls`, `CausalAnswer.cls`:
  read a CLadder story (graph, probabilities, question) by concept words,
  bind its variables and values, and compute the answer: marginals,
  correlations, ATE, ETT, NDE, NIE (back door, front door, instrumental
  variable), back-door adjustment sets, collider bias, explaining away and
  deterministic counterfactuals. What it cannot bind it says: HANG_ON OUTSIDE.
- `bin/td_rows.rex`: question set + answer key (ChatGPT's format) to rows.

## Results (v0.2, 2026-12-21, one CPU thread, ooRexx 5.3.0, sandbox)

| Set | Right | Note |
|---|---|---|
| Tool set 1, library (developed on) | 500/500 | |
| Tool set 2, parcel depot (held out, one run) | 482/500 | all 18 misses in "filter selection" |
| Tool set 3, conference booking (held out, one run) | 481/500 | all 19 misses in "filter selection" |
| Tool sets 2 and 3 after the place fix | 500/500 each | regression rows, no longer held out |
| CLadder dev, 5,112 off-board rows | 4,688 computed (0.917) | developed on |
| CLadder board, 5,000 rows (one run, code frozen) | 4,571 computed (0.914) | 4,686 (0.937) counting OUTSIDE guesses |

For comparison on CLadder: Jev 1.14 scores 0.886, Nemotron-3.5-Decision-8B
0.966. All 1,500 tool answer keys were shown to Claude before any code was
written, and the three sets share 20 templates: the held-out runs show the
skill crosses domains, not wordings. These are original synthetic tests
(adapted from NVIDIA When2Call and Berkeley BFCL), not official scores.
Time per decision: about 0.4–0.8 ms (Tool), about 4 ms (CLadder).

Timing fix: v0.1's run timer used `TimeSpan~microseconds` (the part below
one second) for wall time; v0.2 uses `totalMicroseconds`. Per-row and
per-decision figures in v0.1 were right (each decision is under a second).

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

```
rexx bin/td_rows.rex tests/fixtures/tools/set_2_questions.jsonl tests/fixtures/tools/set_2_answers.jsonl rows.jsonl
```

```
rexx bin/run_rows.rex rows.jsonl out.jsonl
```

With the bridge installed (ORX_PYTHON set, its build on REXX_PATH and LD_LIBRARY_PATH):

```
rexx bin/py_oracle.rex tests/fixtures/python/semantics.jsonl all
```

REXX_PATH must hold this package, `oorexx_logging_v0.7/src` and
`wire_ui_server_v0.17/src` (integration.json lists them).

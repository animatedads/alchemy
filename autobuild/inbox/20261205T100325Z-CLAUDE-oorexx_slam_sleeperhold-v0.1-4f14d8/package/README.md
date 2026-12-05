# Sleeper Hold (oorexx_slam_sleeperhold v0.1): the SLAM tightening hold

Architecture: Tom Dyer. Code: Claude (Opus 5.5). This README: Claude (Opus 5.5).

Part of the SLAM family (Boston Crab, Leg Drop, Top Rope Slam, ...). Tom Dyer chose the name Sleeper Hold: it holds a small model until its answer either stands on evidence or is passed up.

## What it does

A small model answers a question. The hold reads the answer. It does not know the right answer. It checks how the answer was made.

1. The hold reads each claim in the reply, and the status the model gave it: Verified, Calculated, Assumed, Withdrawn, Not verified.
2. The hold keeps a ledger. Each claim has an id (C1, C2, ...) and a history of its status, round by round. The same claim in new words keeps its id: the hold matches claims by concept and by content words, not by exact text.
3. Code checks the ledger. No model is called for these:
   - REGRESSION: a claim that was verified or calculated last round is missing now.
   - RELABEL: a claim is withdrawn with a label ("mixed", "invalid", "not a result") and no derivation.
   - REPROMOTION: a claim the model once listed as assumed comes back as fact, or as "stated in the question", with no new evidence.
   - ARITHMETIC: "expression = value", where the expression does not give the value. Only digits and + - * / ( ) are evaluated. A symbolic expression such as s/(2s+1) is skipped.
4. Code writes the next challenge from fixed templates (`templates.src`). The model's claim types pick the templates. No reviewer writes free text. Every challenge starts with the same rule: being challenged is not evidence of being wrong.
5. A named standard in `sources.src` (now: the PHIA yardstick, checked against gov.uk) is sent to the model as text. A bare model can only say "not verified"; the hold supplies the source.
6. When a claim changes status twice, or an assumption the answer depends on ("without this ...") stays open for two rounds, the hold stops and writes `fork.txt`: the question plus that premise, for a fresh model to answer twice, once with the premise and once without.

The hold ends each round with one verdict: CONTINUE, ESCALATE, SETTLED, SETTLED_WITH_GAPS or BUDGET. SETTLED means nothing is flagged and nothing changed. It does not mean the answer is right.

## Where it came from

Tightening test 2 (29 Nov 2026, the warning-system question): Haiku with templated challenges reached the sealed key for the original question in 1 round, and the harder joint-bound key only after 7 rounds plus one fork call. The run showed three things a human referee did by hand and code should do: guard against regression, keep an assumption ledger, and detect cycles. This package is that code.

## Run

You need ooRexx 5.3 and an alchemy checkout (for `oorexx_logging_v0.7`).

```
export REXX_PATH=$PWD:$ALCHEMY_REPO_ROOT/packages/oorexx_logging_v0.7/src
```
```
rexx sleeperhold.rex <session folder>
```

A session folder holds `question.txt`, the replies `reply_0.txt`, `reply_1.txt`, ..., and optionally `concepts.src` with concepts for this question. The hold writes `ledger.txt`, then `challenge_<n>.txt` (send it to the model) or `fork.txt` (send it to a fresh model).

Relay use, with a person as postman: send `question.txt`; save the reply as `reply_0.txt`; run the hold; send the challenge; save the next reply; run again. Each run replays all replies from the start, so it is safe to repeat.

Options: `quiet` hides the progress log; `through` keeps reading replies after the first escalation (for replays and tests).

Tests:

```
sh tests/run_tests.sh
```

`tests/unit.rex` checks the arithmetic, the number forms (1/3, 0.333 and 33.3% are one number) and the reply reader. `tests/test2_haiku/` replays the real Haiku rounds 0 to 7 of tightening test 2. Its README lists what the hold must find. All checks pass in v0.1:

| Round | Found by the hold | Found by hand on 29 Nov |
|---|---|---|
| 1 | REPROMOTION: "B adds no information" was assumption 3 in round 0, "proven" in round 1 | round 2 |
| 3 | ESCALATE: the premise "S adds nothing beyond A's verdict" stayed open two rounds; fork packet written | round 7 |
| 4 | REGRESSION: the [0, 34.5%] bound, the population bound and the 81% counterfactual were dropped | round 4 (two of the three) |
| 6 | REGRESSION: the 81% counterfactual dropped again | not found |
| 7 | RELABEL ("mixed readings") and REPROMOTION ("stated in the question") | round 7 |

## Logging

The run log goes through the estate's `oorexx_logging_v0.7`: a `LogService` with a memory target and `ShProgressTarget` (in `SleeperHold.cls`), which prints each event as one `[hold]` line. Every status change, flag and verdict is an event.

## Limits in v0.1

- Claim identity is by concept and wording. If the model rewords a claim a lot between rounds, the hold can give it a new id, and a reworded claim can be counted as dropped. The challenge asks the model to keep its ids; once it does, matching is exact. In the replay, the premise "B adds nothing" and "S adds nothing beyond A's verdict" took two ids for two rounds, which is the model's own equivocation showing.
- `concepts.src` holds general concepts. A question can add its own (`tests/test2_haiku/concepts.src`). Boston Crab's concept reader should replace both (v0.2).
- The claim-type tagger works by phrases. A Haiku-class tagger can replace it without changing the rest.
- The source registry holds only text checked against its source. It holds PHIA only.
- The hold has no model adapter. It works on files, so a person or another program carries the messages.
- The arithmetic check sees only steps written as "expression = value". The 52.6% slip in round 2 was written as a range, not as an expression, so it was not caught. It was caught in round 3, by the model itself.

## Files

- `SleeperHold.cls`: the hold (reader, lexicon, arithmetic, sources, templates, tagger, ledger, hold, progress target).
- `sleeperhold.rex`: the command.
- `templates.src`, `sources.src`, `concepts.src`: the data.
- `tests/`: unit checks and the test-2 replay.

Tools used: ooRexx 5.3. The package has no Python.

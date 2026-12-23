# oorexx_cornerman_rules v0.1-dev1

Architecture: Tom Dyer. Code and text: Claude (Opus 5.6), 23 December 2026.
Rule engine used, not changed: oorexx_business_rules v0.1-dev13, by ChatGPT.
Core: oorexx_cornerman v0.1-dev29. Lane: cornerman-rules.

A Cornerman plugin. A customer declares a decision endpoint: the facts of a
request, the outputs, and rules in any supported language. Cornerman then
answers requests to it. No language model takes part in a decision.

| Tom Dyer asked for | Tool | Answer |
|---|---|---|
| 1. Are the rules compatible? | `rules.check` | COMPATIBLE, COMPATIBLE_WITH_GAPS or INCOMPATIBLE, with each fault, its place in the text, and a request that shows it |
| 2. Which rules fit this request? | `rules.select` | every rule: SELECTED, OUT_OF_SCOPE, NOT_IN_FORCE or SCOPE_UNKNOWN, and why |
| 3. A decision from many rules | `rules.decide` | DECIDED, CLARIFY, GAP, CONFLICT, INVALID or RULE_ERROR, and what each rule said |
| 4. Gaps | both | ranges of the facts where no rule speaks; for one request, the nearest rows and the test that each failed |

Also `rules.publish`, `rules.list`, `rules.languages`, `rules.convert_dmn`.

## A declaration

See `examples/loan.json`.

- `fields`: name, type (NUMBER, STRING, BOOLEAN, DATE, RELATION), and limits:
  `values`, `min`, `max`, `whole`. Limits matter: they say which requests are
  allowed, so the check looks for gaps there and nowhere else.
- `outputs`: name, type, `values`, and `combine`, how several opinions become one.
- `rules`: `id`, `language`, `version`, `definition`, `output`. Optional:
  `applies` (field to test; the rule is used only then), `from` and `until`
  (first and last day, both included), `priority`, `mandatory`, `map` (what the
  rule says, to a value of the output). A rule that says `NONE` has no opinion.
- `derived`: a name given by one rule and read by others.
- `otherwise`: the value of an output when no rule speaks. The answer says so.

`combine`: ANY (all must agree), UNIQUE (only one may speak), SEVEREST (first in
`values`), PRIORITY (highest number), SUM, MIN, MAX, COLLECT (a list). For the
first four a `mandatory` rule that speaks silences those that are not mandatory.

## Languages

| Language | Reads | For |
|---|---|---|
| DECISION-TABLE 1 | numbers, text, true/false, dates | tables with the DMN hit policies (this package) |
| FEEL 1.5-profile2, profile1 | numbers | one expression. Not full FEEL |
| DATALOG positive-2, positive-1 | relations, numbers | facts and clauses with one query |
| NORMATIVE snapshot-1 | numbers, dates | oblige, prohibit, permit |
| NUMERIC-DECISION 1, LITERAL-DECISION 1 | numbers; nothing | one limit; a constant |

"Numbers" includes true/false as 1/0 and a date as YYYYMMDD. A rule that reads
text in a language that has none is refused with that reason. A new language needs
the engine's plugin contract and one line in `RulesLanguages`.

    policy UNIQUE
    age | country || decision
    < 18 | - || "REJECT"
    [18..65) | "UK","IE" || "APPROVE"

## What PROVED means

A rule that only compares facts with limits says the same everywhere between two
limits, so one request for each interval stands for all of them. The check runs
the real rules on those: that is PROVED. Where a rule calculates with a fact that has no
short list of values, compares two facts, or the cases are too many, the answer is SAMPLED: what is
reported is real, and something may be missing. Relations are NOT_ANALYSED.
`proof` is about gaps, `conflicts` about conflicts; they can differ.
Conflicts under PRIORITY or with mandatory rules are SAMPLED when the cases are
too many to walk.

## Publishing

An endpoint with an error is not published. One with gaps needs `accept_gaps`. A
published version never changes; every decision names its version and SHA-256.
Each customer's library is in that customer's own zoned store.

## Install

The plugin needs `oorexx_business_rules_v0.1-dev13` on Cornerman's REXX_PATH and a
line in `plugins.book`, signed by Tom Dyer. Nothing is installed or sealed yet.

## At a shell

    rexx bin/rules.rex check examples/loan.json
    rexx bin/rules.rex decide examples/loan.json examples/loan.facts.json
    rexx bin/rules.rex dmn examples/approval.dmn holiday 1

## Limits

- The core passes scalar arguments, so declarations and facts travel as JSON text.
- The store has no "write only if absent": two publishes of one new version at the
  same moment could both be accepted, and the later text would stand.
- DMN import takes decision tables and simple expressions. Contexts, functions,
  invocations and imported models are named and left out.
- The check is synchronous. 60 rules on 10 fields took 9 seconds here.
- Without OpenSSL the digest runs in Rexx and takes seconds. In the core it does not.
- It tells whether rules are consistent and complete, not whether they are right
  or lawful.

## Tests

`rexx bin/run_integration.rex .` with ALCHEMY_REPO_ROOT set. The Cornerman core
test builds librexxsql.so unless REXXSQL_LIB names one. `tests/brute.py` is Python
on purpose: a judge that shares no code with the thing it judges. Results:
`MEASUREMENTS.md`. DMN models of the kit are not in the package.

# Measurements, v0.1-dev1

Code: Claude (Opus 5.6). Judge program and this text: Claude (Opus 5.6). 23 December 2026.
All on the frozen code; SHA-256 of the files Rules*.cls together bd9e290f58491464099eeb637227fbc761b08afcb5dc25535a6d417b20263811.
CmRulesSurface.cls was corrected after the freeze (two version methods); no measurement below runs it.

## M1. Random rule sets against a separate judge

`tests/brute.py` decides every request one at a time and shares no code with the
package. Random tables, expressions, scopes, dates, priorities, mandatory rules.

| Run (seed) | Rule sets | Requests against the reported ranges | Decisions | Disagreements |
|---|---|---|---|---|
| plain (414243) | 1,000 | 2,803,584 | 59,136 | 0 |
| with computed values (515253) | 600 | 1,119,650 | 35,442 | 0 |
| first 400 of the plain run, gaps and conflicts searched apart | 400 | 1,015,602 | 23,514 | 0 |

6,809 examples given with gaps and conflicts: each shows what it says.
136 of the 600 computed sets were SAMPLED and said so; their ranges are not in
the count, their examples and decisions are. In the third run conflicts were not
proved for 168 sets, which said so; 7,106 conflicting requests were not reported there.

Does the comparison see faults? Five were planted, one at a time; all five were seen.
It found two real faults during the work: conflicts left out while the answer said PROVED, and
(from an example, after which the sets with computed values were added) a sampled gap written as if it held for every value.

Not covered by M1: Datalog, obligations, COLLECT, SEVEREST with lists, DMN import.
One author wrote both programs, so a shared misunderstanding would not show.

## M2. DMN Technology Compatibility Kit (dmn-tck, Apache 2.0, commit 83608b15)

31 models with decision tables, split by a hash of the folder name before any
was read. Results compared, not only models.

| Half | Models complete | Results right | Wrong answers |
|---|---|---|---|
| development (12) | 9 | 28 of 36 | 0 |
| held, one run after freezing (19) | 9 | 40 of 98 | 0 |

All 18 complete models are simple decision tables: every hit policy tried passed. The rest
use functions, contexts, invocations, lists, times or durations. Those were
named as not supported. This is not DMN conformance.

## Speed (2 cores, ooRexx 5.3)

- One decision, rules read again each time: about 30 ms to read a table of 200 rows or
  60 rules, then 2 to 8 ms to decide. The digest adds seconds without OpenSSL.
- Check of 60 rules on 10 fields: 13,585,151,250 cases, gaps and conflicts
  PROVED in 9 seconds, 13,311 steps.
- 1,500 rounds of damaged input: every one answered, no stop. (Before the last two corrections; the
  package test repeats 60 rounds.)

# Measurements, v0.1-dev3

Code, judge program and text: Claude (Opus 5.6). 23 December 2026.

| What | Seed | Result |
|---|---|---|
| M5 hostile paths, queries and values (`tests/roads.py`, Python urllib as judge) | 777001 | 60,000 calls: 29,000 carried or redirected, 31,000 refused, 0 broken out or changed |

RulesGateway.cls as measured: SHA-256 455cba001fe315973141453a99a4b4c22de81e2a82b89bd7c49f0dab0151dfa1.
Five faults were planted. The judge saw four; for the fifth (a client setting a name that the target's own
address sets) it had no check, and one was added before the run above. unit_gateway.rex tests that case too.

500 rounds of damaged definitions and calls: the program never stopped, and no call went to another host.

Time of one gateway call with Cornerman's own OpenSSL, 60 rules, 100 calls, the target's time not included:
52 ms on average, 73 ms at the slowest (`tests/time_gateway.rex`). All plugin work runs on one activity, so
that is about 20 calls a second for a node.

**Not covered.** No call has been carried over a network: the carrier in every test is a stand-in. How a real
target reads an address that is correct but unusual. Response splitting in a real server.

The measurements of dev2 (rules, branches, impact) were not repeated. The classes that they measured changed in
version numbers, and RulesMake.cls, RulesQuestions.cls and RulesBook.cls in lines for the gateway.

---

# Measurements, v0.1-dev2

Code, judge programs and text: Claude (Opus 5.6). 23 December 2026. Frozen code: SHA-256 of
Book, Plain, Questions, Make, Endpoint, Cells, Judge, Check, Decide, Impact, Tests, Table, Fields, Say
(Rules*.cls, in that order) 6b8faaa2515ac1d1b05d457164e2ff2abc809f6fcbe8957a078da5ea1ac46b12.
RulesDesk.cls and RulesReport.cls were changed after the freeze in one thing: in an example, answers to
questions are listed apart from parameters.

| What | Seed | Compared with a separate Python judge | Differences |
|---|---|---|---|
| M3 branches, merges, dates, regions | 90210 | 500 histories, 4,576 steps, 25,700 calls: the answer, the rule and its revision | 0 |
| M4 impact | 90211 | 600 pairs, 2,082,297 requests (669,849 changed), 2,195 examples | 0 |
| M1 again, now with LATEST | 90212, 90213 | 750 rule sets, 2,064,902 requests, 44,478 decisions | 0 |

The judges see faults: seven were planted. Five gave differences and two stopped the program with an error.
For M3, M4 and M1 a cheap digest stood in for SHA-256, for speed; no answer depends on it.
In 63 of the 750 sets of M1 a value is computed and the check said SAMPLED.

Damaged input: 400 rounds through rules, endpoints, notes, releases, calls, tasks, reports and the HTTP
answer. The program never stopped.

In the real core (v0.1-dev31, OpenSSL), 60 rules on 10 parameters: the slowest of all calls 0.67 s
(release); a decision about 4 ms after the rules are read. The check is SAMPLED at that size and the release says so.

DMN kit repeated as a regression check: 28 of 36 and 40 of 98, as in dev1, 0 wrong. The second half is no longer unseen.

**Not covered.** No customer's rules. No real LLM and no real API: a stand-in gave the replies. Questions
in M3 and M4. One author wrote the program and the judges, so a shared misunderstanding would not show.

---

# Measurements of v0.1-dev1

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

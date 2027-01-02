# Changelog

## 0.1-dev18 (2027-01-02, Claude (Opus 5.6), free-coder chat; architecture Tom Dyer)

- integration.json no longer puts /usr/local/lib and /usr/lib into LD_LIBRARY_PATH, and
  bin/estate_env.sh puts the library folder of the rexx in use first. Before, a machine with two
  ooRexx builds ran the tests on the older library. No other change; no specs were written.

## 0.1-dev17 (2026-12-31, Claude (Opus 5.6), free-coder chat; architecture Tom Dyer)

- Prompt rule 10: file paths are relative to the program's folder; /dev/stdin is not a file, and
  reading standard input is a gap while Plan42 names no capability for it. Six stored specs read
  /dev/stdin as a file. Plan42 (from plan42_alchemy_bridge dev33) refuses such a path when the
  program runs, but validate accepts it, so the fault would not show in the counts.
- Two tests for the rule. No code changed. No specs were written with the new rule yet.

## 0.1-dev16 (2026-12-31, Claude (Sonnet 5.6), free-coder chat; architecture Tom Dyer)

- Pitfall lint P3: the test spelt one class DateTime and dateTime. Harmless when run, but the
  lint step of the ALCHEMYTEST form stops on it (dev14 and dev15 both). Nothing else changed.
- First version run by Claude with ooRexx built from source (5.4.0): offline suite and lint pass.

## 0.1-dev15 (2026-12-31, Claude (Sonnet 5.6), free-coder chat; architecture Tom Dyer)

- credit.sh now picks the newest Plan42 itself: the highest v0.1-devN holding tools/plan42c.py
  (compared as a number). Up to dev14 it was fixed at dev27, five versions behind by 31 Dec.
  plan42= still overrides. The choice is logged.
- Prompt rule 9: no invented op or capability name, including stand-ins such as
  preferred_placeholder_unused (the dev27 census holds dozens of *placeholder* names).

## 0.1-dev14 (2026-12-27, Claude (Opus 5.5), free-coder chat; architecture Tom Dyer)

- Fix: src/FcRosetta.cls would not load in dev12 and dev13 (Error 6.1, unmatched comment on
  line 1). The dev12 header note named a run folder path containing a slash followed by an
  asterisk, which opens a nested ooRexx comment that never closed. Found by Tom's test run of
  dev13. Every Rexx file is now checked for comment and string balance before packing.

## 0.1-dev13 (2026-12-24, Claude (Opus 5.5), free-coder chat; architecture Tom Dyer)

Tom: add the missing capabilities to Plan42 rather than repair the specs.
- fc_rosetta.rex revalidate=1: plan42c again on specs that already have a result; the earlier
  result is kept in the record as plan42c_before.
- ./credit.sh revalidate: that over every run folder (only the tasks each holds, via taskList),
  runs still going left alone, then the corpus report again. No key, no API call.
- Test: Gamma's invented op becomes known (fixture FAKE_P42_KNOWS); revalidate makes it valid,
  keeps the earlier rc 4, and the report drops it from gaps.txt.

## 0.1-dev12 (2026-12-24, Claude (Opus 5.5), free-coder chat; architecture Tom Dyer)

- ./credit.sh report (FcCorpusReport, new): reads every run's tasks/*/record.json, so it works
  while runs are going; writes ~/work/corpus/summary.md, best.jsonl, gaps.txt and census.tsv.
- fc_rosetta.rex taskList=FILE: only the task ids listed in FILE (for a targeted run over gaps.txt).
- Tests: report over the in-turn credit runs (gaps, best spec, census, summary), taskList.

## 0.1-dev11 (2026-12-24, Claude (Opus 5.5), free-coder chat; architecture Tom Dyer)

From Tom's live credit run:
- Sonnet 5.5 and Opus 5.5 now ask for adaptive thinking at effort low. The API refused
  thinking between_tools for Opus 5.5 ("Use thinking.type.adaptive ... output_config.effort low"),
  which the estate client's thinkingOff sends for the 5.5 frontier models. Haiku keeps disabled.
  The Opus run stopped itself after 5 refused tasks (stopAfterFailures), spending nothing.
- credit.sh no longer hangs after starting the first background run (the launcher captured the
  output of "nohup ... &" and the background run held the pipe open). No capture; pid to
  <work>/<run>.pid; running runs are found from the process table and left alone by start.
- Tests: background start must return within 30 s and the runs must finish on their own; the
  fake curl refuses between_tools and requires adaptive + effort low for Sonnet and Opus.

## 0.1-dev10 (2026-12-24, Claude (Opus 5.5), free-coder chat; architecture Tom Dyer)

- Test fixture only; the runner is unchanged from dev9. Tom's run of dev9's tests: 128 of 129.
  The fake curl required thinking {type:disabled} on every call, but the estate Anthropic client
  correctly sends {type:between_tools} for Sonnet 5.5 and Opus 5.5 (they reject disabled), so the
  fake refused every Sonnet and Opus call. It now checks the right form per model, records the
  model first, and the test checks that Sonnet's and Opus's specs were stored.

## 0.1-dev9 (2026-12-24, Claude (Opus 5.5), free-coder chat; architecture Tom Dyer)

Tom: "create one script and one delivery where I can paste in a new api key".
- credit.sh: asks for the key with echo off and keeps it in the environment of the processes it
  starts only; then FcCreditRun (new) checks the kit, runs the 5-task Haiku check (no paid run
  unless a spec passes --validate), and starts the four capped runs ($5 Haiku, $30 + $30 Sonnet
  shards, $23 Opus every 4th task). `status` and `stop` modes. Logged through oorexx_logging.
- Defaults to Plan42 dev27 (plan42-harvest chat, REQ-00015237: dev26's --compatibility could call
  an invalid spec native); dev26 when dev27 is absent.
- bin/estate_env.sh: the REXX_PATH and LD_LIBRARY_PATH set-up, shared by run.sh, credit.sh and
  the test runner.
- Test fixture plan42c writes runtime_unresolved, as the real tool does (REQ-00015237).

## 0.1-dev8 (2026-12-24, Claude (Opus 5.5), free-coder chat; architecture Tom Dyer)

For Tom's decision of 24 Dec 2026 to spend about $90 of expiring API credit on Plan42:
- Spec label from the node specification's Version line (1.9 on Plan42 dev26). Plan42 dev20 and
  later reject a spec whose label is older than its nodes; dev7's prompt asked for "1.1".
- Prompt rule 9: use a preferred.* capability only when the node specification names it
  (dev6's trial: Haiku invented preferred.data.random_permutation and random_sample).
- FcPriceCard (new): Haiku, Sonnet and Opus 5.5 list prices; every reply priced from its tokens.
- maxCostUsd=5: the run stops before the next task once this much is spent. Unknown models refused.
- every=N and shard=K/N for spreading the corpus over models and processes.

## 0.1-dev7 (2026-12-18, Claude (Opus 5.5), free-coder chat; architecture Tom Dyer)

From Tom's second 5-task trial (dev6, Plan42 dev9):
- JSON repair turn. Both 15-puzzle replies ended normally (end_turn, 4,997 and 2,921 tokens) but
  were not JSON: one closing brace too many in a long one-line expression (line 189 col 11, line
  127 col 16). A non-JSON reply now gets one repair request with the bracket diagnosis
  (FcJsonBrackets, new) and the broken text; no task statement is sent again. Option repairs=1.
- Resume: a stored non-JSON reply is repaired once instead of being kept as done; after its repair
  reply is stored it is not asked again.
- Plan42 system prompt rule 8: expressions at most four levels deep; inner parts go into variables.
- Bridge prompt gate, option bridgeMaxPromptTokens=2000 (estimate: characters / 2.5). The bridge
  hung on the largest prompt in both trials (100-prisoners unittest, about 3,100 input tokens) and
  every later request timed out at 300 s. A request over the gate is recorded as skipped too_long.
- README: run Haiku and the 1.3B as two passes, so bridge timeouts do not expire Haiku's cache.

## 0.1-dev6 (2026-12-18, Claude (Opus 5.5), free-coder chat; architecture Tom Dyer)

- Depends on oorexx_plan42_harvest v0.1-dev1 again (published on main 18 Dec 2026) and drops
  dev5's copy of its support classes. dev5 failed ALCHEMYTEST (REQ-00012553): the copied classes
  asked .FcRosettaBuild for their version, a class they could not see from their own package.
- Keeps every other dev5 change.

## 0.1-dev5 (2026-12-18, Claude (Opus 5.5), free-coder chat; architecture Tom Dyer)

From Tom's 5-task live trial (dev4, Plan42 dev9):
- Haiku output cap 4096 -> 8192: two 15-puzzle specs were cut off at 4096 and were not JSON.
- plan42c's own Python is kept as python.plan42c.py (deterministic reference): the 1.3B's
  Python for 100-doors dropped DOOR_COUNT and tangled its loops; plan42c called the same spec native.
- Haiku wall time measured here (wall_ms). The estate Anthropic client's latencyMs reads only the
  microseconds field of its TimeSpan (147 ms reported for a ~4 s call); kept as client_latency_ms.
- A bridge failure logs where to look: the trial's 100-prisoners call hit CL_OUT_OF_RESOURCES on
  the GPU, and OpenVINO warns the driver may hang afterwards (the next task failed in 1 s).
- No dependency on oorexx_plan42_harvest: it is not in git and its working-tree copy was removed.
  Its support classes are copied as src/FcSupport.cls (credit kept in the file header).

## 0.1-dev4 (2026-12-18, Claude (Opus 5.5), free-coder chat; architecture Tom Dyer)

- run.sh and tests/run_tests.sh set LD_LIBRARY_PATH to the Foreign Runtime build folder and
  crypto's native folder, as oorexx_crypto_v0.8.6's integration.json does. dev3 on Tom's PC
  hashed with native ooRexx ("Foreign Runtime not available: SYNTAX rc=98").
- The test now fails unless run.log shows hashing through the Foreign Runtime.

## 0.1-dev3 (2026-12-18, Claude (Opus 5.5), free-coder chat; architecture Tom Dyer)

Faults found by Tom's local run of dev2's offline test, both Claude's:
- SysMkDirPath is not in Tom's ooRexx 5.3 (Error 43.1). Replaced by fcMkDirs, one SysMkDir per
  level; tested.
- The fence test compared stripped code with no newline, but extracted code deliberately ends in a
  newline (strip removes blanks, not newlines). The test now expects the newline.

## 0.1-dev2 (2026-12-18, Claude (Opus 5.5), free-coder chat; architecture Tom Dyer)

- unittest stage (Tom): a second, separate bridge request writes a unittest file from the Plan42
  and the generated Python; stored, not run, marked as model-written and unverified.
- validate stage (advised by the plan42-harvest chat, REQ-00012509): plan42c.py --validate and
  --compatibility python3 recorded beside each spec, when plan42c= is given.
- dev1 was never qualified: its ALCHEMYTEST form left the estate packages out of "depends".

## 0.1-dev1 (2026-12-18, Claude (Opus 5.5), free-coder chat; architecture Tom Dyer)

First version. Rosetta Code task statements -> Plan42 (Claude Haiku 5.5, cached system prompt)
-> Python (local DeepSeek-Coder 1.3B on the OpenVINO bridge). Stores both; no grading.
Built on the estate Anthropic and OpenAI-compatible providers and the plan42-harvest support
classes. Offline test with fixture tasks and a fake curl.

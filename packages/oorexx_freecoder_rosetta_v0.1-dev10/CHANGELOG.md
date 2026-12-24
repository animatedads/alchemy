# Changelog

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

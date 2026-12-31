# oorexx_freecoder_rosetta v0.1-dev17

free-coder corpus run: every Rosetta Code task statement becomes

1. a **Plan42 specification** written by Claude Haiku 5.5 (cached system prompt: free-coder's
   instructions plus Plan42's own `PLAN42_NODE_SPECIFICATION.md`), and
2. the **Python** that the local DeepSeek-Coder 1.3B (OpenVINO bridge on the Arc GPU, port 8009)
   generates from that Plan42, and
3. a **unittest file** the 1.3B writes in a second, separate request (Tom, dev2).

When `plan42c=` points at Plan42's `tools/plan42c.py` (dev9 or later), each spec also gets
`--validate` (rc 0, or rc 4 with the unknown ops: the "needs node X" census) and the python3
`--compatibility` status (native / emulated / unresolved), kept beside it.

All of it is stored. Nothing is graded or run yet (Tom Dyer, 18 Dec 2026). The unit tests are
model-written and their expectations unverified: in Tom's first trial the 1.3B asserted that
`count_negative([-1, -2, -3])` is 1.

Architecture: Tom Dyer. Code: Claude (Opus 5.5), free-coder chat (Rasen Falcon lane `free-coder`).

## Licence handling

Rosetta Code content is GFDL 1.2. Only `Task/<id>/00-TASK.txt` (the statement) and
`00-META.yaml` (its URL) are read; no code sample is read. The statement is sent to Haiku but
never stored: a record keeps the task id, the URL and the statement's SHA-256. Haiku is told to
write in its own words.

## The API-credit runs: one command (dev9)

```
./credit.sh
```

It asks for an Anthropic API key (paste it; it is not shown, not written to any file, not put on
any command line, not logged), then:

1. checks the kit and logs each item: key present, Rosetta `Task` folder, Plan42 node
   specification and its spec label, `plan42c.py` (by default the highest Plan42 `v0.1-devN` under `~/alchemy-autobuild/repo/packages`),
   `run.sh`, and no earlier runs still going;
2. runs 5 tasks on Haiku and stops, starting nothing paid, unless at least one spec passes
   `plan42c --validate`;
3. starts four capped runs in the background, each in its own folder under `~/work`:

| run | model | tasks | cap |
|---|---|---|---|
| p42-haiku | Claude Haiku 5.5 | all | $5 |
| p42-sonnet-1 | Claude Sonnet 5.5 | shard 1/2 | $30 |
| p42-sonnet-2 | Claude Sonnet 5.5 | shard 2/2 | $30 |
| p42-opus | Claude Opus 5.5 | every 4th | $23 |

```
./credit.sh status
```

```
./credit.sh stop
```

```
./credit.sh report
```

`report` (dev12) combines every run folder, finished or still running, into `~/work/corpus/`:
`summary.md` (per run: specs, JSON, valid, invalid, repaired, failed, cost, cost per valid
spec; how many tasks have a valid spec from one, two or three runs), `best.jsonl` (per task, the
valid spec of the first run in preference order Opus, Sonnet, Haiku), `gaps.txt` (tasks with no
valid spec anywhere) and `census.tsv` (every unknown op, capability, field and label problem
`plan42c --validate` reported, counted, with the models that used it). A targeted run over the
gaps: `./run.sh ... taskList=~/work/corpus/gaps.txt`.

```
./credit.sh revalidate plan42=~/alchemy-autobuild/repo/packages/plan42_alchemy_bridge_v0.1-devNN
```

`revalidate` (dev13) runs a newer `plan42c` over every run folder's stored specs, keeping each
earlier result in the record as `plan42c_before`, then writes the corpus report again. No key,
no API call: for when Plan42 gains the capabilities the census asked for.

`status` reports each run's tasks, valid specs, spend against its cap and whether it is still
running; `stop` ends them. Running `./credit.sh` again resumes: finished tasks are kept. A
resumed run's cap counts from that start. Progress goes to `~/work/credit.log` and each run's
`run.log` (oorexx_logging). Options: `rosetta=` `plan42=` `nodespec=` `plan42c=` `work=`
`background=` `check=`.

## Run (Tom's PC)

```
cd oorexx_freecoder_rosetta_v0.1-dev17
ANTHROPIC_API_KEY="$(cat /path/to/ant.key)" ./run.sh /path/to/RosettaCodeData /path/to/plan42_alchemy_bridge_v0.1-dev26/spec/PLAN42_NODE_SPECIFICATION.md /path/to/out plan42c=/path/to/plan42_alchemy_bridge_v0.1-dev26/tools/plan42c.py limit=5
```

Give Haiku Plan42 dev9's node specification (1.2), not dev4's: it lists the new nodes.

Drop `limit=5` for the full run. Re-running resumes: a task's Plan42 and its Python are kept,
so only missing work is done. A reply that was not JSON is repaired once on resume (dev7) and
then kept.

Two passes (dev7, from Tom's 5-task trial): the bridge hangs on long prompts, and while it waits
out a 300 s timeout Haiku's 5-minute prompt cache expires. So run Haiku first, then the 1.3B:

```
./run.sh ... stages=plan42,validate
```

```
./run.sh ... stages=python,unittest
```

Options: `stages=plan42,validate,python,unittest` `plan42c=PATH` `unittestMaxTokens=1024` `limit=N` `only=id,id` `haikuModel=claude-haiku-5-5`
`haikuMaxTokens=8192` `bridge=http://127.0.0.1:8009/v1/chat/completions`
`bridgeModel=deepseek-coder-1.3b-openvino` `lowerMaxTokens=1024` `retries=3`
`retrySeconds=20` `stopAfterFailures=5` `repairs=1` `bridgeMaxPromptTokens=2000` `maxCostUsd=5` `every=1` `shard=1/1`.

## Models, cost cap and sharing the corpus (dev8)

`haikuModel=` may name `claude-haiku-5-5`, `claude-sonnet-5-5` or `claude-opus-5-5`. Every reply
is priced by `FcPriceCard` from its token counts (Anthropic list prices, 24 Dec 2026, USD per
million tokens: Haiku 5.5 0.10 in / 0.50 out / 0.01 cache read; Sonnet 5.5 2 / 10 / 0.10;
Opus 5.5 4 / 20 / 0.20). `maxCostUsd=` (default 5) stops the run before the next task once this
run has spent that much; the progress log shows the running total on every Plan42 line. A model
with no price is refused, because the cap could not work.

`every=N` takes every Nth task; `shard=K/N` takes task i when i mod N = K-1. Give each process
its own output folder.

The spec label is the node specification's own version (its `Version:` line, 1.9 on Plan42
dev26): Plan42 dev20 and later reject a spec whose label is older than its nodes. A node
specification without a `Version:` line is refused.

## JSON repair (dev7)

When Haiku's reply is not JSON, the run sends one repair request: the broken text and where its
brackets stop balancing (`FcJsonBrackets`, line and column), on the same cached system prompt,
without the task statement. In the trial both 15-puzzle specs had one closing brace too many in a
long one-line expression. Both replies are kept (`plan42.reply.txt`, `plan42.repair.reply.txt`);
`plan42.json` is written only from JSON. The record carries `haiku_repair` (tokens, cost,
`problem`), `plan42_repaired`, and the first spec's hash as `plan42_unrepaired`. The system prompt
also asks Haiku to keep expressions at most four levels deep.

## Bridge prompt gate (dev7)

In both trials the bridge stopped answering on the largest prompt (100-prisoners, about 2,400 and
3,100 input tokens) and every later request then timed out. A bridge request whose prompt is
estimated over `bridgeMaxPromptTokens` (characters / 2.5; measured about 2.8 characters a token,
so the estimate runs high) is not sent; the record says `skipped: too_long` with the estimate.
`bridgeMaxPromptTokens=0` turns the gate off.

## Output

```
out/
  run.log                      progress log (oorexx_logging v0.7)
  index.jsonl                  one record per task
  tasks/<id>/plan42.json       Haiku's Plan42 (only when the reply parsed as a JSON object)
  tasks/<id>/plan42.reply.txt  Haiku's first reply when it was not JSON (kept)
  tasks/<id>/plan42.repair.reply.txt  the reply to the one repair request (dev7; kept, not re-asked)
  tasks/<id>/plan42.validate.txt  plan42c --validate output (unknown ops), when plan42c= is given
  tasks/<id>/plan42.compat.json   plan42c --compatibility for python3, when plan42c= is given
  tasks/<id>/python.plan42c.py  plan42c's own deterministic Python, when plan42c= is given (dev5)
  tasks/<id>/python.py         the 1.3B's Python from plan42.json
  tasks/<id>/test_python.py    the 1.3B's unittest file (second request); not run
  tasks/<id>/record.json       url, statement sha256, Haiku model/tokens/cache/cost/latency/attempts,
                               plan42 bytes/sha256, bridge tokens/at_token_limit, python bytes/sha256
```

`at_token_limit` marks Python that used every allowed output token: the bridge reports
`finish_reason: stop` even when it cut the reply off.

## Credentials

The key is read from `ANTHROPIC_API_KEY` by the estate Secret Broker and handed to curl on stdin
by the estate Anthropic client (v0.5): never on the command line, never in a file. The test proves
it is in no output file and no log. The local bridge needs no key (`FC_BRIDGE_TOKEN`, default
`local`, fills the provider's credential slot).

## Reused estate components

| package | used for |
|---|---|
| oorexx_ai_provider_anthropic_v0.5 | AnthropicMessageClient, cached system prompt, cost |
| oorexx_ai_provider_openai_compat_v0.6 | the local bridge call |
| oorexx_ai_access_v0.6, oorexx_secret_broker_v0.2, alchemy_objects_v0.8 | their foundations |
| oorexx_plan42_harvest_v0.1-dev1 | P42hLogging, P42hHasher, P42hJson, P42hShell |
| oorexx_logging_v0.7, oorexx_crypto_v0.8.6 (+ runtime_reference_v0.4, oorexx_foreign_runtime_v0.22.6) | progress log, SHA-256 |

## Tests (offline)

```
PACKAGES=~/alchemy-autobuild/repo/packages bash tests/run_tests.sh
```

Fixture tasks written for the test (no Rosetta text) and a fake curl that plays both Anthropic
and the bridge: fences, module names, task listing, the whole run through `run.sh`, a prose reply
kept and not lowered, an overloaded reply retried, the key absent from every output file and the
log, statement text absent, resume makes no calls, stage and task selection, and every class's
`module_version` / `module_lastChanged`.

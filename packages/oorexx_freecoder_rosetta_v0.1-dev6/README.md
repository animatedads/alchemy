# oorexx_freecoder_rosetta v0.1-dev6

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

## Run (Tom's PC)

```
cd oorexx_freecoder_rosetta_v0.1-dev6
ANTHROPIC_API_KEY="$(cat /path/to/ant.key)" ./run.sh /path/to/RosettaCodeData ~/alchemy-autobuild/repo/packages/plan42_alchemy_bridge_v0.1-dev6/spec/PLAN42_NODE_SPECIFICATION.md /path/to/out plan42c=/path/to/plan42_alchemy_bridge_v0.1-dev9/tools/plan42c.py limit=5
```

Give Haiku Plan42 dev9's node specification (1.2), not dev4's: it lists the new nodes.

Drop `limit=5` for the full run. Re-running resumes: a task's Plan42 (or prose reply) and its
Python are kept, so only missing work is done.

Options: `stages=plan42,validate,python,unittest` `plan42c=PATH` `unittestMaxTokens=1024` `limit=N` `only=id,id` `haikuModel=claude-haiku-5-5`
`haikuMaxTokens=8192` `bridge=http://127.0.0.1:8009/v1/chat/completions`
`bridgeModel=deepseek-coder-1.3b-openvino` `lowerMaxTokens=1024` `retries=3`
`retrySeconds=20` `stopAfterFailures=5`.

## Output

```
out/
  run.log                      progress log (oorexx_logging v0.7)
  index.jsonl                  one record per task
  tasks/<id>/plan42.json       Haiku's Plan42 (only when the reply parsed as a JSON object)
  tasks/<id>/plan42.reply.txt  Haiku's reply when it was not JSON (kept; not re-asked)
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

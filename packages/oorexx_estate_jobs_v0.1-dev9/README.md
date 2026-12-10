# oorexx_estate_jobs v0.1-dev9 — the Estate Jobs framework

Architecture: Tom Dyer. Design and code: Claude (Opus 5.5). 7–8 Dec 2026.

One framework app that gets every estate service a long job needs ready once, so jobs declare their work instead of rebuilding queues, logs and recovery each time. The design, with the topics, the decider, authorization, zones, GPU units and the failure table, is in `docs/DESIGN.md` (draft 5). Knowledge Field's Wikipedia job (ChatGPT) and the performance_slam Learner are its first applications.

## Stage 1: the kit check (dev2: the 7 Dec security, fabric, GPU and placement releases)

```
. ./env.sh
rexx bin/estate.rex check
```

`check` does seven things:
1. Finds every estate package in `config/components.json` in the repository (`$ESTATE_REPO`, default `~/alchemy-autobuild/repo`), read-only.
2. Resolves each entry package's `::requires` graph against those components only. Anything else is a required issue, listing where the repository has the file.
3. Writes a dependency lock, and has General ooRexx Deployment v0.1-dev5 materialise and verify an exact namespace (`state/namespace`).
4. Builds native libraries (`libforeign_runtime`, `libcrypto_compat`, `rxprocessnative`, `rxshellposix`) from their components' own source in `state/native`. It never builds in the repository. It reuses a library only while both the source tree hash and the library's own hash match, so a damaged library is rebuilt.
5. Loads each component in a clean process under that namespace.
6. Reports each component's version, and every substitute used where a pinned version is not in the repository.
7. Boot probe: loads all entries together in one process (42 in dev5) (one crypto.cls, one StorageZoning class). It installs the Crypto Foreign Runtime provider as `up` will, and proves from the broker's evidence that a published SHA-256 and SipHash-2-4-128 vector were answered by OpenSSL. With `crypto.requireAccelerated` true (the default), the native fallback fails the check.

Everything goes through oorexx_logging v0.7, to stderr and `state/estate.log`.

`check` also probes Queue Fabric's encrypted transport between two brokers on this machine, one way and both ways at once, under a hard time limit (`state/transport.txt`). A failed probe does not fail `check`, because the kit is still sound, but it stops `up`.

## Stage 2: nodes (dev3; dev4 runs them on Queue Fabric v0.9-dev7)

Nodes and their addresses are in `config/estate.json`. Run each node in its own terminal (or under systemd):

```
. ./env.sh
rexx bin/estate.rex up decider
rexx bin/estate.rex up pc
```

Then, from any terminal on the same machine:

```
rexx bin/estate.rex status
rexx bin/estate.rex ping pc
rexx bin/estate.rex assign-test pc
rexx bin/estate.rex down all
```

Each node writes `state/nodes/<id>/node.log` and `status.txt`. Link keys are in `state/secrets` (mode 600). Setting `ESTATE_TRACE=1` logs every step of a node's loop.

`tests/stage2.rex` runs three nodes in a scratch copy, including a SIGKILL of the decider. `tests/run.sh` runs it whenever `check`'s transport probe passes on the machine, which it does with Queue Fabric v0.9-dev7.

## Stage 3a: units (dev5)

An application is a subclass of `EstateApp` (`src/EstateApp.cls`), named in `config/estate.json` `apps`. The framework's own, `estate.count`, counts lines, words and bytes of a text in byte ranges cut at line starts, then reduces the counts.

With the decider and an MI up (stage 2):

```
rexx bin/estate.rex put sample.txt
rexx bin/estate.rex submit estate.count request.json --wait
rexx bin/estate.rex plans
rexx bin/estate.rex status decider
```

`put` prints `MATERIAL <objectId> <sha256> <bytes>`. A request for `estate.count` names that object and the number of units:

```json
{"input": "sha256:<digest>", "units": 6}
```

`submit --wait` follows the plan to COMMITTED or FAILED and exits 0 only on COMMITTED.

What happens to a unit, and to every kind of failure, is in `docs/DESIGN.md`, Stage 3a. In short:
- every unit of every plan is on one durable queue, `ESTATE.UNITS`, and is acknowledged only when its result is recorded;
- it is placed by Job-to-Node on an MI with a free runner, under an Ed25519-signed, journalled lease that the MI's heartbeats renew; the MI checks the lease before starting and stops the unit if it runs out;
- each unit runs as its own process in its own session, holding none of its node's sockets;
- material is read through Storage Fabric's byte source and digested by Crypto's streaming OpenSSL SHA-256, in bounded memory;
- out of memory: split; INPUT or CODE failure: dead letter queue at once; anything else: one retry, then the dead letter queue;
- the decider and the MIs can each be killed mid-plan and started again, and the plan still completes.

`config/estate.json` `units` holds the lease, heartbeat, stall, retry, memory floor and quota settings.

`tests/stage3.rex` proves all of it with three real nodes: a 256 MiB digest through Storage Fabric and OpenSSL in bounded memory; the count equals `wc`; a unit killed on its first attempt is retried; an INPUT failure fails the plan at once; units out of memory are split; an MI and then the decider are SIGKILLed mid-plan. `tests/run.sh` runs it after stage 2.

## Units as RTO2 pairs (dev9; standing rule 4)

An `estate.fold` plan runs any step-fold job (the grid emulator's contract: `init(data, rows) steps zero add compute report`) as LIVE/SPARE pairs.
- Each part has a LIVE and a SPARE at another site, within its jurisdictions, each under its own Job-to-Node lease.
- The LIVE mirrors every step to the SPARE before it commits it (`alchemy_rto_pair` on `alchemy_rto_core`).
- When the LIVE's MI is lost, the SPARE is promoted at the new lease's epoch and carries on from its last commit; a new SPARE is brought up.
- Nothing is run again from the start unless both halves are lost.

A request:

```
{"input":"sha256:...","package":"CustomerFile.cls","class":"CustomerFile","rows":10,"headerLines":1,"parts":1,"jurisdictions":["GB"],"protection":"REQUIRED"}
```

`rexx bin/estate.rex submit estate.fold <request.json>`. MIs need `site` and `jurisdictions` in `config/estate.json`.

`tests/stage4.rex` is the UK/US customer-file scenario on four MIs: kill, promotion, re-spare, results equal to a straight-through run, and a residency audit. On Queue Fabric dev8 as published it meets the broker deadlock (REQ-00009867) and reports KNOWN DEFECT REPRODUCED, which is not a pass. See `docs/DESIGN.md`.

## Next stage (rest of 3b)

ApplicationAuthorization on submit, cancel and drain, material between machines (Storage Fabric peer transfer), then the Learner's extract units and a Knowledge Field Wikipedia shard: see `docs/DESIGN.md`.

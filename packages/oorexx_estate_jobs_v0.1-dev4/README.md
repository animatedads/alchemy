# oorexx_estate_jobs v0.1-dev4 — the Estate Jobs framework

Architecture: Tom Dyer. Design and code: Claude (Opus 5.5). 7 Dec 2026.

One framework app that gets every estate service a long job needs ready once, so jobs declare their work instead of rebuilding queues, logs and recovery each time. The performance_slam Learner is its first user. The design, with the topics, the decider, authorization, zones, GPU units and the failure table, is in `docs/DESIGN.md` (draft 3).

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
7. Boot probe: loads all 35 entries together in one process (one crypto.cls, one StorageZoning class). It installs the Crypto Foreign Runtime provider as `up` will, and proves from the broker's evidence that a published SHA-256 and SipHash-2-4-128 vector were answered by OpenSSL. With `crypto.requireAccelerated` true (the default), the native fallback fails the check.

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

## Next stage

`submit`, units, leases (Job-to-Node), ApplicationAuthorization front doors: see `docs/DESIGN.md`.

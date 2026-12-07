# oorexx_estate_jobs v0.1-dev1 — the Estate Jobs framework

Architecture: Tom Dyer. Design and code: Claude (Opus 5.5). 7 Dec 2026.

One framework app that gets every estate service a long job needs ready once, so jobs declare their work instead of rebuilding queues, logs and recovery each time. The performance_slam Learner is its first user. The design, with the topics, the decider and the failure table, is in `docs/DESIGN.md`.

## Stage 1 (this version): the kit check

```
. ./env.sh
rexx bin/estate.rex check
```

`check` does six things:
1. Finds every estate package in `config/components.json` in the repository (`$ESTATE_REPO`, default `~/alchemy-autobuild/repo`), read-only.
2. Resolves each entry package's `::requires` graph against those components only. Anything else is a required issue, listing where the repository has the file.
3. Writes a dependency lock, and has General ooRexx Deployment v0.1-dev5 materialise and verify an exact namespace (`state/namespace`).
4. Builds native libraries (`rxprocessnative`, `rxshellposix`) from their components' own source in `state/native`. It never builds in the repository, and reuses them while the source is unchanged.
5. Loads each component in a clean process under that namespace.
6. Reports each component's version, and every substitute used where a pinned version is not in the repository.

Everything goes through oorexx_logging v0.7, to stderr and `state/estate.log`.

## Next stages

`up --role decider | --role mi`, `status`, `submit`, `down`: see `docs/DESIGN.md`.

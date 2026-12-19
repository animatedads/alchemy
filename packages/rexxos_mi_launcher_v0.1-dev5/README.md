# RexxOS MI Launcher v0.1-dev5

Architecture: Tom Dyer. Coding and local qualification: ChatGPT. The host qualification wrapper derives from Claude (Opus 5.5)'s accepted dev1 wrapper.

## Scope and provenance

Consolidates the dev2 image-commissioning/lifecycle increment and dev3 syntax 4.x handling. Dev4 closes the stop-path interruption gap: once a stop signal is attempted, an interrupted signal/wait/reap path quarantines the instance before propagating syntax 4.x so it is never left advertised as registered. Dev5 makes the qualification wrapper work with either Autobuilder's `REPO_ROOT` or AlchemyTest's `ALCHEMY_REPO_ROOT`. The Grid Emulator remains a separately owned package. This is an optional controller lifecycle component, not a replacement for the deployed KVM MI runner, the emulator, xtpd, the arbitrator or Auth.

## Interfaces

- MiLaunchSpec(id, owner, incarnation, service, root, imageDigest): commissioned identity, not a user job-supplied command. The production adapter requires an approved 64-character lowercase SHA-256 digest.
- MiLauncher(owner, backend, registrar, logger, capacity=2, timeoutMs=30000, clock=.nil): owner-only start(spec), poll(id), stop(id, incarnation), exitSources and count. Registration must be independently verified by the owning controller using existing xtpd, not a boolean supplied by the workload.
- A process starting does not establish a registered MI. Registration deadlines use the native monotonic clock; poll rechecks process exit and expiry after registrar observation. Uncertain child startup blocks further starts; uncertain reap retains capacity. Logging failure blocks admission but never prevents an attempted safety stop.
- dev3 propagates syntax 4.x from the backend, launch, log and poll boundaries; an interrupted poll quarantines its entry and an interrupted spawn retains uncertainty. Dev4 also quarantines if syntax 4.x interrupts stop processing after a signal is attempted. The caller is responsible for supervisor reconciliation. Tests inject syntax 4.1, not actual external SIGINT.
- Native process handles and exit multiplexing reuse Native Providers dev18. No placement, identity allocation, key release or network authority is added.

## Image commissioning

bin/mi-image seal ROOT ARCHIVE RUNNER_SHA256 produces a normalized GNU tar with full SHA-256, including content and mode, deterministic order, normalized mtime/owners, and hard links dereferenced. It rejects special files, set-ID files, linked critical paths and observed mounts. stage-image.sh is the R3 Jammy-only release entry; mi-image seal alone is a trusted offline primitive.

bin/mi-image instantiate ARCHIVE APPROVED_SHA256 DEST stages a private archive, verifies it, extracts and re-verifies the normalized tree as the dedicated unprivileged user in a private 0700 parent. It refuses existing destinations. bin/mi-namespace-exec expects six fixed arguments including the approved image digest; it verifies the root again before entering private namespaces. A reviewed foreground runner and commissioned transport are required.

This is not a hostile-root security boundary: owners, timestamps and hardlink topology are normalized; ACLs, xattrs and capabilities are not attested. Frozen trusted trees, ancestry and the external digest authority are required. A concurrent writer can race observations. Publication is not asserted crash-durable. The helper is not an arbitrary untrusted archive extractor.

## Qualification

Local 19 Dec 2026: ooRexx 5.3.0 r13938 extracted from the supplied Ubuntu 24.04 deb (SHA-256 `5610f2dc6369fb26995668d66d075192b9cde6b0d8f7fff273a4680aecb1ea94`) in the Debian 13 sandbox. `sh tests/run_tests.sh` passed 93/93 assertions with `ALCHEMY_REPO_ROOT` set and `REPO_ROOT` unset: 73 lifecycle and 20 image. Native Providers dev18 and Process dev2 were rebuilt from current Git source; disposable child processes, real logging, registrar/clock and injected-interruption fixtures were exercised. Image tests exercise two unprivileged extractions and mutation/refusal. The stop regression injects syntax 4.1 at the signal boundary; it is not an external SIGINT test. No field MI boot, live registration, namespace mount, or Auth/LDAP changes. Source-only release; no packaged binaries.

Host integration: tests/run_tests.sh builds published Native Providers dev18 and Process dev2, uses NewShell dev6 and Logging v0.7, checks exit codes, exact assertion counts, and suite completion markers. It accepts both Autobuilder and AlchemyTest repository-root variables. Run it in the estate with `REPO_ROOT` or `ALCHEMY_REPO_ROOT` set to the repository root.

Outstanding: real namespace mount qualification, durable restart reconciliation, approved RTO2 foreground runner and authenticated registrar binding. No competing service or deployment authorized.

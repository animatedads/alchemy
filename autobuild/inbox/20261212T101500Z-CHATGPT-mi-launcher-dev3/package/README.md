# RexxOS MI Launcher v0.1-dev3

Architecture: Tom Dyer. Coding and local qualification: ChatGPT. The host qualification wrapper derives from Claude (Opus 5.5)'s accepted dev1 wrapper.

## Scope and provenance

Consolidates the delivered, unpublished dev2 image-commissioning/lifecycle increment (original ZIP SHA-256 e469ecfb96abcd610462a01f91fe22b9dc0b2edf3363fc6dd8a94d489c66a803) and resolves the syntax 4.x interruption issue identified in REQ-00005925. Dev1 was accepted on main, and the current Grid Emulator dev17 is a separate Claude-owned package. This is an optional controller lifecycle component, not a replacement for the deployed KVM MI runner, the emulator, xtpd, the arbitrator or Auth.

## Interfaces

- MiLaunchSpec(id, owner, incarnation, service, root, imageDigest): commissioned identity, not a user job-supplied command. The production adapter requires an approved 64-character lowercase SHA-256 digest.
- MiLauncher(owner, backend, registrar, logger, capacity=2, timeoutMs=30000, clock=.nil): owner-only start(spec), poll(id), stop(id, incarnation), exitSources and count. Registration must be independently verified by the owning controller using existing xtpd, not a boolean supplied by the workload.
- A process starting does not establish a registered MI. Registration deadlines use the native monotonic clock; poll rechecks process exit and expiry after registrar observation. Uncertain child startup blocks further starts; uncertain reap retains capacity. Logging failure blocks admission but never prevents an attempted safety stop.
- dev3 propagates syntax 4.x from the backend, launch, log and poll boundaries; an interrupted poll quarantines its entry and an interrupted spawn retains uncertainty. The caller is responsible for supervisor reconciliation. Tests inject syntax 4.1, not actual external SIGINT.
- Native process handles and exit multiplexing reuse Native Providers dev18. No placement, identity allocation, key release or network authority is added.

## Image commissioning

bin/mi-image seal ROOT ARCHIVE RUNNER_SHA256 produces a normalized GNU tar with full SHA-256, including content and mode, deterministic order, normalized mtime/owners, and hard links dereferenced. It rejects special files, set-ID files, linked critical paths and observed mounts. stage-image.sh is the R3 Jammy-only release entry; mi-image seal alone is a trusted offline primitive.

bin/mi-image instantiate ARCHIVE APPROVED_SHA256 DEST stages a private archive, verifies it, extracts and re-verifies the normalized tree as the dedicated unprivileged user in a private 0700 parent. It refuses existing destinations. bin/mi-namespace-exec expects six fixed arguments including the approved image digest; it verifies the root again before entering private namespaces. A reviewed foreground runner and commissioned transport are required.

This is not a hostile-root security boundary: owners, timestamps and hardlink topology are normalized; ACLs, xattrs and capabilities are not attested. Frozen trusted trees, ancestry and the external digest authority are required. A concurrent writer can race observations. Publication is not asserted crash-durable. The helper is not an arbitrary untrusted archive extractor.

## Qualification

Local 12 Dec 2026: actual ooRexx 5.3.0 r13938 extracted from Tom's supplied Ubuntu 24.04 deb, Debian 13 sandbox; Native Providers dev18 rebuilt from exact original ZIP (a0d64e72b3ccc92ab8624f94016909787f637a1af07972938c953c83f291db5d), NewShell dev6 Jammy kit. 81/81 recovered baseline, 88/88 final (68 lifecycle, 20 image). Disposable child processes and real logging; registrar/clock and interrupt fixtures. Shell image tests exercise two non-root extractions and mutation/refusal. No field MI boot, live registration, namespace mount, or Auth/LDAP changes. Source-only release; no packaged binaries.

Host integration: tests/run_tests.sh builds published Native Providers dev18 and Process dev2, uses NewShell dev6 and Logging v0.7, checks exit codes, exact assertion counts, and suite completion markers. This wrapper is submitted for independent Autobuild, not claimed locally exercised against the full Git closure. Run tests with REPO_ROOT pointing at the estate repository.

Outstanding: real namespace mount qualification, durable restart reconciliation, approved RTO2 foreground runner and authenticated registrar binding. No competing service or deployment authorized.

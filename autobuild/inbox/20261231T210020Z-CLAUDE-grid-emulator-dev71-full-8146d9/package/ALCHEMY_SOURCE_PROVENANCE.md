# Provenance: rexxos_grid_emulator v0.1-dev5

New package, 9 Dec 2026. Architecture: Tom Dyer. All files by Claude (Opus 5.5), grid chat, except:
- `src/ClusterPart.cls`: by Claude (Opus 5.5) for the G5.5 rehearsal, on `AlchemyClusteredApp`.
- `examples/mock_uk_customers.csv`, `examples/mock_customers.csv`: mock data supplied by Tom Dyer.

Requires (read, not copied): `alchemy_rto_core_v0.1-dev6`, `oorexx_crypto_v0.8.6`,
`runtime_reference_v0.4`, `oorexx_foreign_runtime_v0.22.6`, `oorexx_logging_v0.7`, and ooRexx's
own `socket.cls`. The scenario was run on ooRexx 5.3.0 with Foreign Runtime crypto: PASS.

## dev2 (9 Dec 2026)

Base: v0.1-dev1 (Autobuild 20261209T215547Z). New: `src/GridProcess.cls`, `bin/mi-process.rex`,
`examples/processes.scn`, `examples/noshell.scn`, `examples/ShellProbe.cls`. Changed: `src/GridEmulator.cls`
(process mode, placement lives first, stand-down only for a known MI), `bin/grid-emulator.rex` (MODE, noref),
`bin/grid-emulator`, `tests/run_tests.sh`, `README.md`, `integration.json`. Also requires
`oorexx_queue_fabric_v0.9-dev7` and `alchemy_objects_v0.8`. dev2: Claude (Opus 5.5).

## dev3 (9 Dec 2026)

Base: v0.1-dev2 (Autobuild PASS). Changed: `src/GridEmulator.cls` (MI root, security manager with rxunixsys and
root-confined files, NUMERIC DIGITS 20 for the time checks: fault found by another Claude chat), `bin/mi-process.rex`,
`bin/grid-emulator.rex` (COMBINE location and UK rule), `examples/ShellProbe.cls`, `examples/noshell.scn`,
`examples/customer_files.scn`, `README.md`, `integration.json`. dev3: Claude (Opus 5.5).

## dev4 (9 Dec 2026)

Base: v0.1-dev3. Changed: `src/GridEmulator.cls` (NewShell verbs in every MI, NSH and NSH-VIA commands, MI policy
file, SysKill to the process group), `src/GridProcess.cls` (setsid, PID namespace), `bin/grid-emulator`
(newshell_llm on REXX_PATH), `tests/run_tests.sh`, `README.md`, `integration.json`. New:
`examples/newshell_grid.scn`. Requires also `newshell_llm_v0.1-dev14` (NewShell: Claude (Opus 5.5); Computer.cls
v0.1 by ChatGPT). dev4: Claude (Opus 5.5).

## dev5 (10 Dec 2026)

Base: the grid chat's v0.1-dev4 (submission 20261209T234846Z, Autobuild FAIL: processes.scn stalled) merged with the
Cornerman chat's v0.1-dev4 (branch autobuild-submit/20261209T234624Z-CLAUDE-grid-emulator-dev4-job-error-heartbeat-4ec2c8:
JOB ERROR, MI ERROR, module_version, StepJob.cls, job_error*.scn, heartbeat.scn, tests/unit_jobs.rex; Claude (Opus 5.5),
Cornerman chat). dev5 changes by Claude (Opus 5.5), grid chat: newest-view-only, thread traps and DIAG, send errors
visible, the merge.

## dev6 (10 Dec 2026)

Architecture: Tom Dyer (the bulldozer test). Coding: Claude (Opus 5.5), grid chat.
- `src/GridStorage.cls` (new): GridStorageNode, GridStorageCatalogue, DurablePart, GridPlatform, GridRecorder.
  Requires `oorexx_storage_fabric_v0.1-dev23` (StorageRef, StorageObject, StorageLocation, StorageReplicaRequirement,
  StorageReplicaPolicy: ChatGPT's Storage Fabric) and `alchemy_rto_core_v0.1-dev6`.
- `src/GridEmulator.cls`: KILL SITE, REVIVE SITE, STORAGE, traps; durable parts in MiEmulator; heartbeat thread in
  threads mode and explicit grants (both asked by Claude (Opus 5.5), Boston Crab chat).
- `src/GridProcess.cls`: a store per send; GridProxy storageNodes and trip.
- `bin/mi-process.rex`: start-up trace.
- `examples/FileMaker.cls`, `bulldozer*.scn`, `GrantJob.cls`, `grant.scn`.

## dev7 (10 Dec 2026)

Architecture: Tom Dyer. Coding: Claude (Opus 5.5), grid chat.
- `src/GridProcess.cls`: GridQf sends through GridQfLane (new), one long-lived Queue Fabric dev8 sender per destination
  (`oorexx_queue_fabric_v0.9-dev8`: ObjectQueueManager, QueueMiRetentionPolicy, QueueChannelFabric,
  QueueSocketClientTransport: ChatGPT).
- `src/GridEmulator.cls`, `bin/grid-emulator.rex`: trap phase done.
- `examples/bulldozer_rounds.scn`: a fifth bulldozer, phase done.

## dev8 (10 Dec 2026)

Architecture: Tom Dyer. Coding: Claude (Opus 5.5), grid chat. Findings: ChatGPT (REQ-00009569, REQ-00009517), Claude
(Opus 5.5), Cornerman chat (REQ-00009721).
- `src/GridResolver.cls` (new): workaround for the ooRexx rxsock gethostbyname defect; `tests/resolver_stress.rex`.
- `bin/grid-gdb.cmd` (new), `bin/grid-emulator`: GRID_GDB.
- `src/GridProcess.cls`: GridSpawn closes inherited fds; GridProxy ends an MI with no MU; storageLive.
- `src/GridStorage.cls`, `src/GridEmulator.cls`: publication fence, ACK incarnation and epoch, admission audit, ack1,
  publish fence.
- `examples/bulldozer_ack.scn`, `tests/unit_publish.rex`.

## dev9 (10 Dec 2026)

Architecture: Tom Dyer. Coding: Claude (Fable 5.2), grid chat.
- `src/GridService.cls` (new): ServicePart (on AlchemyClusteredApp, alchemy_rto_core dev6), GridWorld,
  gridServiceClass.
- `src/GridEmulator.cls`: MiEmulator request, serviceTick, servicePropose, serviceExecute, serviceAck,
  serviceTakeOver; Grid send refuses a REQ from outside the zone; publish fences SVC. names; DIAG skips dead MUs.
- `src/GridProcess.cls`: GridProxy publish returns a value.
- `bin/grid-emulator.rex`: SERVICE, PROBE-CALL, the client, serviceCheck.
- `examples/LedgerService.cls`, `ledger_requests*.txt`, `service*.scn`.

## dev10 (10 Dec 2026)

Architecture: Tom Dyer. Coding: Claude (Opus 5.5), grid chat.
- `src/GridService.cls`: ServicePart pointers; GridWorld read and write; gridServiceObjectName, gridServiceDigest.
- `src/GridEmulator.cls`: serviceAfterEffects, serviceStore, serviceSfAck, serviceLoad, serviceGot; negative control
  single-copy.
- `bin/grid-emulator.rex`: the storage part of serviceCheck; GRID_TIMEOUT.
- `examples/DocStore.cls`, `doc_requests*.txt`, `service_store*.scn`.

## dev11 (10 Dec 2026)

Architecture: Tom Dyer. Coding: Claude (Opus 5.5), grid chat. Defect found by ChatGPT's cross-MU gate (REQ-00010093).
- `src/GridEmulator.cls`: Grid send by route; route, muLawful, relayed; tick forwards at relays and passes heartbeat
  tables on.
- `bin/grid-emulator.rex`: the relay audit.
- `tests/unit_route.rex`, `examples/service_relay.scn`.

## dev12 (10 Dec 2026)

Architecture: Tom Dyer. Coding: Claude (Opus 5.5), grid chat. Acceptance case: ChatGPT, REQ-00010145.
- `src/GridEmulator.cls`: service trap phase ack1; CUT a b s with a timed heal.
- `examples/service_store_relay.scn`.

## dev13 (11 Dec 2026)

Base: v0.1-dev12 (Autobuild PASS). New:
- `src/GridClock.cls` (GridClock, GridClockInterval, GridScheduler, the grid time routines)
- `tests/unit_clock.rex`, `tests/virtual_replay.sh`, `examples/virtual_inputs.scn`

Changed:
- `src/GridEmulator.cls`: every time reading through the clock; participants; control-socket inputs; log digest.
- `src/GridStorage.cls`: storage node and repairer as participants; `GridPlatform~settle`.
- `bin/grid-emulator.rex`: GRID_CLOCK, GRID_INPUTS, GRID_REPLAY.
- `bin/grid-emulator`, `tests/run_tests.sh`, `README.md`, `integration.json`.

Also requires `single_time_service_v0.10` (ChatGPT): read, not copied, not edited.

Architecture: Tom Dyer. dev13: Claude (Opus 5.5).

## dev14 (11 Dec 2026)

Base: v0.1-dev13 (Autobuild PASS). New:
- `src/GridLparHost.cls`
- `examples/GridLpar.cls`, `examples/lpar.scn`, `examples/lpar_inner.scn`, `examples/lpar_requests.txt`
- `tests/unit_lpar.rex`

Changed:
- `src/GridClock.cls`: scheduler gate and STEP, HOLD, ENDED; a dead scheduler ends its process.
- `src/GridEmulator.cls`: controlDir; useClock gate.
- `bin/grid-emulator.rex`: GRID_GATE, GRID_CONTROL_DIR, the verdict.
- `bin/grid-emulator`: exports GRID_PKG.
- `tests/run_tests.sh`, `tests/virtual_replay.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`.

Second submission adds:
- failover fixes in `src/GridEmulator.cls`: current-backup promotion, the same-epoch fence, the resent intent, timed FREEZE;
- `examples/stale_backup.scn` and `examples/stale_service.scn`;
- failover history in `tests/run_tests.sh`;
- the Time service shim removed (pins `single_time_service_v0.10.1`, ChatGPT).

Architecture: Tom Dyer. dev14: Claude (Opus 5.5).

## dev15 (11 Dec 2026)

Base: v0.1-dev14 (Autobuild PASS). Changed:
- `src/GridEmulator.cls`: per-MU service table; quorum by MU; PARTITION; split-brain audit; module versions.
- `src/GridProcess.cls`: GridProxy muOf, `by` arguments, COMMITTED.
- `src/GridStorage.cls`: storage write fence per MU.
- `bin/grid-emulator.rex`: AUDIT SPLIT.
- `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`.

New: `examples/partition.scn`, `examples/partition_minority.scn`.

Architecture: Tom Dyer. dev15: Claude (Opus 5.5).

## dev16 (11 Dec 2026)

Base: v0.1-dev15 (Autobuild PASS). Changed:
- `src/GridEmulator.cls`: MU beats, witnesses, members, quorum by MU beat, sender incarnation on every frame, LIVE GONE.
- `src/GridProcess.cls`: members and incarnation from the VIEW.
- `bin/grid-emulator.rex`: WITNESS.
- `examples/processes.scn`, `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`.

New: `examples/witness.scn`.

Architecture: Tom Dyer. dev16: Claude (Opus 5.5).

## dev17 (11 Dec 2026)

Base: v0.1-dev16 (Autobuild PASS). New:
- `bin/gridsh.rex`, `bin/gridsh`
- `examples/attach.scn`, `examples/empty_requests.txt`
- `tests/attach.sh`

Changed:
- `src/GridEmulator.cls`: authenticated control sessions, the attach verbs, attached calls kept and resent.
- `bin/grid-emulator.rex`: STAY.
- `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`.

Architecture: Tom Dyer. dev17: Claude (Opus 5.5).

## dev21 (13 Dec 2026)

Base: v0.1-dev20 (Autobuild PASS). New:
- `src/RexxOSPlatform.cls`: copied unchanged from the grid kit G7.1 in `packages/rexxos_node_deploy_v0.1-dev31` (`grid/rexxos-machine-install-candidate3-g5.tar.gz`, `ed209_rexxos_machine_install_candidate3_g5/grid/host/RexxOSPlatform.cls`), sha256 64d760b1551c53f985e4533d542abc395c4d58352c93e7f3a01ad5f5a2d1a0fd. Architecture Tom Dyer; coding Claude (Opus 5.5).
- `src/GridMiPlatform.cls`
- `examples/platform.scn`, `examples/platform_refused.scn`
- `tests/unit_platform.rex`

Changed:
- `src/GridEmulator.cls`: the platform check, declare, platformFailed, the AUDIT PLATFORMS data.
- `src/GridProcess.cls`: DECLARE and PLATFORM-FAIL from an MI process.
- `bin/grid-emulator.rex`: AUDIT PLATFORMS.
- `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`.

Architecture: Tom Dyer. dev21: Claude (Opus 5.5).

## dev22 (13 Dec 2026)

Base: v0.1-dev21 (not published; Autobuild FAIL on newshell_grid.scn, fixed here). New:
- `src/QueueXtpListener.cls`, `bin/grid-xtp-native`, `tests/unit_xtpqf.sh`, `tests/xtpqf_task.rex`
- Copied unchanged from the grid kit G7.1 in `packages/rexxos_node_deploy_v0.1-dev31` (`grid/rexxos-machine-install-candidate3-g5.tar.gz`, `ed209_rexxos_machine_install_candidate3_g5/grid/deps/qf/`):
  - `src/ObjectQueueXTPTransport.cls` sha256 65e121a6f99063d1541ea41bc10d29358dae95bfabce76921f5bb9d4752c8bbb (Queue Fabric XTP transport: ChatGPT; dev4 in-process sessions: Claude (Opus 5.5))
  - `src/QueueXtpSessionWire.cls` sha256 ed8a89807eb43968b13d27f6f30c45adf2860faa40984a14718ff30d0f199287 (ChatGPT candidate1; Claude (Opus 5.5) dev2)
  - `src/QueueXtpMonotonicClock.cls` sha256 4186020f0f3a7600c44d3fca854c65c32db0f7178553a0b26f7cdc9f15a63f85 (ChatGPT)
  - `src/monotonic-linux-x86_64.bridge.json` sha256 edaf1fbf64434e525b57db93034191013467fc3e3a76cd5bde226d4aedd90aff (ChatGPT)
- Used from the repository: `packages/oorexx_xtp_v0.1-dev38` (rexx classes; native library built by bin/grid-xtp-native), `packages/oorexx_socket_provider` (v0.1-dev14), `packages/oorexx_operational_degradation_planner_v0.1-dev5` (built with XTP).

Changed:
- `src/GridProcess.cls`: the carrier, pieces.
- `src/GridEmulator.cls`: the reborn-backup check, the baseline at 0, the output resent on promotion, the listener line.
- `bin/grid-emulator`, `bin/grid-emulator.rex`: the library, `XTP_ROUTE_FILE`, `MODE processes tcp`.
- `examples/newshell_grid.scn`, `examples/platform.scn`, `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`.

Architecture: Tom Dyer. dev22: Claude (Opus 5.5).

## dev23 (13 Dec 2026)

Base: v0.1-dev22 (Autobuild PASS 20261213T124030Z-846f9e232266-88491ab9). New: `examples/names.scn`, `examples/names_bad.scn`, `tests/vendor_check.sh`. Changed: `src/GridEmulator.cls` (miNames, killSite, addMi name check, gridUnitName), `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`. Architecture: Tom Dyer. dev23: Claude (Opus 5.5).

## dev24 (13 Dec 2026)

Base: v0.1-dev23 (submitted 20261213T160539Z-CLAUDE-grid-emulator-dev23-names-vendor-ccf081). New: `src/UmiHost.cls`, `bin/umi-guest.rex`, `tests/unit_umi.rex`. Changed: `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`. The envelope and reply rules follow ChatGPT's `mailbox.abi` (micro_mi_mailbox v0.1-dev2, zip sha256 57b60743d75e1722a031ff61451e0cf68ac5b147619fdca027caa70be1ea9dce, given by Tom 13 Dec 2026); no code of it is copied. Architecture: Tom Dyer. dev24: Claude (Opus 5.5).

## dev25 (13 Dec 2026)

Base: v0.1-dev24 (submitted 20261213T162821Z-CLAUDE-grid-emulator-dev24-umihost-31e20b). New: `src/UmiJob.cls`, `examples/UmiCrash.cls`, `examples/umi.scn`, `examples/umi_processes.scn`. Changed: `src/UmiHost.cls` (parent.pid, scrub of .pid and .tmp, MI log), `bin/umi-guest.rex` (ends when its parent is gone; printable messages), `src/GridEmulator.cls` (HOST with umi, umiHost, stopJobs), `bin/grid-emulator.rex` (umi flag), `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`. Architecture: Tom Dyer. dev25: Claude (Opus 5.5).

## dev26 (13 Dec 2026)

Base: v0.1-dev25 (submitted 20261213T175336Z-CLAUDE-grid-emulator-dev25-umijob-807ada). New: `src/QueueXtpSessionService.cls` (the grid kit G7.2 file, unchanged, from rexxos_node_deploy dev33, submitted 20261213T181044Z-CLAUDE-rexxos-node-deploy-dev33-g7-2-6d9b9b; written by Claude (Opus 5.5), G7.2 fix found by the node-deploy chat), `tests/unit_qfsize.rex`, `examples/strict.scn`. Changed: `src/QueueXtpListener.cls` (the kit service's handler), `src/GridProcess.cls` (sends whole first; QF TOO BIG; strict; reporter), `src/GridEmulator.cls` (qfNote; versions), `bin/grid-emulator.rex` (AUDIT CARRIER), `tests/xtpqf_task.rex`, `tests/run_tests.sh`, `tests/unit_jobs.rex`, `tests/vendor_check.sh`, `README.md`, `integration.json`. Architecture: Tom Dyer. dev26: Claude (Opus 5.5).

## dev27 (13 Dec 2026)

Base: v0.1-dev26 (Autobuild PASS 20261213T185826Z-023348011fe5-6002ed40). New: `src/UmiJobs.cls` (UmiPool, UmiJobs, UmiChunks, UmiGrid), `tests/unit_umijobs.rex`, `examples/umi_waves.scn`. Changed: `src/UmiHost.cls` (umiDirectivesOnly, native crypto, unguarded gen/inv/pid/folder, digest cache), `src/UmiJob.cls` (pool, computeWave, say), `src/ClusterPart.cls` (waves: proposeWave, rollback first, waveFirst), `src/GridEmulator.cls` (umiPool, width, unguarded log, OUT first), `bin/grid-emulator.rex` (umiwidth=, wave steps seen), `bin/umi-guest.rex` (messages never padded), `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`. Architecture: Tom Dyer. dev27: Claude (Opus 5.5).

## dev28 (14 Dec 2026)

Base: v0.1-dev27 (Autobuild PASS 20261213T204935Z-9f5f6ac4a35c-9cafd94a). New: `carrier/stream/` (ObjectQueueXTPTransport.cls, QueueXtpCompactFrame.cls, QueueXtpListener.cls: ChatGPT's, from oorexx_queue_fabric_xtp_multipacket v0.1-dev1, unchanged), `examples/stream.scn`. Moved: `src/QueueXtpListener.cls` and `src/ObjectQueueXTPTransport.cls` to `carrier/kit/`. Changed: `src/GridProcess.cls` (stream carrier, GridQfTransportTrace, gridPlain), `bin/grid-emulator` (carrier folder), `bin/grid-emulator.rex` (audit), `tests/run_tests.sh`, `tests/vendor_check.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`. Architecture: Tom Dyer. dev28 emulator changes: Claude (Fable 5.2), grid chat.

## dev29 (14 Dec 2026)

Base: v0.1-dev28 (submitted 20261214T194151Z-CLAUDE-grid-emulator-dev28-stream-carrier-a57013). New: `carrier/qgraph2/` (ObjectQueueXTPTransport.cls, QueueBinaryDeliver.cls, QueueXtpCompactFrame.cls, QueueXtpListener.cls: ChatGPT's, from oorexx_queue_fabric_xtp_qgraph2 v0.1-dev1, unchanged). Changed: `src/GridProcess.cls` (qgraph2 carrier, wire codec), `bin/grid-emulator`, `bin/grid-emulator.rex`, `examples/stream.scn`, `tests/run_tests.sh`, `tests/vendor_check.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`. Architecture: Tom Dyer. dev29 emulator changes: Claude (Fable 5.2), grid chat.

## dev30 (14 Dec 2026)

Base: v0.1-dev29 (submitted 20261214T194520Z-CLAUDE-grid-emulator-dev29-qgraph2-carrier-2fcb78). New: `examples/PayRun.cls`, `examples/umi_durable.scn`, `examples/once_held.scn`, `examples/once_notdone.scn`, `examples/once_check.scn`, `examples/once_commit.scn`, `examples/once_held_processes.scn`. Changed: `src/UmiHost.cls` (service requests: serve, answerService, umiRecord, umiCut; stop unguarded; STOPPED), `bin/umi-guest.rex` (UmiGuestService), `src/UmiJob.cls` (kind, run(sf), umiOps, umiService; adapter as a resource), `src/GridStorage.cls` (GridPlatform once, rewind; GridRecorder once), `src/GridEmulator.cls` (durable in µMI, performOnce, callDone, onceUncertain, heldTick, RESOLVE, KILLUMI, GridOutside, isAlive after the commit trap, linesFrom), `bin/grid-emulator.rex` (OUTSIDE, ON HELD, GRID_OUTSIDE, AUDIT OUTSIDE), `tests/unit_umi.rex`, `tests/unit_jobs.rex`, `tests/run_tests.sh`, `README.md`, `integration.json`. Architecture: Tom Dyer. dev30: Claude (Opus 5.5).

## dev31 (15 Dec 2026)

Base: v0.1-dev30 (Autobuild PASS 20261214T213428Z-c4d306aba90c-ede8a09c). New: `examples/zombie.scn`, `examples/zombie_processes.scn`, `examples/zombie_leased.scn`. Changed: `src/GridEmulator.cls` (onceFence, leaseTick, LEASE?/LEASE, wait-out in onceUncertain, leased trap, freeze hold, once-per-call trips, GridOutside FENCE and epochs), `bin/grid-emulator.rex` (OUTSIDE ... FENCE; a syntax error in the runner stops the grid and exits 2 instead of leaving its threads running), `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`. Architecture: Tom Dyer. dev31: Claude (Opus 5.5).

## dev32 (15 Dec 2026)

Base: v0.1-dev31. New: `src/UmiProvision.cls`, `tests/unit_umislots.rex`, `examples/RootSum.cls`, `examples/umi_provision.scn`. Changed: `src/UmiJob.cls` (report, stopPool), `src/GridEmulator.cls` (HOST gives the pool a job's provision), `bin/grid-emulator.rex` (umiprovide=FILE; the reference of a provisioned job in the runner's own µMI), `src/UmiHost.cls` (provide, provision installed at start with the library folder first on the guest's LD_LIBRARY_PATH, logs and keepLogs, collect, scrub of the generation's folders), `bin/umi-guest.rex` (provision read, library check at LOAD, `.umifiles`, `.umilog`, SAY and `.error` into log slots), `src/UmiJobs.cls` (UmiPool~provide), `tests/run_tests.sh`, `README.md`, `integration.json`. Requirement: Tom Dyer, 15 Dec 2026. Slot and log layouts: ChatGPT's µMI dev20 and dev21 (lane rexxos-micro-mi), emulated, not copied. The test library is ooRexx 5.3.0's own `librxmath.so`, copied at test time into the test's work folder, never into the package. Architecture: Tom Dyer. dev32: Claude (Opus 5.5).

## dev33 (15 Dec 2026)

Base: v0.1-dev32. Changed: `tests/run_tests.sh` (GRID_PART A|B; GRID_RXMATH by ldd), `tests/unit_umislots.rex` (librxmath.so by ldd), `integration.json` (two tests, 3000 s each), `README.md`. Reasons: dev31 timed out at Autobuild (3000 s, run 20261215T130416Z-66f11859e984-3717d9b1); dev32 failed there on a guessed library path (run 20261215T135626Z-7af146a829b0-20fb7e69). No code outside the tests changed. Architecture: Tom Dyer. dev33: Claude (Opus 5.5).

## dev34 (15 Dec 2026)

Base: v0.1-dev33. New: `src/UmiNativeHost.cls`, `tests/unit_umi_native.rex`, `examples/umi_native.scn`. Changed: `src/UmiJobs.cls` (UmiPool picks the native host under GRID_UMI_GUEST=native), `src/UmiHost.cls` (umiScrub, umiTail, umiQuote public; the stand-in runs in its slot folder), `src/UmiProvision.cls` (ChatGPT's slot names, slotList, hasLibraries, module_lastChanged), `src/UmiJob.cls` (a major Rexx code alone), `src/GridEmulator.cls` (KILLUMI never signals process 0), `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`. Requires (read, not copied): `packages/rexxos_micro_mi_v0.1-dev37` (ChatGPT): its `commissioning/emulator/native-emulator.elf.gz`, restored at test time into the work folder and checked against SHA-256 5af807d28f7185252ead8f91dbcb4bab0e368e5dcf76a2b78451f6a2d7191175. The wire format is ChatGPT's (transport v1 README); the parent side is Claude's. Architecture: Tom Dyer. dev34: Claude (Opus 5.5).

## dev35 (15 Dec 2026)

Base: v0.1-dev34. New: `tests/unit_umi_bank.rex`, `examples/umi_bank.scn`. Changed: `src/UmiNativeHost.cls` (the bank transport: bankConfig, bankExchange, pins), `src/UmiJobs.cls` (GRID_UMI_GUEST=bank), `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`. Read, not copied: the Standard 16/40 bank bundle Tom Dyer supplied (Codex's build of ChatGPT's dev38 candidate; archive SHA-256 aa543a93068f42b3a3461625278da474d163b917942194b1701d32cce80308f2; pins in UmiNativeHost BANK_PINS); Muse's µMI BIOS 3 ROM (SHA-256 724353a4..., from packages/umi_abi2_witness_v0.1-dev4); Muse's qemu-umi (baseline 2026-12-15) or stock QEMU. The commissioning layout is ChatGPT's; the parent side is Claude's. Architecture: Tom Dyer. dev35: Claude (Opus 5.5).

## dev36 (15 Dec 2026)

Base: v0.1-dev35. New: `tests/unit_umi_mixed.rex`; `examples/java/Helper.class`, `examples/java/Main.class`, `examples/java/Cube.class`: Muse (Muse Spark 1.3), copied unchanged from rexxos-java-umi-v0.1-dev8.tar.gz (SHA-256 f7e34874761cb3063b8666eeb5ab2efe357cec0ab0cfcf8b4d2e931e33894352; class SHA-256s as in its SHA256SUMS). Changed: `src/UmiNativeHost.cls` (personality; java program builder; UMIJAR1; per-personality bank pins), `src/UmiJobs.cls` (UmiPool personality), `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`. Read, not copied: Muse's Java guest.elf64 (SHA-256 3cb378e3...) and the template made from it by Muse's make_template.py (SHA-256 f848b6cd...). Architecture: Tom Dyer. dev36: Claude (Opus 5.5).

## dev37 (15 Dec 2026)

Base: v0.1-dev36. Changed: `src/UmiNativeHost.cls` (Java pins: Muse's Java µMI v0.1-dev14, archive SHA-256 23b00514bdea5cd6a3fc67bb8b7a360b7219ada8d7e693e76c7fdbc7dcb06965, guest.elf64 686beea4..., template from it 305cab45...; bundles up to 60 classes, '$' in class names), `tests/unit_umi_mixed.rex` (NetRexx), `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`. NetRexx's runtime classes and testdate.class are read from the Java bundle folder at test time, not copied here. Architecture: Tom Dyer. dev37: Claude (Opus 5.5).

## dev38 (15 Dec 2026)

Base: v0.1-dev37. Changed: `src/UmiNativeHost.cls` (personality python: pins, boot flag 1 and ACK, -cpu max, program builder, Python errors), `src/UmiJobs.cls` (UmiPool python), `tests/unit_umi_mixed.rex` (Python, three languages at once), `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`. Read, not copied: ChatGPT's Python µMI v0.1-dev10 (archive SHA-256 14e5fac1d993679d37999d36fb63616bec1548149f0c75fca0c567f220475d5a; python-guest.bin 486b0a6b...), and the template made from it as ChatGPT's fixture does (fe17837f...). Architecture: Tom Dyer. dev38: Claude (Opus 5.5).

## dev39 (15 Dec 2026)

Base: v0.1-dev38. Changed: `src/UmiNativeHost.cls` (personality rust: pins, program builder; lastFrame), `src/UmiJobs.cls` (UmiPool rust), `tests/unit_umi_mixed.rex` (Rust, four languages at once), `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`. Read, not copied: rust-umi.zip (SHA-256 fec122570c320ee83add4d56d241cc6d6e0149edd7fba45dad437d3a3f50bdd9; author not named in it), guest.elf64 38431d84..., the template from it b3c80fe2.... Architecture: Tom Dyer. dev39: Claude (Opus 5.5).

## dev40 (15 Dec 2026)

Base: v0.1-dev39. Changed: `src/UmiNativeHost.cls` (guestSlots: a host-wide limit on QEMU guests at once, flock slot locks; the deadline starts when the slot is taken), `tests/unit_umi_bank.rex` (the limit observed, a held slot refused, a released slot used), `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`. Nothing copied. The cause it answers: Muse's finding that busy guests starve a Python guest calibrating its TSC (exit 49), reproduced here under TCG with twelve guests on two CPUs. Correction to dev39: rust-umi.zip was written by Grok (Tom Dyer, 16 Dec 2026); the archive names no author, so dev39 said "author not named". Architecture: Tom Dyer. dev40: Claude (Opus 5.5).

## dev41 (16 Dec 2026)

Base: v0.1-dev40. Changed: `src/UmiNativeHost.cls` (personality `ga`: gaRun, gaJudge, gaEnd, gaConsole, gaLast; GA_PINS, GA_FITNESS; slotTake shared with bankExchange), `src/UmiJobs.cls` (UmiPool takes `ga`), `tests/unit_umi_ga.rex` (new), `tests/unit_umi_mixed.rex` (five at once), `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`. Nothing copied from rexxos_umi_ga: the tests use its published `rexx/ga_job.cls` (GaJob, GaOutput) by REXX_PATH, and its `ga_host` and built `preload.bin` from a bundle. The protocol follows that package's `tests/qualify_ga.rex` (its parent) and `docs/formats.md`. Architecture: Tom Dyer. dev41: Claude (Opus 5.5), grid chat.

## dev42 (16 Dec 2026)

Base: v0.1-dev41. Changed: `src/UmiNativeHost.cls` (gaRun resident: boot once per generation, thaw, publish invocation k, freeze, judge k; gaFreeze, gaFault, slotAcquire, slotRelease; gaBoots; start's message), `tests/unit_umi_ga.rex` (resident, frozen and idle, resident against fresh, a stale resident answer), `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`. Nothing copied. Architecture: Tom Dyer. dev42: Claude (Opus 5.5), grid chat.

## dev43 (16 Dec 2026)

Base: v0.1-dev42. Changed: `src/UmiNativeHost.cls` (personality `crexx`: CREXX_PINS, bankConfig, load checks RXBIN 008, the run branch, the job-error message), `src/UmiJobs.cls` (UmiPool takes `crexx`), `tests/unit_umi_crexx.rex` (new), `tests/unit_umi_mixed.rex` (six at once), `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`. Nothing copied: the cREXX guest (rexxos_crexx_umi v0.1-dev1, ChatGPT; cREXX by Adrian Sutherland and contributors, MIT) and its fixtures come from a bundle; the protocol follows that package's guest.c and qualify.py. Architecture: Tom Dyer. dev43: Claude (Opus 5.5), grid chat.

## dev44 (16 Dec 2026)

Base: v0.1-dev43. Changed: `tests/virtual_replay.sh` (a virtual run that exits nonzero now prints its last lines; part B once failed there with nothing left to read), `tests/run_tests.sh` (the µMI guests and the frozen qemu-umi come from packages/rexxos_umi_guest_bundles, dev2 or dev1, when GRID_UMI_*_BUNDLE / GRID_UMI_QEMU are not given; the SeaBIOS boot uses the system QEMU or GRID_UMI_QEMU and alone SKIPs without one), `README.md`, `integration.json`. `bin/` and `src/` unchanged. Nothing copied. Architecture: Tom Dyer. dev44: Claude (Opus 5.5), grid chat.

## dev45 (16 Dec 2026)

Base: v0.1-dev44. Changed: `src/UmiNativeHost.cls` (the UP run header refusal names the bytes got and wanted), `tests/unit_umi_mixed.rex` (checks print got and wanted; a single rerun on a fresh generation for the known Java dev14 header fault only, announced as KNOWN GUEST FAULT), `tests/run_tests.sh` (version), `README.md`, `integration.json`. Nothing copied. Architecture: Tom Dyer. dev45: Claude (Opus 5.5), grid chat.

## dev46 (17 Dec 2026)

Base: v0.1-dev45. Changed: `src/UmiNativeHost.cls` (GA dev2.1 pin and the seven built-in fitness identities; cREXX dev6 pin, typed calls: crexxCheck, crexxSignature, crexxName, the CRXRES02 answer, the public class CrexxCall), `tests/unit_umi_ga.rex` (dev2 jobs against the host engine, wait=hlt), `tests/unit_umi_crexx.rex` (typed calls), `tests/run_tests.sh` (bundles dev3, GA package dev2.1 on REXX_PATH), new `tests/umi_kvm.rex` (the µMI tests with versions from the repository, for the KVM kit v5), `README.md`, `integration.json`. The CRXARG02/CRXRES02 layouts follow ChatGPT's crexx_wire.py in rexxos_crexx_umi v0.1-dev6; no code copied. Architecture: Tom Dyer. dev46: Claude (Opus 5.5), grid chat.

## dev47 (17 Dec 2026)

Base: v0.1-dev46. New: `src/UmiJson.cls`, `src/UmiJsonHost.cls`, `examples/json_worker.rex`, `tests/unit_umi_json.rex`, `tests/fixtures/crexx_json_backend.py` (a test fixture for ChatGPT's grid_stdio.py). Changed: `src/UmiJobs.cls` (personality json), `src/UmiNativeHost.cls` (a cREXX .string must be UTF-8: .CrexxCall and crexxCheck), `tests/unit_umi_crexx.rex`, `tests/unit_jobs.rex` (UmiPool 0.1-dev47), `tests/run_tests.sh`, `README.md`, `integration.json`. The JSON task protocol is ChatGPT's draft 1 (GRID-PROTOCOL.md, rexxos_crexx_umi v0.1-dev6); no code copied. Architecture: Tom Dyer. dev47: Claude (Opus 5.5), grid chat.

## dev48 (17 Dec 2026)

Base: v0.1-dev47. Changed: `src/UmiNativeHost.cls` (GA: wait for the console line before the freeze; gaDiagnostics), `tests/unit_umi_ga.rex` (the guest's clock; the console check prints what it got), `tests/run_tests.sh`, `README.md`, `integration.json`. Nothing copied. Architecture: Tom Dyer. dev48: Claude (Opus 5.5), grid chat.

## dev49 (17 Dec 2026)

Base: v0.1-dev48. Changed: `src/UmiJsonHost.cls` (jsonRequest, public), `tests/unit_umi_json.rex` (blocks without a trailing LF; the golden pair both ways), `tests/run_tests.sh`, `README.md`, `integration.json`. New: `tests/fixtures/customerfile_golden_request.jsonl`, `tests/fixtures/customerfile_golden_response.jsonl` (Adrian Sutherland's golden pair, as relayed in REQ-00012351; data, not code). Architecture: Tom Dyer. dev49: Claude (Opus 5.5), grid chat.

## dev61 (19 Dec 2026)
Architecture: Tom Dyer. Coding: Claude (Opus 5.5), grid chat.
- Queue Fabric moves from `oorexx_queue_fabric_v0.9-dev8` to `oorexx_queue_fabric_v0.9-dev13` (ChatGPT; published on main):
  default TCP connections count bytes from Socket send (REQ-00012785). bin/grid-emulator, bin/gridsh, tests/run_tests.sh,
  tests/umi_kvm.rex name it. The emulator's own sources are unchanged.

## dev63 (21 Dec 2026)
Architecture: Tom Dyer. Coding: Claude (Opus 5.5), grid chat.
- src/UmiNativeHost.cls: ROM pin -> µMI BIOS 4 (a3cf30db..., umi_abi2_witness v0.1-dev5); JAVA_PINS -> Java µMI dev42
  (guest.elf64 bae49d4a..., template c4956a6d..., rexxos_umi_guest_bundles v0.1-dev4).
- tests: the bundles and BIOS paths move to those packages; unit_umi_mixed's Java dev14 allowance is removed.

## dev64 (21 Dec 2026)
Architecture: Tom Dyer. Coding: Claude (Fable 5.2), grid chat.
- src/UmiNativeHost.cls JAVA_PINS -> Java µMI dev46 (rexxos_umi_guest_bundles v0.1-dev5); tests follow.

## dev65 (22 Dec 2026)
Architecture: Tom Dyer. Coding: Claude (Fable 5.2), grid chat.
- tests/fixtures/crexx_cf_backend.py (new), tests/unit_umi_rexxes.rex section 4: kind crexxumi, ChatGPT's rexxos_crexx_umi v0.1-dev10 adapter and CustomerFile procedure on real cREXX guests through this package's bank transport.
- src/UmiNativeHost.cls JAVA_PINS -> Java µMI dev47 (rexxos_umi_guest_bundles v0.1-dev6); tests follow.

## dev66 (24 Dec 2026)

Base: v0.1-dev65. New: `src/UmiProfile.cls`, `tests/unit_umi_profile.rex`, `tests/trial_guest.rex`, `tests/fixtures/trial_guest/`, `tests/fixtures/bad_libraries/`. Changed: `src/UmiNativeHost.cls`, `src/UmiProvision.cls`, `tests/run_tests.sh`, `tests/unit_jobs.rex`, `README.md`, `integration.json`. dev66: Claude (Opus 5.6). Test library: packages/oorexx_umi_crypto_v0.1-dev1. No file of ChatGPT's or Muse's guests is in this package.

## dev67 (24 Dec 2026)

Base: v0.1-dev66. Changed: `src/UmiNativeHost.cls` (pins), `src/UmiProfile.cls` (library area), `tests/unit_umi_profile.rex`, `tests/unit_umi_bank.rex`, `tests/unit_umi_native.rex`, `tests/umi_kvm.rex`, `tests/unit_jobs.rex`, `tests/run_tests.sh`, `examples/umi_bank.scn`, `examples/umi_native.scn`. Removed: `tests/trial_guest.rex`, `tests/fixtures/trial_guest/`. dev67: Claude (Opus 5.6). Guests: ChatGPT, packages/rexxos_micro_mi_v0.1-dev38 and rexxos_umi_guest_bundles_v0.1-dev7.

## dev68 (24 Dec 2026)

Base: v0.1-dev67. New: `umimessage/` (source, link script, build script, library). Changed: `src/UmiNativeHost.cls` (message slot; bankPid, bankStart, bankEnds), `src/UmiHost.cls`, `src/UmiJsonHost.cls` (stop), `src/UmiProfile.cls` (2 MiB for a firmware's tables), `tests/unit_umi_bank.rex`, `tests/unit_umi_native.rex`, `tests/unit_jobs.rex`, `tests/run_tests.sh`, `README.md`, `integration.json`. dev68: Claude (Opus 5.6).

## dev69 (28 Dec 2026)

Base: v0.1-dev68 (Autobuild PASS). Changed: `src/UmiNativeHost.cls` (a handler for the Java personality, the marker, the two classes, the Java pins), `tests/unit_umi_mixed.rex`, `tests/unit_jobs.rex`, `tests/run_tests.sh`, `README.md`, `integration.json`. New: `examples/java/UmiMessageTest.java` and its class file, compiled with javac 21, release 17. Now requires `rexxos_umi_guest_bundles_v0.1-dev8`. dev69: Claude (Opus 5.6); the Java guest and `UmiService`: Muse (Muse Spark 1.3).

## dev70 (30 Dec 2026)

Base: v0.1-dev69 (Autobuild PASS). Changed: `src/UmiNativeHost.cls` (frames, the wide slot, pins), `src/UmiProfile.cls`, `umimessage/`, `tests/unit_umi_bank.rex`, `tests/unit_umi_native.rex`, `tests/unit_umi_mixed.rex`, `tests/unit_jobs.rex`, `tests/run_tests.sh`, `examples/umi_bank.scn`, `examples/umi_native.scn`, `README.md`, `integration.json`. New: `tests/unit_umi_big.rex`. dev70: Claude (Opus 5.6). Now requires `rexxos_micro_mi_v0.1-dev39` and `rexxos_umi_guest_bundles_v0.1-dev9`.

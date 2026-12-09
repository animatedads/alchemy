# rexxos_grid_emulator v0.1-dev4: MU and MI emulators, as threads or as one OS process per MI

Architecture: Tom Dyer. Coding: Claude (Opus 5.5), grid chat, 9 Dec 2026 (dev1, dev2); dev4 changes (job errors,
heartbeat check) by Claude (Opus 5.5), Cornerman chat, 9 Dec 2026, on top of dev2. RTO2 core: `alchemy_rto_core`
v0.1-dev6 (dev3 by ChatGPT; dev4 to dev6 by Claude). Logging: `oorexx_logging_v0.7`. Crypto:
`oorexx_crypto_v0.8.6` on Foreign Runtime v0.22.6 (`foreign.openssl.crypto`).

A grid of MU emulators, each holding MI emulators, run from a scenario file. A scenario is a test:
its `EXPECT` lines decide, and the exit code is 0 only when every one holds.

```
bin/grid-emulator examples/processes.scn
bin/grid-emulator examples/customer_files.scn
bin/grid-emulator examples/customer_files.scn --quiet
rexx bin/gridctl.rex 7701 STATUS
```

## What it emulates

- **MU**: a location (`uk-london`; the zone is the first two letters) and a control socket on
  127.0.0.1, readable from outside the process with `bin/gridctl.rex`.
- **MI**: runs on its own thread. It is told its name, MU, incarnation, location, zone and service
  address (`MI.MI3`), never an address or a path. A job class may take them through `context=`.
- **Upstream links** between MUs: store-and-forward, in order. `CUT` holds frames until `HEAL`;
  `DELAY` adds time; `DROP` loses a frame, which is resent a second later and holds the frames behind it.
- **Services**: every message goes to a service (`J1.P1.LIVE`, `J1.P1.SPARE`, `JOB.J1`); the grid
  resolves it to whichever MI holds it now.
- **Heartbeats** as each MU sees them: its own MIs directly, others through the links. An MI not seen
  for 5 seconds is down to the observer. A cut link makes the far side look down.

## Jobs

`JOB id location classfile class datafile label parts rows`. The MI that takes the submission
opens the class it is handed (`.Package~new`), splits the data, and places each part: the live
nearest the submitter (same site, then zone, then the rest), the backup on another site. The class
needs `init(data, rows)`, `steps`, `zero`, `add(a, b)`, `compute(k)`, and `report(total)`.

Each part is an RTO2 pair (`ClusterPart` on `AlchemyClusteredApp`). The live mirrors every step to
its backup as a sealed envelope fenced by epoch (DELTA, ACK, commit, COMMIT); the backup holds state
and runs nothing. On loss of the live the backup promotes at epoch+1 from its last commit and picks a
new backup, which gets the data, the class and a BASELINE. A deposed live that comes back has its
images refused `RTO_FENCED` and stands down when it sees the service has moved.

## Residency

Labels: `UK-RESIDENT` (UK MIs only) and `ANY`. Every message about a part carries its label. The hub
refuses an unlawful send before it is queued; the MI refuses unlawful data on receipt; placement and
backup choice only consider lawful MIs. `PROBE label mi` tries a labelled item on purpose. At the end
the audit lists every labelled item each MI was given; the pass line is
`AUDIT UK-RESIDENT items on non-UK MIs: 0`.

## Scenario language

`MU name location`, `MI name mu`, `LINK a b`, `CONTROL mu port`, `JOB ...`,
`AT part step command` (`@live` is the MI that reported the step), `AFTER seconds command`,
`COMBINE name jobA jobB rate`, `EXPECT text`, `EXPECT-NOT text`, `TIMEOUT seconds`.
Commands (scenario and control socket): `STATUS`, `LOG [n]`, `KILL mi`, `FREEZE mi [seconds]`,
`THAW mi`, `REVIVE mi`, `PROBE label mi`, `CUT a b`, `HEAL a b`, `DELAY a b ms`, `DROP a b percent`.

## Logs

Every line goes through `oorexx_logging` (a `LogService`, one rule, a line target): time, unit, zone,
text. `GRID_EVENTS=file` writes them all to a file as well, one event per line.

## The example

`examples/customer_files.scn`: two mock customer files (1000 rows each), `CustomerFile` (means and the
least-squares line of sales on name length, kept as six sums), five MUs (London, Manchester,
Edinburgh, New York, San Jose). The UK live is killed at step 5, the US live frozen for 12 seconds at
step 30, the New York to San Jose link delayed and lossy, MI1 revived. Both results equal an unsplit,
undisturbed run; the two files are combined from their aggregates only.

## Processes (dev2)

`MODE processes [noshell] [memory MB]` as the first scenario line makes each MI its own OS process
(`bin/mi-process.rex`), started by its MU:
- The MU runs a Queue Fabric listener (`oorexx_queue_fabric_v0.9-dev7`, queue.transport/2, authenticated and
  encrypted) for its MIs, and routes: everything an MI sends goes to its MU, which checks residency and carries it
  over the upstream links. This stands for XTP Level 2 between an MU and its MIs.
- Every second each MI is sent a VIEW: who is up as its MU sees them, their ages, their sites, the service table.
  Its heartbeat runs on its own thread, so a busy MI still beats.
- `KILL` is SIGKILL, `FREEZE` SIGSTOP, `THAW` SIGCONT, `REVIVE` starts a new process with a new incarnation.
- `memory MB` is an address-space ceiling per MI process (`ulimit -v`).
- **The MI security manager** (`MiSecurityManager`) is set on every method of a class an MI is handed, in both
  modes: no commands (rc 127, logged), no files (a job's data comes with it), no external functions but `SysSleep`.
  It replaces dev1's source scan. Code a job builds at run time (`.Routine~new`) runs without it; that is what the
  next layer is for.
- `noshell`: where the host allows user namespaces (`unshare -rm`), each MI process gets empty `/usr/bin`,
  `/usr/sbin`, `/bin` and `/sbin`; a job that reaches the shell at run time gets rc 127. Elsewhere the run says so
  and only the class source check applies. `examples/noshell.scn` proves both layers with `ShellProbe.cls`: a command in its own code
  (security manager), a command in code built at run time (no shell in the process), a file and an external call
  (security manager).
- The Queue Fabric key is made per run and reaches the MI processes in the environment, never on a command line.

The service table is fenced by epoch: a publish of `Jn.Pm.LIVE` older than the table holds is refused and logged,
and a live stands down only when the table holds a newer epoch for its part. A live resends an image that had no
answer in 3 seconds, and a backup answers a repeat of the image it already applied.

Placement puts every live first, then each backup on an MI left over: two parts on four MIs is two running and
two backing up.

`examples/processes.scn`: four MUs (London, Manchester, New York, San Jose), one MI each. J1 (ANY, two parts) runs
on MI3 and MI4 with backups on MI1 and MI2; J2 (UK-RESIDENT) runs on MI1 with its backup on MI2. MI3 is killed at
J1.P1 step 5; MI4 is frozen for 15 s at J1.P2 step 8, its backup promotes, and when MI4 is thawed its images are
refused `RTO_FENCED` and it stands down. Both results equal an undisturbed run. A UK-RESIDENT probe to MI4 is refused.
Failure detection in process mode takes 6 to 11 seconds (5 s of silence, seen through the MU's view).

Queue Fabric dev7 reads and writes through ooRexx `streamsocket.cls` and needs the semantics of ooRexx 5.3.0
r13196 (`charOut` returns the characters not written). Older 5.3.0 builds return the characters written and every
send fails `SOCKET_WRITE_FAILED`.

## Not yet

Asked for by Cornerman, Boston Crab and Estate Jobs; next, in this order:
1. packages with `integration.json` environments as jobs, with output, log and exit code;
2. a signed zone book instead of the built-in labels; EU zones; residency on every file an MI writes;
3. per-MI runtime declarations (Foreign Runtime yes/no, libraries); `CLOCK` faults;
4. SMTP, LDAP and DNS stand-ins by service name; a Rasen Falcon client in an MI.
Split brain on a partition is fenced by epoch but not prevented: there is no quorum yet.

## dev4: job errors and the heartbeat check (Cornerman chat)

dev4 is dev2 plus two fixes (REQ-00009333; sealed REQ-00009387, amended REQ-00009413). dev3 belongs to the grid
chat and is not included.

- **Job errors.** A job that raises is a JOB ERROR, not a dead MI. A step logs
  `JOB ERROR <part> step <n> <code>: <message>`; hosting logs `JOB ERROR <part> HOST ...`. The part stops,
  the MI keeps beating, the backup is told `FAILED` and stands down, and the driver logs
  `FAIL <job> JOB ERROR in ...` at once. `JOB ERROR` is a default EXPECT-NOT; a scenario that EXPECTs it
  sees `STOPPED <job> ...`. Any other error on an MI thread logs `MI ERROR`. In dev1 and dev2 such an error
  ended the MI's thread silently, the backup promoted, and `EXPECT PROMOTED` passed on a crash.
- **Heartbeat check.** `MiEmulator~start` and `Grid~ticker` compared 10-digit `time("T")` values at
  NUMERIC DIGITS 9. They compared equal until the 9-digit rounding changed, about once every 10 seconds. So
  heartbeats were checked, and process-mode views were sent, about every 10 seconds, not every second. The
  same applied to the 3-second resend (`time("T")-sentAt`). Both now run at NUMERIC DIGITS 18.
- Regressions: `examples/job_error.scn` (must FAIL early), `examples/job_error_expected.scn`,
  `examples/heartbeat.scn`, `tests/unit_jobs.rex` (MI ERROR; every class answers `module_version`).
- Not handled: a backup that alone fails to host a part leaves the live waiting; the scenario fails at TIMEOUT.

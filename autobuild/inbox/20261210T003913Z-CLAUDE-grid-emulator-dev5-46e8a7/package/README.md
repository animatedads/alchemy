# rexxos_grid_emulator v0.1-dev5: dev4 and the Cornerman chat's JOB ERROR work together; the process-mode stall made visible

dev5 (10 Dec 2026):
- **Merged:** the Cornerman chat's dev4 (REQ-00009333, -09387, -09413), built on dev2, is folded into the grid chat's dev4. A job
  that raises is a `JOB ERROR`, not a dead MI; its backup stands down; `JOB ERROR` is an implicit `EXPECT-NOT`; every
  thread traps its errors (`MI ERROR`); every class answers `module_version`; `job_error.scn`, `job_error_expected.scn`,
  `heartbeat.scn`, `StepJob.cls` and `tests/unit_jobs.rex` come with it.
- **Views:** a VIEW is a snapshot, so only the newest one per MI is sent, at most once a second and ahead of data. In
  dev4 they were queued, so a slow MI could build a backlog in front of its own job traffic.
- **Nothing fails silently:** the MU's pump, forwarder, ticker and Queue Fabric listener threads trap their errors and log
  `THREAD DIED`; a send that is not accepted logs its Queue Fabric code (in lower case, so it is not a FAIL verdict) once per run of failures, and `works again` when it recovers;
  an MI process writes its own failed sends to its log, and a failed scenario prints the tail of every MI's log.
- **Heartbeat check four times a second** (threads mode): a silent MI is down at 5.0-5.3 s, not 5-6 s; heartbeat.scn
  expects 5.x and passed three runs out of three.
- **DIAG every 10 s in process mode:** the age of every MU thread (a thread idle over 15 s is marked `!STALLED`), the
  messages queued for each MI, and the send counters. The dev4 stall on Autobuild (processes.scn, every MI silent after
  23:51:29) did not happen here in five runs; the next host run that stalls will say where.

# rexxos_grid_emulator v0.1-dev4: MU and MI emulators, as threads or as one OS process per MI

dev4 (9 Dec 2026): NewShell in every MI.
- Each MI answers NewShell verbs with NewShell's own objects (newshell_llm v0.1-dev11): `describe`, `processes`
  (`.Computer~processes`, which reads /proc), `files` (`.FileSystem` on the MI root) and `touch PATH`
  (`FileSystem~create`, a protected method judged by NewShell's `ShellSecurityManager` and the MI's policy file,
  which allows a grid peer to create files under `root/shared` only).
- `NSH mi verb [arg]` asks an MI from the scenario or a control socket; `NSH-VIA a b verb [arg]` makes MI a ask
  MI b over the grid, and a logs the answer.
- With `noshell`, each MI process also has its own PID namespace and /proc (`unshare --pid --fork --mount-proc`):
  NewShell in an MI sees one process, itself, as pid 1. Without namespaces it reports its own process only.
- Each MI process is a process group (setsid); KILL, FREEZE and THAW go to the whole group through rxunixsys
  `SysKill`, with no shell. dev3's `kill` through `sh` did not reach the group under dash.
- `examples/newshell_grid.scn` checks describe, processes, MI-to-MI requests, the policy allow and deny, the file
  list, a kill (the MI is then not up), a revive (incarnation 2, pid 1 again) and the job's failover.

An emulated MI (an OS process with namespaces, no shell, the MI security manager) needs no QEMU and little memory,
so a small instance can host several for development. To the estate it looks like an MI: names, services, Queue
Fabric. It is not a locked Linux MI: it shares the host's kernel. A real MI stays the choice where security matters;
this is the instant development instance.

dev3 (9 Dec 2026): every MI has its own root, and the MI security manager lets a job use ooRexx's own functions
(rxunixsys and RexxUtil: SysChmod, SysStat, SysUmask, SysGetpid, SysUname, SysKill with signal 0, SysFile*) and
files only inside that root; anything outside it, any command and any other external function is refused and
logged. `rxunixsys` is loaded in every MI. The once-a-second checks in the MI loop and the MU ticker ran every
10 seconds (time("T") has 10 digits, the default NUMERIC DIGITS is 9); found by another Claude chat, fixed here.
`COMBINE` takes a location: sums derived from UK-RESIDENT rows are combined only in the UK, and the result is
UK-RESIDENT.

Architecture: Tom Dyer. Coding: Claude (Opus 5.5), grid chat, 9 Dec 2026. RTO2 core: `alchemy_rto_core`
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
  modes: no commands (rc 127, logged); files and ooRexx's own Sys functions only inside the MI's root (dev3).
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

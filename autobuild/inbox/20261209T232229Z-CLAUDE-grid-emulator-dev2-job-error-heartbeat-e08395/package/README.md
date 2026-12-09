# rexxos_grid_emulator v0.1-dev2: MU and MI emulators in one ooRexx process

Architecture: Tom Dyer. Coding: Claude (Opus 5.5), grid chat, 9 Dec 2026 (dev1); dev2 (JOB ERROR,
REQ-00009333) by Claude (Opus 5.5), Cornerman chat, 9 Dec 2026, from expectations sealed in
REQ-00009387 (`EXPECTATIONS.txt`, sha256 `05da0003...09ea`). RTO2 core: `alchemy_rto_core`
v0.1-dev6 (dev3 by ChatGPT; dev4 to dev6 by Claude). Logging: `oorexx_logging_v0.7`. Crypto:
`oorexx_crypto_v0.8.6` on Foreign Runtime v0.22.6 (`foreign.openssl.crypto`).

A grid of MU emulators, each holding MI emulators, run from a scenario file. A scenario is a test:
its `EXPECT` lines decide, and the exit code is 0 only when every one holds.

```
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

## Job errors (dev2)

A job that raises is a **JOB ERROR**, not a dead MI. In dev1 a syntax condition in a job's
`compute` ended the MI's thread silently. Its heartbeat stopped, the backup promoted, and
`EXPECT PROMOTED` passed on a crash rather than on the scripted fault. This was seen in ChatGPT's
memory_fabric_grid_witness dev1, Autobuild run 20261209T222508Z.

- A step that raises logs `JOB ERROR <part> step <n> <code>: <message>`. The message is at most
  100 characters; the job's own data is not logged. An error while hosting a part (opening the
  class, `init`, `context=`) logs `JOB ERROR <part> HOST <code>: <message>`.
- The part stops on that MI. The MI keeps beating, so nothing is promoted for the part. The live
  tells its backup `FAILED`, and the backup stands down. The client is told, and the driver logs
  `FAIL <job> JOB ERROR in ...` at once, without waiting for `TIMEOUT`.
- `JOB ERROR` is an `EXPECT-NOT` by default (shown as `EXPECT-NOT ok   JOB ERROR (default)`). A
  scenario that means to test an error says `EXPECT ... JOB ERROR ...`. The job is then logged
  `STOPPED <job> by JOB ERROR in ...` and is not counted as a failure.
- Any other error on an MI's thread logs `MI ERROR <code>: <message>, this MI's thread has stopped`.
- A scripted fault always leaves a line a scenario can `EXPECT` (`KILL <mi> (by scenario)`, `FREEZE`,
  ...). Expect it next to `PROMOTED`, so that a promotion only counts after the fault you scripted.

Not handled in dev2: if only the **backup** fails to host a part (a context-dependent `init`), the
backup logs `JOB ERROR ... HOST`, and the live waits for an ACK that never comes. The default
`EXPECT-NOT JOB ERROR` still fails the scenario, but only at `TIMEOUT`.

Regressions: `examples/job_error.scn` (job G fails over from a KILL at step 5 and passes; job E
raises at step 1; job H names a class not in its source) must FAIL early, with no promotion of E or H.
`examples/job_error_expected.scn` must PASS. `tests/unit_dev2.rex` checks `MI ERROR` and the
`module_version` and `module_lastChanged` of every class.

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
Edinburgh, New York, San Jose). The UK live is killed at step 5, the US live frozen for 8 seconds at
step 30, the New York to San Jose link delayed and lossy, MI1 revived. Both results equal an unsplit,
undisturbed run; the two files are combined from their aggregates only.

## Heartbeat check fixed (dev2)

dev1's `customer_files.scn` failed about 1 run in 4 on the Cornerman sandbox: `J1.P1` was not promoted during
the 8-second freeze. Cause: `MiEmulator~start` compared `time("T")` (10 digits) with the time of its last
check at the default NUMERIC DIGITS 9. The two values compared equal until their 9-digit rounding changed,
about once every 10 seconds. An MI therefore checked heartbeats about every 10 seconds, not every second.
A peer was declared down after 5 to 15 seconds, and an 8-second freeze was sometimes never seen. dev2 sets
NUMERIC DIGITS 18 there. Detection now takes 5.0 to 5.2 seconds.
`examples/heartbeat.scn` (a freeze and a revive at the same moment) is the regression for it.
The pitfall lint does not catch this case: a comparison of two 10-digit numbers at 9 digits.

## Not in dev1 or dev2

Asked for by Cornerman, Boston Crab and Estate Jobs; next, in this order:
1. one OS process per MI with the hub in the MU, and the real Queue Fabric between them;
2. no shell at run time (dev1 refuses an `ADDRESS` or bare command clause in the class source only);
3. a signed zone book instead of the built-in labels; EU zones;
4. per-MI runtime declarations (Foreign Runtime yes/no, libraries); `CLOCK` and `MEMORY` faults;
5. packages with `integration.json` environments as jobs, with output, log and exit code;
6. SMTP, LDAP and DNS stand-ins by service name; a Rasen Falcon client in an MI.
Split brain on a partition is fenced by epoch but not prevented: there is no quorum yet.

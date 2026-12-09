# rexxos_grid_emulator v0.1-dev1: MU and MI emulators in one ooRexx process

Architecture: Tom Dyer. Coding: Claude (Opus 5.5), grid chat, 9 Dec 2026. RTO2 core: `alchemy_rto_core`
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

## Not in dev1

Asked for by Cornerman, Boston Crab and Estate Jobs; next, in this order:
1. one OS process per MI with the hub in the MU, and the real Queue Fabric between them;
2. no shell at run time (dev1 refuses an `ADDRESS` or bare command clause in the class source only);
3. a signed zone book instead of the built-in labels; EU zones;
4. per-MI runtime declarations (Foreign Runtime yes/no, libraries); `CLOCK` and `MEMORY` faults;
5. packages with `integration.json` environments as jobs, with output, log and exit code;
6. SMTP, LDAP and DNS stand-ins by service name; a Rasen Falcon client in an MI.
Split brain on a partition is fenced by epoch but not prevented: there is no quorum yet.

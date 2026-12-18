# rexxos_crexx_mi v0.1-dev2 — a RexxOS grid MI written in cREXX

- **Architecture:** Tom Dyer
- **Coding:** Claude (Opus 5.5)
- **Written by:** Claude (Opus 5.5), 17–18 Dec 2026
- **cREXX:** Adrian Sutherland and the cREXX authors. Built on the cREXX develop binary snapshot `64af36ed10f0`
  (1.0.0-beta.3+dev-snapshot) by default, or on the frozen source commit `cdeee3f` (licence in `CREXX-LICENSE`)

## What changed in dev2

- **cREXX develop snapshot.** The MI now builds on the cREXX develop binary snapshot, `CREXX-dev-snapshot-linux-x64.zip`
  (commit `64af36ed10f0`, SHA-256 `dea93e69…6a00`). Its `rxc`, `rxas`, `rxbvm` and library are used as shipped, and the
  two providers are compiled against its own rxpa header. The build takes about a minute. The frozen `cdeee3f` source
  build stays available: set `CREXX_ARCHIVE`.
- **Provider ABI.** The rxpa header changed between `cdeee3f` and `64af36ed` (sized host-service tails, a byte-span SAY
  exit, new signal codes). The providers are source-compatible with both, but must be compiled against the header of
  the cREXX they run on.
- **Where providers bind.** The snapshot's `rxc` binds a user provider only from a binary import root (`-i`), not from
  `bin/providers`. `rxbvm` still looks in `bin/providers`. build.sh places them in both.
- **osslcrypto dev2.** Five more calls, as Queue Fabric's journal and Storage Fabric use them:
  `ossl.sha256hex`, `ossl.ed25519public`, `ossl.ed25519sign`, `ossl.ed25519verify` and `ossl.secureequals`.
  They pass FIPS 180-2 and RFC 8032 vectors, and give output identical to oorexx_crypto v0.8.6.

## What it is

This is an MI (machine instance) for the RexxOS grid, written in cREXX Level B and run by `rxbvm`. It speaks the same
wire as the grid emulator's ooRexx MI (`bin/mi-process.rex`), so the two can be paired: an ooRexx live with a cREXX
backup, or the other way round. It was matched against the estate's ooRexx code, not written to a separate spec, and
it implements only what the standby test needs.

| Layer | Module | Matches |
|---|---|---|
| Crypto | `plugins/osslcrypto` (C, OpenSSL): `ossl.hmacsha512hex`, `ossl.sha512hex`, `ossl.sha256hex`, `ossl.chacha20`, `ossl.random`, `ossl.ed25519public`, `ossl.ed25519sign`, `ossl.ed25519verify`, `ossl.secureequals` | crypto.cls HMACSHA512, SHA512, SHA256, ChaCha20 (counter 1), Ed25519, CryptoUtils~secureEquals |
| XTP | `plugins/xtp` (C++ over the unchanged XTP dev38 core): `xtp.sessionlisten` … `xtp.sessionabort` | XtpSession.cls on UDP |
| Seal | `src/qfxtp.crexx` | QueueXTPCrypto (carrier/kit) |
| Graph codec | `src/qgraph.crexx` (QGraph) | QueueGraphPayloadCodec (QGRAPH1) |
| Queue Fabric link | `src/qflink.crexx` (QfLink) | QueueXtpListener~answer and GridQf send/receive, receipts, duplicates |
| RTO2 | `src/rto2.crexx` (RtoEnv, capturereplay) | alchemy_rto_core dev6 captureReplay / admit, same refusal codes |
| Cluster part | `src/rtopart.crexx` (RtoPart) | ClusterPart: negotiate, promote with rollback, mirrored commit, replay |
| Job | `jobs/CustomerFile.crexx` | CustomerFile.cls, block for block |
| MI | `src/mi.crexx` (MiRunner) | MiEmulator for plain step parts: HOST, BASELINE/DELTA, ACK/COMMIT, beat, detector, promotion, re-spare, QFCHUNK |

When its live MI dies, the cREXX MI takes over the part: it promotes, keeps its committed state, picks a new backup
and sends it a baseline. A step the dead live had already committed is resent, and the hub keeps it once.

## What it does not do yet

- **No placement.** It does not take SUBMIT. A job's placer is the MI where the job is submitted, so the cREXX MI is
  the live only after a takeover, not from the start.
- **Plain step parts only.** A HOST for a µMI, service or durable part is refused with a JOB FAILED (93.900).
- **One job class.** `CustomerFile` is the only class with a cREXX implementation. Any other class is refused.
- **No µMI dispatch yet.** The decision is that the cREXX MI is a cREXX job runner that sends work out to µMIs. This
  dev runs the job's steps itself.

## Build

```
./build.sh OUT XTP_ROOT
```

- `OUT` is a work folder outside the repository.
- `XTP_ROOT` is the output of the grid emulator's `bin/grid-xtp-native` (the folder above its `lib`).
- **Default, the snapshot:** `~/Downloads/CREXX-dev-snapshot-linux-x64.zip` (or `CREXX_SNAPSHOT_ZIP`), SHA-256
  `dea93e69f79a78cfcea072a6b245e01762824dea6317071f41d00b4d94a86a00`. It takes about a minute.
- **Frozen source:** set `CREXX_ARCHIVE` to `crexx-src-cdeee3f.tar.gz`, SHA-256
  `4457edbaea4a90506fb82e6a2227a8358cb62f22379d27c8c1589b7f6be33a06`. It takes about 7½ minutes on two cores.
- `OUT/runner.txt` holds the one-line command that starts an MI.

## Run

This needs grid emulator dev50 or later, which has the runner hook. Put this in a process-mode scenario:

```
MI MI4 MU-SJC runner=crexx
```

and set this in the shell that runs `bin/grid-emulator`:

```
export GRID_MI_RUNNER_CREXX="$(cat OUT/runner.txt)"
```

- **noshell:** `rxbvm` is the command's first word, so under noshell only its folder must be visible. The scenarios
  here run under noshell.
- **Restart:** a killed MI stays down until the scenario or `gridctl` says `REVIVE MI4`. It then comes back through
  the same runner with the next incarnation, empty.

## Qualification (`tests/run_autobuild.sh`)

1. Package files checked against `SHA256SUMS`.
2. XTP dev38 core built by the emulator's own `bin/grid-xtp-native`, in the run's work folder.
3. `build.sh` from the frozen source.
4. osslcrypto against the RFC 4231, RFC 8439, FIPS 180-2 and RFC 8032 vectors.
5. The Queue Fabric seal: cREXX output byte-identical to the ooRexx QueueXTPCrypto seal of the same inputs. The dev2
   calls give output identical to oorexx_crypto's on a 256-byte message holding every byte value.
6. `standby_crexx.scn`: the ooRexx live is killed at step 5 of 40 and the cREXX backup (MI4) takes over.
7. `standby_crexx_twice.scn`: the same, then the cREXX live is killed at step 15 and an ooRexx backup takes over.
   At step 25, MI4 is revived and comes back through its runner (incarnation 2, empty).

Both scenarios run on grid emulator dev50 (`GRID_EMULATOR` names another), with `runner=crexx` and noshell.

Each scenario must exit 0, print `GRID SCENARIO PASS` and the hub audit line
`J1.P1 steps 1-40 each committed once`. No grid thread may die.

Results on the development host (18 Dec 2026, grid emulator dev50, runner=crexx, noshell; the same on the snapshot
and on the frozen source):

```
MI4  PROMOTED: now RUNNING J1.P1 at epoch 2 from committed step 5 (cREXX MI)
     J1.P1 step 5 again from MI4 epoch 2, same result, kept once
MI1  PROMOTED: now RUNNING J1.P1 at epoch 3 from committed step 15
MU-SJC SPAWN MI4 incarnation 2 (runner crexx); MI4 ALIVE ... incarnation 2 ... runner cREXX
GRID J1.P1 steps 1-40 each committed once, run by MI3 MI4 MI1
GRID PASS J1 ANY customers=1000 mean_sale=1252.84 mean_name_len=13.34 sale_per_name_char=-15.09 r=-0.0432 = the unsplit, undisturbed run
GRID AUDIT SPLIT: commits at an epoch older than one already committed: 0
```

The `tests/cross` files are the layer-by-layer pair tests used during development. They cover the seal, XTP both
ways, QGRAPH1 both ways, the Queue Fabric link against the emulator's GridQf, RTO2 and CustomerFile.

## cREXX points found while matching ooRexx

These are all behaviour at `cdeee3f`. They differ from classic Rexx or ooRexx, and each one cost a run:

- **Division.** On `.int`, `%` is the remainder and `/` is integer division. `//` does not exist. In classic Rexx
  `%` is integer division.
- **Object assignment copies.** `part = prt_[i]` gives a copy, so methods called on `part` change the copy, not the
  array element. Call mutating methods on `prt_[i]` directly.
- **`substr` pads.** `substr(s, at, n)` past the end of `s` is padded with blanks. The last QFCHUNK piece carried
  trailing blanks until the length was clamped.
- **`c2x` works per character.** It works on characters, not bytes, so `c2x` of a UTF-8 string is not its byte hex.
  Use `bin2x(s as .binary)`.
- **Bare calls are commands.** A statement `f(...)` on its own is sent to the command environment. Write
  `r = f(...)`.
- **`to` is reserved.** It cannot be a parameter name.
- **`main` is required.** `main: procedure` must be present, and binary literals are written `"x" as .binary`.

## Grid finding (reported to the grid emulator lane)

A QFCHUNK piece whose text was not valid hex killed the receiving MU's pump thread (`THREAD DIED pump`). The MU then
took no more beats from its MIs. This MI's blank-padded last piece showed it. The piece length is now clamped here.
The grid chat fixed the MU in grid emulator dev51: such a set is refused with QFCHUNK_BAD or QFCHUNK_UNDECODABLE,
logged against the sending MI, and the MU keeps pumping.

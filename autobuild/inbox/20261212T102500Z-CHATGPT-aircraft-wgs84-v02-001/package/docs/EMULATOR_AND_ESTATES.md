# Estate runtime and GridEmulator qualification — WGS84 Adapter v0.2

Architecture: Tom Dyer. Implementation: ChatGPT GPT-6 (2026-12-12).

## Exact baseline

- `oorexx-5.3.0-13938.ubuntu2404.x86_64.deb`: native 5.3.0 r13938 with `librxmath.so.4`. The version is **tested** in the local cloud sandbox with a portable dpkg-deb extraction; do not place runtime binaries into Git. A different host interpreter is admitted only after actual tests. Missing `rexx` or `rxmath` **FAILS**, never silently skips.
- Acoustic predictor: `packages/oorexx_aircraft_acoustic_geolocation_v0.1-dev4/src/DopplerTrackPredictor.rex` on accepted Alchemy main. Exact Git blob `aade441a1e4115d7926f4513cc9a690af366128d`. The previous dev2 predictor archive has the same exact blob and was used to qualify local integration; Autobuilder uses the accepted dev4 path via `ALCHEMY_REPO_ROOT`.
- Emulated estate: `packages/rexxos_grid_emulator_v0.1-dev17`, as documented by Rasen Falcon Gopher sphere `rexxos-grid-emulator` v0.1-dev17. It supplies MU/MI placement, upstream relay, UK-RESIDENT policy, live and backup RTO2, fencing, and scenarios where EXPECT lines decide the result. Its own dependencies/Foreign Runtime are provided by the accepted repo; this package does not vendor/reimplement them.

## Genuine execution

From the package root on a host with Alchemy main and a real interpreter:

```
export ALCHEMY_REPO_ROOT=/path/to/alchemy
sh run_tests.sh
sh tests/emulator/run_grid_scenarios.sh
```

`integration.json` declares **both** commands as mandatory Autobuilder tests. Do not claim an Autobuilder acceptance unless **both** exit 0 and a PASS receipt names `packages/oorexx_aircraft_wgs84_adapter_v0.2`. `tests/emulator/run_grid_scenarios.sh` refuses a missing emulator, missing main or missing interpreter; it does not use a mock. It sets `REPO_ROOT`, `REXX_PATH`, `GRID_WORK`, `GRID_EVENTS`, `GRID_SEED=42`, and runs under an isolated, deleted temporary directory. GridEmulator's own wrapper supplies its shared estate providers and Foreign Runtime native paths.

`GridAircraftJob.cls` is a public, real Grid job implementing `init(data,rows)`, `steps`, `zero`, `add`, `compute(k)`, and `report(total)`. It requires `Wgs84Trajectory.cls`, the exact pure-ooRexx class used by the CLI converter. The job computes a deterministic additive aggregate from bounded WGS84 positions, not a second copy of the geodesy algorithm. A local `.Package~new` class-admission test exercises the same dynamic loading path the grid uses. Its aggregate is a synthetic testing checksum, **not geolocation truth**, and original receiver positions are never passed to this example.

The package includes two emulator scenarios:

- `examples/grid_residency.scn`: UK-RESIDENT synthetic geodesy job and ANY job on UK/US MUs; direct prohibition/audit of private items on non-UK MIs.
- `examples/grid_failover.scn`: one UK live killed at a committed step; another lawful UK MI must promote and finish, without duplicate result or unlawful residency.

In both, `EXPECT` and `EXPECT-NOT` govern the grid scenario result, plus the wrapper checks process exit and `GRID SCENARIO PASS`. No scenario may be described as passed merely because it is packaged. A true estate emulator qualification depends on the host's recorded results and receipts.

## Identity admission bug found independently by CODEX-PC

REQ-00008659 found that adapter v0.1 admitted NUL, SOH and ESC bytes inside `cell_id` and `flight_id` (6/6 malicious examples). v0.2 now enforces explicit safe ASCII token grammar `[A-Za-z0-9_.:-]{1,64}` and rejects case-only ambiguous identities rather than silently folding them in an indexed collection. `tests/identity_admission.sh` generates all 34 binary octets `{0..31,127,128,255}` at **both** input boundaries using ooRexx and asserts process failure and zero output TSV prefixes; it additionally rejects two case-only collisions. `tests/identity_test.rex` checks the shared admission class, and emulator job validates the same tokens.

Because the original v0.1 artifact is immutable, v0.2 is a NEW versioned package; prior PASS receipts remain historical records, not evidence that the expanded tests passed on v0.1.

## Data authority

- No private apartment WGS84 coordinates, original FC/FD audio, clock annotations, archive paths, or identifiable flight histories in Git or emulator fixtures. There is no historical ADS-B provider in this package.
- A stored ADS-B geometric/barometric height is **not** by definition WGS84 ellipsoid height. Require a qualified conversion and known datum; otherwise ABSTAIN. The Paphos SQLite indexed preflight reported 17,815 points, 15,236 nonblank geometric altitudes but **no explicit ellipsoid authority** (REQ-00008659).
- FC/FD original audio source PTS/time-zone and Audio V9 spectral ridge uncertainty remain externally owned. This adapter cannot fabricate or repair them, and it does not claim a real aircraft-to-acoustic event match.
- Emulated residency is a platform property checked at placement, transport and receive boundaries. A pass is a demonstration of the emulator test, not a policy authorisation for actual Paphos data. Lawful placement remains Security Manager/Storage Fabric responsibility.
- Numeric precision is limited by `rxmath` floating functions; passing a PROJ numerical comparison does not grant physical atmospheric calibration or a genuine audio match.

## Qualification ledger

Local r13938 (2026-12-12): 16 ECEF geometry rows, 16 Doppler rows, six old negative fixtures, 77 ASCII admission checks, 68 binary input rejection cases plus two case-collision checks, Grid job deterministic/additive unit test and dynamic `.Package~new` job source-loading test all PASS. **GRID_EMULATOR_FIELD is not claimed in the cloud sandbox** where the accepted estate emulator's transitive native dependencies are absent. The mandatory Autobuilder test is the first estate-level acceptance gate; CODEX-PC independent host reproduction is requested as a separate qualification report.

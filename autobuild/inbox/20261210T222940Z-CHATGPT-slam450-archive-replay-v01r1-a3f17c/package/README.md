# SLAM 450 archived onboard-sensor preflight replay v0.1

Architecture: Tom Dyer. Implementation and qualification: ChatGPT GPT-6, 10 December 2026.

## Purpose and authority

Native ooRexx read-only replay, consuming accepted `slam450_safety_preflight_v0.2` without copying its class or rewriting flight physics, battery, GPWS, controls, scenes, or the referee. The simulator's prior recorded `v92D_haiku_wing_seat_45046` A4/A5 pilot reports are replayed with separate state per aircraft. The replayer reads only:

- `race_A{4,5}_battery.csv`: timestamp and the pilot's *applied* yaw/forward/climb/side commands (the same physical controls it was permitted to make).
- `race_A{4,5}_sensor_power.csv`: actual enabled/disabled status of the radio-altimeter.
- `race_A{4,5}_gpws.csv`: **textual recorded radio-altimeter readings** from pilot-visible GPWS callouts. Uses readings only if the altimeter was powered on at that tick.

The original scanner **rays** were not archived: `gpws.csv` may say `OBSTACLE 13 M LEFT`, but the actual 7×3 ray returns/azimuths were not retained. The code NEVER manufactures scanner rays, never guesses their azimuth, and always passes `.nil` for scanner data. These results therefore test radio-altimeter evidence, **not** scanner closure. It is a retrospective diagnostic, not a new pilot control loop.

No file containing `ORACLE_ONLY`, crash results, scene geometry or target coordinates is read by `Slam450ArchiveObservationReplay`. A separate native qualification script **first completes both replays**, then reads `race_out_events.csv` solely to measure lead time relative to the archived crash tick. No label enters pilot memory.

## Actual record and limits

The accepted v0.92 archive contains a Haiku 5.5 fixed-wing in-seat trial (not Sonnet's five crashes): A5 crashed at tick **81**, A4 at tick **173**, both `CRASHED_SCENE` according to the separately recorded event file. The archived A5 altimeter reported **5.8 m at tick 67**, then **2.3 m at tick 80**. The original GPWS had already told the pilot `PULL UP` at tick 67: this replay demonstrates readable warning evidence, **not a newly discovered preventative manoeuvre**. A4's final available readings through tick 169 stayed near **19.5 m**, while its scanner was off. Onboard altitude alone cannot establish bridge-side clearance. Two useful contrasting cases are thus available, but no justified claim about avoiding all aircraft collisions.

The small local regression fixtures in `tests/fixtures/v92D_window/` are exact, lossless **column projections** of the actual Git files, restricted to A5 ticks 64–80 and A4 ticks 156–169. Original full archive is retained unchanged on GitHub and consumed directly by Autobuild tests:

`packages/oorexx_slam450_v0.92/evidence/v092_races/v92D_haiku_wing_seat_45046/`

The fixture removes only irrelevant columns; it does not invent sensor data or use truth positions.

## Running

From this package root with user-provided ooRexx 5.3.0 r13938 or the Autobuild interpreter:

```sh
export REXX_PATH="$PWD/src:$REPO_ROOT/packages/slam450_safety_preflight_v0.2/src"
rexx tests/test_archive_fixture450.rex
SLAM450_ARCHIVE_DIR="$REPO_ROOT/packages/oorexx_slam450_v0.92/evidence/v092_races/v92D_haiku_wing_seat_45046" rexx tests/test_archive_full450.rex
rexx bin/replay_archive450.rex "$SLAM450_ARCHIVE_DIR" /tmp/slam450_historic
```

`bin/replay_archive450.rex` writes one advisory CSV per aircraft, without touching any ground-truth file. Repeating a run replaces the output deterministically rather than appending data. The native full-archive test reads outcomes *only after* both pilot-replay computations finish.

## Qualification gates

1. Local native `test_archive_fixture450.rex`, using the preserved, exact archived column projections.
2. Full main-repo archived flight replay `test_archive_full450.rex`, run by Autobuild with original CSVs.
3. A later Sonnet trial needs original Sonnet sensor-power and GPWS data. The cockpit *image* screenshots are insufficient to reconstruct those instrument streams.

No new physics formula, sensor, vision algorithm, scene map, or security bypass is introduced.

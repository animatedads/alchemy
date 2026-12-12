# SLAM 450 warning-response audit v0.1

Architecture: Tom Dyer. Implementation: ChatGPT GPT-6, 12 December 2026.

## Purpose

A read-only **offline** analysis of a pilot's *next recorded flight-control command* after an onboard warning. Uses two accepted estate components unchanged: `slam450_safety_preflight_v0.2` and `slam450_archive_preflight_replay_v0.1`. No synthetic physics, raw sensor fabrication or direct steering changes.

Input authority is limited to the pilot-visible radio-altimeter GPWS text, actual sensor switch states (via the accepted replay) and recorded applied flight commands. The preflight diagnostic returns `CRITICAL`, `CAUTION`, `UNKNOWN`, or an observed-clear sector. This auditor additionally reads `PULL UP` from the original pilot-visible GPWS text. The current turn's command is compared with **the previous tick's** alert: never against a later observation. `COMMAND_ROWS`, `EVALUATED_NEXT_TICK`, `CRITICAL_PREVIOUS`, `GPWS_PREVIOUS`, `ALERTED`, `CLIMB_REQUEST`, `LEVEL_REQUEST`, `DESCENT_REQUEST`, `NO_CRITICAL_ADVICE`, `NO_PREVIOUS_TICK`, and `FAST_UNCERTAIN` are reported per aircraft.

The applied command reveals **requested climb/descent**, not the physical response of the wing (which is subject to airspeed, control limits and dynamics). This audit does not prove pilot comprehension, that a GPWS message was read before a command, that a climb would have been survivable, or that the model would have avoided a crash. It does not call a request a pilot error automatically. A delayed provider response or the wing's inner-loop envelope remains a possible confounder.

No oracle, true position, scene or collision file is ever read by `Slam450WarningResponseAudit` or by its dependency `Slam450ArchiveObservationReplay`. An **independent test** reads `race_out_events.csv` only *after* completing the aircraft audits, to establish the historical collision tick.

The source archive is **Haiku fixed-wing**, not Sonnet. The original v0.92 accepted GitHub data set is `packages/oorexx_slam450_v0.92/evidence/v092_races/v92D_haiku_wing_seat_45046`.

## Measured late-flight window

- Aircraft A5: the tick 67 radio-altimeter report was 5.8 m and original GPWS said PULL UP. In ticks 68–80, the next applied commands **requested descent 10 times and climb 3 times**, while the previous tick's onboard diagnostic was CRITICAL. The independent event is `CRASHED_SCENE` at tick 81. The warning lead is 14 ticks, *not* a claim that recovery was possible.
- Aircraft A4: ticks 157–169 had 13 next-turn comparisons with UNKNOWN scene clearance and forward requests above 5 m/s, **zero late critical alerts**; the scanner was off and radio altimeter around 19.5 m. An independent `CRASHED_SCENE` event occurs at tick 173. Unknown is not safe; altitude cannot establish lateral scene clearance.
- The archived nearest-scanner-prose is not used to invent missing raw ray azimuths.

## Native qualification

From package root, with ooRexx 5.3.0 and dependencies installed:

```sh
export REXX_PATH="$PWD/src:$ALCHEMY_ROOT/packages/slam450_archive_preflight_replay_v0.1/src:$ALCHEMY_ROOT/packages/slam450_safety_preflight_v0.2/src"
export SLAM450_FIXTURE_DIR="$ALCHEMY_ROOT/packages/slam450_archive_preflight_replay_v0.1/tests/fixtures/v92D_window"
export SLAM450_ARCHIVE_DIR="$ALCHEMY_ROOT/packages/oorexx_slam450_v0.92/evidence/v092_races/v92D_haiku_wing_seat_45046"
rexx tests/test_warning_response450.rex
rexx tests/test_warning_response_stress450.rex
rexx tests/test_warning_response_full450.rex
```

Autobuild `integration.json` fixes these exact estate paths. The tests are independent of LLM API credentials and do not change any existing SLAM450 class. Any extension to live flight must be separately authorised, instrumented and qualified.

For reproducible per-pilot CSV outputs without touching outcomes:

```sh
rexx bin/audit_warning_response450.rex "$SLAM450_ARCHIVE_DIR" /tmp/slam450_response
# Creates _A4_warning_response.csv and _A5_warning_response.csv
```

## Changes from accepted archive replay

This is a new, independent *auditor*, not an edited copy of the flight simulator or a new warning source. In particular, both predecessor packages remain unchanged, and the GPWS command interface and flight dynamics are not altered.

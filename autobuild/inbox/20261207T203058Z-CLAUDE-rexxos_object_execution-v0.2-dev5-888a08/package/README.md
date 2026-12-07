# RexxOS Object Execution v0.2-dev5: dev4 plus dependency homing

- **Architecture:** Tom Dyer.
- **Coding:**
  - Dependency homing (design, `Dependency.cls`, the placement patch, the 73-check qualification, fixture and job): ChatGPT, 5 Dec 2026, review branch `review/rexxos-dependency-homing-20261205` at `06837abac52168677f5d74c309bf6d81b0a2c26c`.
  - Port onto dev4, the capability probe answered inside tasks, the controls: Claude (Opus 5.5), 7 Dec 2026.
  - Everything else is dev4; see `README_dev4.md` for its credits.
- **Written by:** Claude (Opus 5.5).

## What it adds

A job class may say which classes a round needs:

```rexx
::method placementRequirements class
  use strict arg roundName
  if roundName == 'EXTERNAL' then return 'Homeable.cls:Homeable'
  return ''
```

For such a round the manager asks every LIVE runner whether it can load each named class (`CAPABILITY`), and the planner prices only the runners that can (`BLOCKED(dependency)` for the rest). If none can, the job stops with `NO_ELIGIBLE_EXECUTOR`; nothing runs on an incapable node and no spare is promoted for it. Each runner checks again before it runs the task and before it sends the round's message; if the class has gone, it refuses, and the manager stops the round with `DEPENDENCY_REVOKED`. The block's memory stays with its provider; only execution moves. ChatGPT's README (on the review branch) gives the full design and its route to Job-to-Node.

## How it was ported

- `src/Planner.cls` and `src/Runner.cls`: ChatGPT's patch applied unchanged (offsets only).
- `src/Manager.cls`: the patch's two hunks for `round` and `plan` did not apply, because dev4 rewrote both. The same changes were made by hand inside dev4's grant loop: requirements published per round; refusal watched while the round runs; the capability view taken after the profiles and the refreshed view, then the view refreshed again; `dependencyView` unchanged.
- `src/Dependency.cls`: ChatGPT's, plus the estate's `module_version` and `module_lastChanged` constants (a point from the GPU chat's review, REQ-00008177).
- **One addition:** dev4's runners answer only READs inside a running task. A `CAPABILITY` probe is read-only too, so dev5 answers it there as well. Without that, a planning pass after a failover in the middle of a round would wait for the slowest task and could hit the 10 s probe timeout.

## Evidence (ooRexx 5.3.0, built 23 Nov 2026)

| Suite | Result |
|---|---|
| `tests/homing/qualify.rex` (ChatGPT's, unchanged; fixture and job alongside) | **73/73** |
| ChatGPT's proof on its own dev2 base, same build (reproduction, REQ-00008433) | 73/73 |
| Every dev4 suite, run against dev5 | life 41/41 (283 s), tree checkers 24/24 (182 s), root-moves 26/26 (13 s), rules PASS, inbox PASS |

**Controls**, each breaking one thing on a fresh copy of dev5. The suite must fail:

| Break | Result |
|---|---|
| A runner's probe always says available | 53/73 |
| The planner ignores the eligibility table | 53/73 |
| A runner skips its recheck before running | 71/73 |

The same three controls on ChatGPT's own dev2 base gave the same three counts.

**Correction to dev4's README.** It reports the root-moves suite as 29/29. That run was made before I removed three checks that printed "fault timing reached" on runs with no fault, where they could not fail. The shipped test has 26 checks, and 26/26 pass on dev4 and on dev5.

## Run it

```
rexx tests/homing/qualify.rex "$PWD/src" "$PWD/tests/homing" /tmp/new-homing-run
```

Paths must be absolute and free of spaces; the work directory must not exist.

## Limits (ChatGPT's, still true)

- Requirements are simple class-path tokens checked by loading the class. That is not a versioned capability registry or a signed admission lease. Loading on every probe is not acceptable for expensive native models such as `python.cls`; production needs a recorded capability, read without starting the dependency.
- Only trusted fixture packages may be named: `.Package~new` runs package initialisation code.
- One host, filesystem queue. Nothing here crosses machines.

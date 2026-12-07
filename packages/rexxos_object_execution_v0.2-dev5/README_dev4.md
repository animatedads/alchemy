# RexxOS Object Execution v0.2-dev4

- **Architecture:** Tom Dyer.
- **Coding:**
  - v0.1-dev1 (partitioned execution, spare takeover): ChatGPT.
  - v0.2-dev1 and dev2 (interacting objects, plan by memory, leases, the Pulse heartbeat thread, the tree checkers job): Claude (Opus 5.5).
  - v0.2-dev3 (READ-only servicing inside loops, active-round lifecycle, refresh after profiling, the root-moves and interactive checkers jobs, exact root scores, the rules suite): ChatGPT.
  - Checkers engine: Gemini, with fixes by Claude (Opus 5.5) and ChatGPT.
  - This merge, the ooRexx port of dev3's Python harness, the slow-method regression and the grant guard: Claude (Opus 5.5), 7 Dec 2026.
- **Written by:** Claude (Opus 5.5).

## Why this dev4 exists

On 26 Nov a Claude chat announced a dev4 merge (SHA-256 `df105160…`, "Tom holds it"). It never reached git or Tom's Downloads, so for the estate it was never written. This dev4 is rebuilt from what does exist:

| Input | SHA-256 | Source |
|---|---|---|
| `rexxos_object_execution_v0.2-dev2-claude.zip` | `e89dc8ab64e8286eec2b378e73c13f9be4b690126eac53cd151f97bd3037cb46` | Tom's Downloads; matches REQ-00006057 |
| `rexxos_object_execution_v0.2-dev3_review.zip` | `64982357ee9755964192021216ca4dca4592775ba914a9da1c7437321057c709` | Tom's Downloads; matches REQ-00006067 |
| ChatGPT's acceptance list | | REQ-00006095, lane object-execution-review |

## What was merged, against the acceptance list

| Item (REQ-00006095) | Where it is |
|---|---|
| dev2 Pulse heartbeat thread | `src/Runner.cls` class `Pulse`, unchanged |
| dev2 central `LocalFabric~since` | `src/Fabric.cls`; every time difference uses it |
| dev3 READ servicing, no re-entrant task or control dispatch | `Runner~serviceReads` and the in-memory FIFO `inbox`. Inside every application loop only READs are answered, at most every 100 ms; everything else waits in arrival order for the main loop. dev2's full `pump` inside the compute loop is gone, and so is dev3's own `pump` every 2,000 objects, which dispatched tasks inside a task. |
| dev3 activeRound lifecycle | `Manager~round` sets and drops `activeRound`; `declareDead` re-plans only a round whose tasks were granted |
| dev3 refresh of the planner's view after profiles | `Manager~plan` |
| Both checkers workloads | `jobs/checkers_tree.rex` (dev2: split two plies, opening and depth as arguments) and `jobs/checkers_rootmoves.rex` plus `jobs/checkers_play.rex` (dev3) |
| Argument forwarding | `src/local.rex`, `src/submit.rex` (dev2) |
| Deterministic exact root scores, terminal before depth | already in dev3's engine; now also in the tree job: every root move searched with its own full window, a position with no legal move scored before the depth limit |
| Correct frontier for depth 1 | the tree job splits `min(2, depth)` plies; depth <= 0 is a leaf; depth must be a whole number of at least 1 |
| Test orchestration in ooRexx, no Python | `tests/checkers_rootmoves_test.rex` replaces dev3's `tests/checkers/qualify.py`, same scenarios and assertions. No `.py` file in the package. |
| Missing evidence reference | dev3's README named `regression-status.txt`, which was not in its zip. This README states the evidence instead. |
| 5 s healthy method with a spare, no false promotion | `jobs/slow_method.rex`, scenario `slow-method` in `tests/qualify.rex` |
| SIGSTOP fencing, resumed owner cannot commit | scenario `hung` |
| Stale planner promotion regression | scenario `hung`, two new checks (see Limits) |
| All large and checkers suites | below |
| Four-state disposition kept out | `review/round-disposition-design.md` is a proposal only |

**Grant guard (new in dev4).** Immediately before each grant, `Manager~plan` checks leases and the node table. If the chosen node is no longer LIVE, it logs `GRANT_GUARD` and plans the whole round again from a fresh view, at most 10 times. The current assignment is read after the lease check, because a lease check can fence a node and re-plan from inside the loop.

## How to run

```
rexx src/local.rex jobs/life.rex
rexx src/submit.rex /path/fabric jobs/life.rex
rexx src/local.rex jobs/checkers_tree.rex 6,1-5,2 9
rexx src/local.rex jobs/checkers_tree.rex 6,1-5,2 9 SEQUENTIAL
rexx src/local.rex jobs/checkers_rootmoves.rex
rexx src/local.rex jobs/checkers_play.rex
```

Runners, one per node directory, with `source` a symlink to `src`:

```
rexx source/runner.rex Node1 live maxobj=100 /path/fabric mu=A
rexx source/runner.rex Node3 spare maxobj=10200 /path/fabric mu=B
```

Regenerate the dev3 jobs from the shared engine (byte-identical to the shipped files):

```
cat checkers/job-head.rex checkers/Checkers.cls > jobs/checkers_rootmoves.rex
cat checkers/play-head.rex checkers/Checkers.cls > jobs/checkers_play.rex
```

The design of the model itself (plan by memory, fencing, standby) is unchanged from dev2. See `review/` and the sphere `rexxos-object-execution`.

## Evidence (ooRexx 5.3.0, built 23 Nov 2026, Ubuntu 22.04 container, 2 CPUs)

| Suite | dev2 as delivered | dev4 |
|---|---|---|
| `tests/qualify.rex` (life, 10,100 objects: unit, single, locality, capacity, kill, hung; dev4 adds slow-method and two hung checks) | 32/32 | **41/41** (272 s) |
| `tests/checkers_tree_test.rex` (sequential against split; 1 node, 3 nodes, 3 nodes plus a spare with SIGKILL; dev4 adds depths 1 to 5 and the depth-0 refusal) | 18/18 | **24/24** (190 s) |
| `tests/checkers_rootmoves_test.rex` (dev3's single, split, failover, hung, play-split; ported from Python) | | **26/26** (14 s) |
| `tests/checkers/rules.rex` (dev3: rules, exact alpha-beta, the false root tie) | | **PASS** |
| `tests/runner_inbox.rex` (dev3: READ answered, control deferred in FIFO order) | | **PASS**, run as an unprivileged user with a new fabric folder |

**Control.** With `pulse~start` removed, the slow-method scenario fails 1 of 4: Node1 is fenced at 3.0 s, the spare is promoted, and the spare is fenced in turn. That is the cascade found on dev3 (REQ-00006067, finding A), so the test detects it.

The split search agrees with the sequential search at every depth from 1 to 5 from 6,1-5,2. Depth 4 gives 3,4-4,3 eval 5.

**A mistake caught by autobuild.** dev3's inbox test takes a fabric folder as its argument. I first ran it without one; as root in the build container it then wrote to `/inbox.*` and passed. The autobuild host is not root, so it failed there. The test now refuses to run without a new folder, and autobuild gives it one.

## Limits

- **The stale-view checks do not reproduce dev3's bug.** In these topologies the planner prefers the promoted spare even from a stale view, so dev2 also passes the two new `hung` checks (verified: dev2's hung run plans P1 round 2 on Node3). The refresh order and the grant guard are in place, but no test here forces a grant to a fenced node.
- **Local proof only.** The filesystem stands in for the Queue Fabric, the Storage Fabric and the ownership records; liveness uses `/proc`. Nothing here crosses machines. That is grid milestone G5's work.
- While a runner waits for a reply to its own READ or WRITE, it still dispatches every message (as in dev2 and dev3); that is how nodes that read each other avoid deadlock.
- A single method that never returns for more than 60 s still loses its lease: Pulse beats only while the main loop shows progress.
- One state value per object; the manager runs inside the submitter; logging goes through the `RunLog` seam, not oorexx_logging.

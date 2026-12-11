# Scotty Computer v0.1-dev11 — interruption-safe jobs and journalled plans

Architecture: Tom Dyer. Coding: Claude (Opus 5.5). Written by: Claude (Opus 5.5).
Baseline: v0.1-dev10 (`packages/scotty_computer_v0.1-dev10`, GitHub commit b8ec1e6).

## Why

On 11 Dec 2026 a provider-side safety filter stopped Codex twice in the middle of
work, leaving things half done with no record of what had run. dev10 could not
survive that either. Reproduced through the real `Computer` on ooRexx 17d0d8c:
the controller's process group is SIGKILLed while a confirmed job runs. The job,
in its own POSIX session since dev10, **keeps running, finishes unobserved, and
no run record is ever written**. No Computer command could then say what had
happened. The same applies to a controller ended by SIGTERM or SIGHUP: Python's
default handlers exit without the dev10 cleanup.

## 1. A job run survives its controller being killed

- **Write-ahead in-flight record.** Before anything is launched, the run gets
  `jobs/inflight/RUN_ID.json` (schema `scotty.computer.job-inflight/1`):
  definition hash, authority, receipt paths, controller PID, and after launch the
  child PID, process group and kernel start time. It is replaced atomically and
  durably (temp file, fsync, rename, directory fsync).
- **The lock is the heartbeat.** The controller holds an exclusive `flock` on
  `inflight/RUN_ID.lock` for the whole run. The kernel drops it when the process
  dies, SIGKILL included, so "controller alive" is a fact, not a PID guess.
- **Told to stop → stop and record.** SIGTERM, SIGHUP and SIGINT during a run end
  the job's process group, write a final record with status **INTERRUPTED**
  (`child_rc = 128 + signal`), then exit 5. Further stop signals are ignored while
  that record is written. Output to a vanished reader can no longer stop the
  record being written (`BrokenPipeError` swallowed for evidence lines).
- **Killed outright → ORPHANED.** A SIGKILLed controller leaves the open record.
  `Computer job status RUN_ID` and `Computer job orphans` report **ORPHANED** and
  whether the child group is ALIVE, GONE or UNVERIFIED (PID reuse is checked
  against the recorded kernel start time; a controller killed between fork and
  recording the PID is reported UNVERIFIED, never GONE).
- **`job stop RUN_ID`** (preview, then a one-use `Computer confirm`) takes over an
  orphan: SIGTERM to its group, SIGKILL after 5 s, then a final record with status
  **ABANDONED**, `child_rc=-1`, `child_rc_known=false`. It refuses while the
  run's controller is alive, because that controller owns the run.
- The execution preview now prints `RUN_ID=` before confirmation, so an agent
  killed after confirming still knows which run to ask about.
- Final run records accept the two new statuses. `job explain` never presents
  INTERRUPTED or ABANDONED as success.

## 2. Journalled plans: `job plan`

A plan is an immutable list of 1–16 steps. Each step names a **registered job**
and either a **registered undo job** or `noundo`; nothing is implicit.

```
Computer 'job plan draft rxsock step build-rxsock undo clean-rxsock step stress-rxsock noundo'
Computer confirm TOKEN                       # registers; runs nothing
Computer job plan run rxsock                 # preview: every step's exact command
Computer confirm TOKEN                       # runs; stops at the first failure
Computer job plan status PLAN_RUN_ID         # works after the controller was killed
Computer job plan resume PLAN_RUN_ID         # preview, then confirm
Computer job plan rollback PLAN_RUN_ID       # preview, then confirm
```

- **No new authority.** Every command a plan can run was attested when its job
  was registered. The plan binds each job's definition SHA-256; a re-registered
  job blocks the plan. Each step's executable/pin authority is rechecked
  immediately before that step launches (the dev9 rule, unchanged).
- **Write-ahead journal** `plans/PLAN_RUN_ID.json`: each step is marked RUNNING,
  with its run id, before it starts. The controller holds `plans/PLAN_RUN_ID.lock`
  throughout.
- **Reconciliation.** `status`, `resume` and `rollback` reconcile a dead
  controller's journal with the job layer: a step whose run has a final record
  takes its state from it; a step whose run is still open blocks everything until
  it is closed with `job stop`; a step marked RUNNING with no run record at all is
  NOT_STARTED (nothing ran).
- **Resume** re-runs from the first step that is not DONE. If that step was
  attempted before, the preview says so: Computer cannot know what a partial
  attempt changed. Resume is refused after a rollback has started.
- **Rollback** runs the undo jobs of every attempted step (DONE, FAILED,
  EXCEPTION, INTERRUPTED, ABANDONED), newest first, and stops at the first
  failure. A failed or interrupted step is undone too, because it may have
  changed something. `noundo` steps are listed as skipped. A rollback can be
  continued after its own interruption.
- Exit 6 from a step (registered exception raised) stops the plan as EXCEPTION.
- Plan runs refuse `COMPUTER_DRY_RUN=1`: a dry run would journal unexecuted
  steps as DONE.
- The pending-confirmation record limit rises from 16 KiB to 256 KiB, because a
  16-step plan preview carries every step's definition and authority.

## Boundaries (unchanged in kind)

- Termination covers the local process group only. A remote command started
  over SSH, or a descendant that detached into another session, is not stopped
  by `job stop` or by an interruption.
- Undo jobs are ordinary registered jobs. Computer cannot prove an undo is
  correct or idempotent; their authors must make them so.
- Confirmation tokens still do not prove human identity.
- No `.cls` changed. `vendor/` (IntentionService v0.1-dev11) is byte-for-byte
  as in dev10. All new grammar routes through the existing `JOB ` intention.

## Qualification

See `docs/QUALIFICATION.txt` (dev11 section).

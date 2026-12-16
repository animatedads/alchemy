# Scotty Computer v0.1-dev12: the preauthorised policy

Architecture and policy decisions: Tom Dyer. Coding: Claude (Opus 5.5), lane alchemytest. Written by: Claude (Opus 5.5).
Baseline: v0.1-dev11 (`packages/scotty_computer_v0.1-dev11`). Specification: the approved policy, REQ-00012119
(copy in `docs/PREAUTHORISED_POLICY.md`). vendor/ and every .cls file are byte-for-byte unchanged from dev11.

## Why

Tom decided on 16 Dec 2026 that a test job he has registered once may run unattended, so test runs (ALCHEMYTEST)
stop depending on a chat's quota. dev11 had only `repeat-readonly`, which is limited to five fixed diagnostics, so
no real test job could run without a per-run token. The grid emulator's KVM test (umikvm) was the first real job
to hit this: `job policy umikvm preauthorised` gave rc 2 (REQ-00012129).

## What is new

- `Computer job policy NAME preauthorised [--expires YYYY-MM-DD]`. The preview shows the full binding and every
  eligibility check (target, timeout, executable, privilege, inline-shell, cwd, script-pin) as PASS or FAIL, plus
  warnings. Any FAIL refuses with `GRANT_REFUSED` and exit 4, and no token is issued. Otherwise one
  `Computer confirm` records the grant, with `grant=grant-…`.
- A grant binds the definition sha256, the authority (executable path and hash, or for a node the sshnode.sh path
  and hash plus the SSH config), every pinned file, every pinned tree and the exceptions sha256. `job run NAME` then
  runs with no token (`JOB_POLICY_RUN … policy=preauthorised grant=…`). Any change refuses the run with exit 4
  and `POLICY_BINDING_CHANGED part=…`, naming the parts: definition, executable, sshnode.sh, pinned files, pinned
  trees, ssh config, exceptions, or expired DATE.
- `--pin-tree DIR` (T2). A repeatable, local, absolute folder. One sha256 covers every relative path, kind,
  executable bit and byte; symlinks are recorded by their text and never followed. Adding, removing, renaming or
  changing anything refuses the next run. A script inside a pinned tree satisfies script-pin. A definition without
  `--pin-tree` has no `pin_trees` key, so every dev11 definition and its sha256 are unchanged.
- One run per granted job at a time (T5). A second `job run` while one is in flight gives
  `JOB_ALREADY_RUNNING name=… run_id=…`. This is a flock that dies with the controller.
- `COMPUTER_CALLER`. It is printed as `CALLER=…` and stored in the in-flight record and the receipt with the grant
  id. It is for audit only and grants nothing. Receipts say `policy: preauthorised`, `preauthorised-plan`,
  `repeat-readonly` or `confirmed-per-run`.
- `job policy NAME manual` revokes at once with no preview (T4), printing `revoked=MODE grant=…`. Revocation only
  removes authority. This is the one dev11 behaviour that changes: `tests/test_dev6.py` now expects rc 0 there,
  with a comment citing T4.
- `job policy list`: every job's mode; for grants, the grant id, approved_at, user, expiry, a binding fingerprint
  and `state=VALID` or `state=BINDING_CHANGED(parts)`; then the plan grants.
- `job plan policy NAME preauthorised|manual`. A plan grant is refused unless every step and undo job holds a valid
  preauthorised grant. With it, `job plan run NAME` runs at once (`PLAN_POLICY_RUN`), and each step re-checks its
  own grant and holds the one-run lock. `job plan resume` and `job plan rollback` keep their previews and
  confirmations.
- An append-only `policy-journal.jsonl` (mode 0600) beside the state, with one line per grant or revocation: time,
  user, action, job or plan, grant id.
- `job help` and `job plan help` list the new grammar. ALCHEMYTEST checks the help's REUSE line for `preauthorised`
  before it drafts anything.

## Limits, stated plainly

- T1 sets a 3600 s ceiling for granted jobs, but the dev11 draft limit is still 1800 s (`MAX_SECONDS`), so the
  effective ceiling is 1800 s. Raising the draft limit is Tom's call; it is one constant.
- A remote job's script bytes are not pinned (D2). The node, sshnode.sh and SSH config are bound, and the grant
  preview warns `REMOTE_SCRIPT_UNPINNED`.
- Computer does not sandbox writes. A job that writes inside its own pinned tree invalidates its grant on the next
  run, by design, so jobs write under their `--cwd`.
- Logging through oorexx_logging is still on Computer's next list.

## Qualification (Claude workspace, ooRexx built from the GitHub mirror head)

`bash tools/qualify.sh`: 122 Python tests OK (dev11's 98, with the dev6 assertion changed for T4, plus 24 in
`tests/test_dev12.py`, one class per acceptance test) and 8 native suites PASS, including the new
`tests/test_oorexx_dev12.sh` (grant, unattended run with caller, pinned-tree change refused, policy list, revoke,
plan grammar) through the real ooRexx front. pyflakes is clean apart from unused imports.

## Install beside dev11

`tools/install.sh` refuses to overwrite. dev12 reads dev11's state and receipts as they are (same XDG folder), so
install it, then point the `Computer` wrapper at it. The README's install section gives the two lines.

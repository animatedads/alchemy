# Computer operating contract for Claude Code

Prefer the local **Computer** ooRexx intention entry point for supported file, GitHub, job and diagnostic operations. `Computer help` and `Computer discover` establish the current available commands. See `AGENTS.md` for full syntax, `docs/EXECUTABLE_JOB_INTENTIONS.md` for job governance and `docs/JOB_EXCEPTIONS.md` for run-scoped exceptions.

## Command structure and authorisation

- `job draft` **only previews**. Show the exact executable, all argv elements and option positions, target, working directory, timeout, authorisation and possible effects. Ask the user before `job approve`.
- `job approve` checks the exact argv from review and issues a different activation token. Ask again before `Computer confirm ACTIVATION_TOKEN`; activation only registers, it does not run.
- `job run NAME` previews individual execution. Ask before `Computer confirm EXECUTION_TOKEN`; only use `repeat-readonly` for the approved diagnostic allowlist.
- Exception registration is a versioned, separate change: show exact exception type, directory, threshold, time/stream and effect; confirm before activation. Exceptions are sampled **only during the job** and are **report-only**.
- Never claim that a confirmation token is proof of human identity. The supplied `.claude/settings.json` PreToolUse hook requests permission for protected Computer commands, and is only effective when Claude Code loads these project settings. It is not an OS-level sandbox or a universal protection against other tools, indirect invocations or configuration tampering.
- Never silently adjust command order or repair the request. Do not bypass failed or blocked Computer authority with raw privileged commands.

## Result and exception evidence

- `Computer 'job result RUN_ID'`, `job stdout RUN_ID`, `job stderr RUN_ID`, `job explain RUN_ID`, `job history NAME` inspect output without new executable jobs.
- `job exceptions NAME` lists registered run-time rules. `JOB_OUTCOME=EXCEPTION_REPORTED` and exit **6** mean exceptions were observed or observation was unavailable; check `child_rc` separately. Job exit **0** does not imply exception-free execution.
- Runaway workspace size uses **apparent regular-file bytes**, not free disk capacity or block allocation. `10 meg` is **10,000,000 bytes**, trigger strictly when observed bytes **exceed** this amount. Samples may miss very brief spikes. No background watcher persists.
- A remote `runaway_space` rule is deliberately refused until a remote-side observer exists. Do not measure the controller's `/tmp` and call it remote node usage.
- A child timeout stops a job as already specified by its job timeout; an exception `runtime_overrun` is **report-only** and does not itself kill the job.

## Tooling and verification

- Respect named machine-local search scopes, never scan arbitrary paths as fallback. Prefer `--json` where supported.
- Preserve SSH host aliases, existing Git remotes and `sshnode.sh` authority. No invented key paths or cloud overrides.
- Run `bash tools/qualify.sh` after changing code, update associated tests and compare checksums. A dry-run or simulated SSH test is not live evidence.
- Never place secrets in job argv, receipts, debug output or exception needles. Read and review the generated command preview before approval.

## Dev10 process lifetime

Jobs execute in a fresh POSIX session. On a job timeout the local process
group is sent SIGKILL (where supported); the run record reports the actual
termination attempt. Registered exceptions remain report-only. Do not claim
that remote processes or explicitly detached descendants were terminated.
Inspect `TERMINATION_ATTEMPT=` and the run receipt for timeout evidence.

## Dev11: interrupted runs and journalled plans

- After `job run NAME`, note the printed `RUN_ID=` **before** confirming. If you are stopped, or lose the session, the next agent runs `Computer job status RUN_ID` or `Computer job orphans` first. Never assume an unrecorded run succeeded or failed.
- **ORPHANED** means the Computer controller died before recording; the outcome is unknown. Use `Computer job stop RUN_ID` (preview, then a real operator confirmation). It ends the orphan's local process group and records ABANDONED. It refuses while the controller lives.
- For multi-step work, register each step and its undo as jobs, then a plan: `Computer 'job plan draft NAME step JOB undo UNDO_JOB step JOB2 noundo'`. Every step must say `undo JOB` or `noundo`.
- `Computer job plan run NAME` previews every step command; confirm once to run. It stops at the first failure. Then show the operator `Computer job plan status PLAN_RUN_ID` and ask: `resume` (re-run from the first unfinished step) or `rollback` (undo attempted steps, newest first). Both are previewed and confirmed separately.
- An open (ORPHANED) step blocks resume and rollback until it is closed with `job stop`. Do not work around this with raw shell commands; that recreates the unrecorded state this release removes.

## Dev12: preauthorised jobs

A job that `Computer job policy list` shows as `mode=preauthorised ... state=VALID` is run with `Computer job run NAME`. There is no token, and no operator question for each run. Tom granted it once. `BINDING_CHANGED` or `EXPIRED` refuses the run: report it, never work round it. Manual jobs keep their per-run confirmation. See `AGENTS.md` (Dev12).

## Dev13: mail

`Computer check my mailbox`, `show request REQ-n`, `reply to REQ-n with file /abs/file [subject "S"]`,
`send mail to PRINCIPAL in lane LANE subject "S" with file /abs/file`, `mark request REQ-n read`, `mailbox whoami`.
These send under the principal set in mailbox.conf, and the server's record of the sender is checked: an
`IDENTITY MISMATCH` means stop and tell Tom.

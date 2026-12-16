# Policy: unattended test runs through Scotty Computer ("preauthorised")

Status: APPROVED by Tom Dyer, 16 December 2026 11:32, with decisions T1 to T5 as proposed. In force once Computer
dev12 implements it and its acceptance tests pass.
Architecture and decisions: Tom Dyer. Policy drafted by: Claude (Opus 5.5), lane alchemytest, 16 December 2026.
To be implemented by: the Scotty Computer owner (lane computer-interrupt-recovery), as Computer dev12.
Supersedes the request text of REQ-00012093 and REQ-00012097.

## 1. Purpose and authority

Test runs must not depend on a chat's quota. On 16 December 2026 a ChatGPT/Codex chat used its whole quota in 30 minutes.
Tom's decisions of 16 December 2026 are the authority for this policy:

- D1. A job Tom has registered once counts as pre-authorised. Anything new needs signed approval (Qualification
  Execution Broker), which is outside this policy.
- D2. A local run and a run over the sshnode route are the same. The node is only the test's location, not
  network activity needing separate treatment.
- D3. ALCHEMYTEST answers every message with a full report. Under this policy, a refused run is a reported run.

The policy adds one execution mode to Scotty Computer, `preauthorised`. It does not change how jobs are registered,
and it takes nothing away from `manual` or `repeat-readonly`.

## 2. Terms

- **Job**: a Computer job registered through the existing flow (draft, approve the exact argv, confirm).
- **Grant**: Tom's one-time approval that a job may run without a per-run confirmation. It is recorded in
  Computer's policy table with a grant id.
- **Binding**: everything the grant was given for (section 4). If any part of it changes, the grant stops
  working.
- **Caller**: whatever asks Computer to run the job (ALCHEMYTEST, or Tom at a terminal). A caller holds no
  authority. Computer decides.

## 3. Eligibility: all must hold, or the grant is refused with the reason

1. The job is registered, and its definition sha256 is current.
2. Target: `local`, or `remote` on an ED209 node through the authoritative `sshnode.sh` that Computer already
   binds (D2).
3. A timeout is set and is no more than `preauthorised_max_timeout`. Default 3600 seconds (T1).
4. argv[0] is resolved and hashed by Computer, as now.
5. No privilege change anywhere in argv: no `sudo`, `su`, `doas`, `pkexec`, `runuser`, `setpriv`.
6. No inline shell. The shell's `-c` form (or `bash -lc` and the like) is refused, because Computer cannot pin
   text that is not a file. A shell or interpreter (`sh`, `bash`, `rexx`, `python3`) is allowed only when its
   script is a file argument.
7. Local target: the working folder is set, and the script argument is pinned: a pinned file (`--pin-file`), or
   inside a pinned tree (`--pin-tree DIR`, T2).
8. Remote target: Computer binds the node name and the `sshnode.sh` hash. A remote script cannot be pinned
   today. The grant preview says so, as Computer's warnings already do, and that alone does not block the grant
   (D2).

## 4. What a grant binds

- definition sha256 (target, node, argv, cwd, timeout, pin list)
- authority record: executable path and sha256; for a remote job, the node and `sshnode.sh` sha256
- the sha256 of every pinned file
- the exceptions sha256 (the job's run-scoped exception rules)
- grant id, approved_at, and the approving local user

Before every run, Computer checks the whole binding again. Any difference refuses the run with exit 4,
`POLICY_BINDING_CHANGED`, naming the part that changed. The grant stays on record but cannot be used until Tom
grants again.

## 5. Granting

    Computer job policy NAME preauthorised

The preview shows the full binding, every eligibility check with its result, and any warnings. Then:

    Computer confirm TOKEN

This records `JOB_POLICY_APPLIED name=NAME mode=preauthorised grant=GRANT_ID`. One confirmation is the whole grant
(D1). A grant has no expiry unless Tom adds one (decision T3 below).

ALCHEMYTEST's operator tool (`bin/register.rex`) drives this flow for Tom, showing every preview, and never on
its own initiative.

## 6. Running

    Computer job run NAME

Under a valid grant, the job runs at once with no per-run token. Output, in the same form as the repeat-readonly path:

    JOB_POLICY_RUN name=NAME policy=preauthorised grant=GRANT_ID definition_sha256=...
    JOB_EXECUTE name=NAME run_id=...
    RESULT status=... rc=... elapsed_seconds=...

The receipt records `policy: preauthorised`, the grant id, and the caller label from `COMPUTER_CALLER` (for
example `ALCHEMYTEST REQ-00012103`), so every unattended run traces back to the order that caused it. The caller
label is for audit only. It grants nothing.

Lifecycle (in flight, INTERRUPTED, ORPHANED, ABANDONED) and run-scoped exceptions are exactly as dev11.

**One run per job at a time (T5).** While a granted job has a run in flight, a second `job run NAME` is refused with
`JOB_ALREADY_RUNNING run_id=...`. Two orders for the same job then cannot overlap on its working folder.

Without a valid grant, `job run NAME` behaves as now: a preview and a per-run token. ALCHEMYTEST treats that
answer as "not pre-authorised" and never confirms it.

## 7. Revoking

    Computer job policy NAME manual

Revoking takes effect at once. Moving to `manual` (T4) needs no confirmation, because it only
removes authority; it is journalled with the user and time. `job revoke NAME` removes the job and its grant, as
now. A run already in flight finishes; the next one is refused.

## 8. Plans

    Computer job plan policy NAME preauthorised

A plan grant is valid only while the plan's sha256 is unchanged and every step job and every undo job holds a
valid `preauthorised` grant. Under it, `job plan run NAME` runs with no per-run confirmation. `job plan resume` and
`job plan rollback` keep their previews and confirmations. Interrupted work is Tom's decision, not a caller's.

## 9. Audit

- `Computer job policy list` shows every grant: job, mode, grant id, approved_at, user, binding sha256, and
  valid or `BINDING_CHANGED`.
- The policy table changes only through journalled grants and revocations (append-only journal beside it).
- `job show NAME` prints `EXECUTION_POLICY` with the grant id, as now plus the id.
- Computer's logging moves to oorexx_logging (already on its next list); grants, refusals and unattended runs are
  logged there.

## 10. ALCHEMYTEST's side (already built, v0.1r1)

- Second key: a job runs only if it is also in `etc/test.catalogue`.
- Its rules of engagement refuse any job whose Computer policy is not in `run_policies`, before Computer is
  asked to run.
- It never answers a Computer confirmation token. A preview means nothing ran, and the report says so.
- It sets `COMPUTER_CALLER` to `ALCHEMYTEST <request id>` (one line to add when dev12 lands).

## 11. Risks, and what this policy does about them

| Risk | Effect | Mitigation |
|---|---|---|
| A caller is compromised (a chat, the mailbox, ALCHEMYTEST) | It can run granted jobs, exactly as bound, and nothing else | Grants bind exact argv, executable and pins; one run per job; caller label in every receipt; revocation is instant |
| A pinned script imports an unpinned module | The behaviour can change without a binding change | Known Computer limit (transitive pins). T2: `--pin-tree DIR`, a sha256 over a package folder, so a test suite's whole tree is bound |
| Remote script not pinned (D2) | Node-side changes are not detected | Node and `sshnode.sh` are bound; the preview warns; Virtual PC and node images are the longer-term check |
| A test writes outside its folder | Workstation state changes | Computer does not sandbox writes. Tests run in package copies (as run_tests.sh does); an optional `runaway_space` exception rule reports growth |
| A long or hung test | ALCHEMYTEST's inbox is held | Bounded timeout (eligibility 3) and Computer's process-group kill on timeout |
| A grant is forgotten and outlives its purpose | Stale authority | `job policy list`; optional expiry (T3) |

## 12. Tom's decisions (approved 16 December 2026)

- **T1.** Ceiling for a preauthorised job's timeout: 3600 s.
- **T2.** Add `--pin-tree DIR` (sha256 over a folder) so a whole test package is bound. A pinned tree counts as
  the script pin in eligibility 7, and is bound like any pin (section 4).
- **T3.** Grant expiry: none by default (D1), with an optional `--expires DATE` on the grant.
- **T4.** Revoking to `manual` with no confirmation (it only removes authority).
- **T5.** One run per job at a time, as in section 6.

## 13. Acceptance tests for Computer dev12

1. A `preauthorised` grant is refused for each eligibility breach in section 3, with the reason.
2. A grant, then `job run`, runs with no token; the receipt carries policy, grant id and caller label.
3. Each binding change (argv, executable hash, pin hash, cwd, timeout, exceptions, sshnode hash) refuses the next
   run with `POLICY_BINDING_CHANGED`, naming the part.
4. A second `job run` while one is in flight gives `JOB_ALREADY_RUNNING`.
5. `job policy NAME manual` revokes at once; the next run previews.
6. A plan grant is refused while any step or undo job lacks a grant; with all granted, `job plan run` runs with
   no token; resume and rollback still preview.
7. A remote job gets a grant with the unpinned-remote-script warning; a binding change of `sshnode.sh` refuses
   the run.
8. `job policy list` shows grants, and their binding state.
9. All dev11 tests still pass; `repeat-readonly` and `manual` are unchanged.
10. `--pin-tree DIR` binds a folder: changing, adding or removing any file in it refuses the next run with
    `POLICY_BINDING_CHANGED` naming the tree (T2).
11. ALCHEMYTEST's suite, run against dev12 with a `preauthorised` `sh run_tests.sh` job, PASSES, and a run with
    the script edited after the grant is REFUSED with the binding change named.

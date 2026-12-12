# newshell_llm v0.1-dev14: NewShell plans that survive an MI kill

- **Architecture:** Tom Dyer, 12 Dec 2026 (NewShell on an MI; plan item 4 approved: "continue").
- **Coding:** Claude (Opus 5.5).
- **Written by:** Claude (Opus 5.5).

A plan made inside one MI dies with that MI. `NshPlanService` (`src/ShellPlanService.cls`) runs NewShell plans as a resident grid service instead: one live and one backup in two lawful sites, every request journalled to the backup, and every stored object at two sites before its result is journalled. That is the RexxOS service contract, which the grid emulator implements (dev9, dev10).

The class is an ordinary service class: state as a string, effects(request), handle(request, world). It has no checkpoint, replication, retry or failover code. Each step is its own request, so a takeover loses no finished step and runs no finished step twice.

```
define NAME KIND: code ;; KIND: code ;; ...   every step checked now (ProposalCheck); KIND is SAFE or ONCE
step NAME K                                   runs step K only when step K-1 is done
status NAME                                   done/total
resolve NAME K done                           an operator says an UNCERTAIN step did happen
```

- **A step's code:** one line of ooRexx, run as principal `plan` under the security manager with a deny-all policy. It sees two objects:
  - `store`: read and write the service's durable objects;
  - `notify`: `notify~tell(to, text)`, an effect on the outside world. Not `send`: ProposalCheck refuses `~send`.
- **SAFE** steps only use the store, so they may run again after a takeover.
- **ONCE** steps act outside. The grid journals their intent first, and a takeover between intent and result answers them UNCERTAIN; they are never run twice.
- **A SAFE step that calls notify** comes back FAILED: the grid refuses an undeclared effect before it happens.
- **After an UNCERTAIN step** the plan is HELD. The next step is refused until an operator resolves it, or sends the step again under a new request id.
- **Driving:** whoever sends the requests drives the plan (a scenario's client, or an attached console with CALL and WAIT). A driver that dies can be started again: steps already done answer "done earlier".

**Tests.** `test_plan_service.rex` checks the service against a fake world, 27 checks:
- define, repeated define, refusals;
- the effects split between SAFE and ONCE;
- steps out of order are HELD; a step already done is not run again;
- an UNCERTAIN step, then its resolution;
- a ONCE step acts outside once; a SAFE step that tells is FAILED;
- the state round trip to a backup.

The failover itself is tested in rexxos_grid_emulator v0.1-dev19 (`nshplan.scn`). All suites pass.

# newshell_llm v0.1-dev13: NewShell as a service inside an MI, and no oorexx_process on an MI

- **Architecture:** Tom Dyer, 12 Dec 2026 (NewShell used on an MI; the console is not on the machine). Plan item 2.
- **Coding:** Claude (Opus 5.5), 12 Dec 2026.
- **Written by:** Claude (Opus 5.5).

**MiShell** (`src/ShellMiService.cls`). The runtime of an MI keeps one MiShell and passes it every request that reaches the MI over the grid. A request is a principal plus a proposal (ooRexx code). This is nsh-agent without a process per request.

```
sh = .MiShell~new(runtime, policyFile, stateDir)
a = sh~answer('sysop', 'return mi~services')
a['state']  RAN | REJECTED (ProposalCheck problems) | REFUSED (the policy) | FAILED (the code raised)
a['text']   the result as a table, the problems, or the reason
a['jobs']   names of the jobs the proposal submitted
```

- **Objects a proposal sees:** `mi`, `fs` (the MI's root) and `jobs` (the principal's JobBoard).
- **Policy per MI:** the proposal and every step of its plans are decided by the MI's own policy file, not the process's. Several MIs share a process in the emulator's threads mode.
  - `Proposal~run(policy)` takes the policy.
  - A plan uses its owner's `policy` (`Agent~usePolicy`); before this, plan steps always used the process's current policy.
- **Agent per principal:** each principal keeps one agent for the MI's life, so its jobs carry over from one request to the next. Its JobStore is under stateDir.
- **Principal names:** a principal outside `[A-Za-z0-9_-]` is refused.
- **Logging:** each answer is logged through oorexx_logging as `MISHELL principal state`.

**No oorexx_process on an MI.**
- No NewShell file requires `Process.cls` any more. `ShellPlatform` loads it the first time a host needs it, and `~spec(argv)` replaces `.ProcessSpec~new(argv)`.
- On an MI, `~spec` returns a placeholder that holds the argv, and `~run` refuses with the program's name. So NewShell loads on an MI kit without the native process library.
- `run_tests.sh` runs every MI test with oorexx_process off REXX_PATH and LD_LIBRARY_PATH.

**Tests (all pass, 57 s).**
- `test_mi_service.rex`, 15 checks:
  - RAN, with table and string answers.
  - REJECTED for a dot name, for `address`, and for a method no object has.
  - REFUSED when a user creates a file (no file is made).
  - RAN when sysop creates on MN1, while the same request on MN2 is REFUSED by MN2's policy.
  - FAILED on a division by zero; a bad principal name is refused.
  - A submitted plan runs under the MI's policy, and a later request sees it PASSED.
  - No program is started.
- Host suites unchanged and passing (programs run through the lazy load).

# newshell_llm v0.1-dev12: NewShell on an MI

- **Architecture:** Tom Dyer, 12 Dec 2026: "work on newshell to improve the way that newshell operates, so we can use newshell on mi effectively".
- **Coding:** Claude (Opus 5.5), 12 Dec 2026. Native providers (statvfs, process handles): ChatGPT, newshell_native_providers; used, not changed.
- **Written by:** Claude (Opus 5.5).

An MI is stripped Linux with ooRexx and no shell or programs. Up to dev11 NewShell was a host console: Services, Firewall, Storage, SystemPackager and plan steps worked by starting ip, nft, systemctl, df, rpm. dev12 gives NewShell an MI profile.

**One gate to programs.** `src/ShellPlatform.cls`. Every program NewShell starts goes through `.ShellPlatform~run(spec, purpose)`; `run_tests.sh` fails if `ProcessRunner~new` appears anywhere else. The profile is, in order: `~useProfile`, `NEWSHELL_PROFILE` (HOST or MI), MI when there is no `/bin/sh` and no `/usr/bin/sh`, else HOST. On an MI:
- `~which(name)` answers `''`, so readers that have a `/proc` path take it without trying.
- `~run` refuses with `MI profile: NewShell starts no programs here (wanted NAME for PURPOSE)`, logs `MI REFUSED program ...` through oorexx_logging, and counts it.
- That holds even when `NEWSHELL_<PROGRAM>` names a program outright.

**Readers without programs.**
- Storage: `mounts` and `free(path)` read `/proc/self/mountinfo` (pseudo file systems left out, `\040` decoded) and size each mount by statvfs through the native providers. `usedMb` is `sizeMb - freeMb` (`f_bavail`), so it can differ from df by the reserved blocks.
- Network: addresses, routes and listening sockets already had `/proc` readers; the firewall answers `MI profile: an MI has no firewall program; its fence is kept by its MU`.
- SystemPackager and Services (systemd) are refused with the reason.

**The Mi object.** `src/ShellMi.cls`. `mi = .Mi~new` gives `name mu incarnation zone profile kernel uptimeSeconds`, and `mi~computer`, `mi~net`, `mi~storage`, `mi~files` (the MI's root) and `mi~services`.
- Names come from the MI runtime in `.local['NEWSHELL.MI.RUNTIME']` (the RexxOS MI, or the grid emulator's MI). It answers `context` (mi, mu, incarnation, location, zone, service, root) and `services` (name, role, state, epoch).
- `mi~context` is a copy, so a job cannot rename its MI.
- Without a runtime the names fall back to the hostname, and `mi~services` says why it is empty.
- The agent config takes `provide mi Mi`. `relatedSamples` lets a proposal reach services, mounts and processes.

**Tests (all pass, 54 s; native providers dev18 and dev10).**
- `test_mi.rex` runs with `PATH=/nonexistent NEWSHELL_PROFILE=MI` and starts no programs itself. It checks:
  - the objects;
  - a mountinfo fixture (a space, and a dash in a mount point);
  - the refusals;
  - `.ShellPlatform~spawned = 0`.
- `test_mi_agent.sh` runs `nsh-agent` the same way, with `principal grid-peer` and an MI policy. Reading proposals pass. A plan step that would start `./x.sh` FAILs with the MI reason, which is also in the log. A `fs~create` the policy denies is REFUSED and makes no file.
- A fault found and fixed while testing: parsing mountinfo on `'-'` split at a dash inside a mount point (`/opt/claude-code`); the separator is `' - '`.

Next (NewShell on MI plan, items 2-4): NewShell as an MI service in the grid emulator (proposals over the grid, Security Manager per principal), the console off the machine over the dev17 attach, and plans that survive an MI kill.

# newshell_llm v0.1-dev11: an MU's job store through XtpGrid (G5.3)

- **Architecture:** Tom Dyer. Rule R11: MU to MI is Level 2. G5.3 approved by Tom, 8 Dec 2026 ("continue", 23:02).
- **Coding:** Claude (Opus 5.5), 8 Dec 2026.
- **Written by:** Claude (Opus 5.5).

In G5.3 an MU's MIs pull jobs from it over Level 2 (machine install candidate3-g5, changes J1-J9). The MU keeps its jobs in `GRID_ROOT/jobs` (`pending`, `leased`, `done`, `failed`, `late`), root only.

- `XtpGrid~jobs(mu)`: a Directory of counts `PENDING LEASED DONE FAILED LATE`, and `READABLE` (`.false` for a user who cannot read the store; the counts are then 0).
- `XtpGrid~job(mu, id)`: an `XtpJob` row (`id state node rc timedOut attempt receipt`) read from the store's record files. `receipt` is the Queue Fabric transfer id of the result. An id that is not `[A-Za-z0-9-]`, at most 64 characters, is refused.

Both are read-only. `test_dev8.rex` gains seven checks on job records from the ED209T rehearsal of 8 Dec 2026 (`tests/fixtures/dev8/grid/MU-ED209T/jobs`; one leased record is made up). All suites pass.

# newshell_llm v0.1-dev10: MI-to-MI links count towards an MI's health

- **Architecture:** Tom Dyer. Standing rule R11 (8 Dec 2026): "running mi to mi is a level 2 operation".
- **Coding:** Claude (Opus 5.5), 8 Dec 2026.
- **Written by:** Claude (Opus 5.5).

`XtpGrid~links(mi)` reads the MI's own mesh probe: the last `GRID NODE LINKS source=MI up=U total=T` line of its running instance, given as `U/T`. `XtpMi` gains `links` and `linksUp`. An MI is `healthy` only when every peer it probes is up. An MI that has not probed yet, or has no peers, still passes.

This makes fix F4 checkable: in the MI rehearsal of 7 Dec, MN1 to MN2 was down (0/1), and with F4 both directions are up (1/1). `test_dev8.rex` gains three checks, and one earlier check now expects the journal from before F4 to count as unhealthy. All suites pass.

# newshell_llm v0.1-dev9: an MI's journal is read for its running instance only

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), 8 Dec 2026.
- **Written by:** Claude (Opus 5.5).

**The fault (G5.1e on ED209M):** both MIs logged nine HEARTBEAT-ACKs each, but `XtpGrid~heartbeatAcks` counted 0. It read the whole unit journal. After the forwarder had restarted the MIs 536 times, that journal was more than oorexx_process's 1 MB output cap. The cap keeps the oldest lines, so the newest acks were cut off.

**The fix:** `XtpGrid~miJournal(mi)` reads only the running instance, using its systemd `InvocationID` (`journalctl _SYSTEMD_INVOCATION_ID=...`). Without an ID it reads the last 2000 lines of the unit. A read that is cut off or times out now raises an error instead of answering 0. `heartbeatAcks` and `cryptoProvider` both use it.

**Tests:** `test_dev8.rex` gains three checks:
- acks are counted for the running instance only (2);
- the crypto provider is read from the running instance;
- a journal past the cap raises an error.

All earlier suites pass.

# newshell_llm v0.1-dev8: packages, storage and the grid's XTP layer as shell objects

Architecture: Tom Dyer (8 December 2026): "systempackager~installed('bash')", free space, and XTP through Network, all in NewShell. Coding: Claude (Opus 5.5). Written by: Claude (Opus 5.5).

New file `src/ShellSystem.cls`. Programs run through oorexx_process (argv only, timeout). Every name passed to a program is checked against a strict pattern first. Protected calls are logged through oorexx_logging (NewshellLog).

```
pkg = .SystemPackager~new            -- or mu~packages
pkg~installed('bash')                1 or 0 (rpm -q / dpkg-query)
pkg~version('bash')                  '' when absent
pkg~check('qemu-kvm gcc make')~~table
pkg~install('qemu-kvm')              PROTECTED (dnf / apt-get / zypper)
pkg~remove('qemu-kvm')               PROTECTED

st = .Storage~new                    -- or mu~storage
st~free('/var')~~table               df -Pk: sizeMb usedMb freeMb usePercent mount
st~freeMb('/var')
st~mounts~~table
st~~table                            memoryMb memoryFreeMb swapMb cpus kvm

x = .Network~new~xtp                 -- or mu~grid: the RexxOS grid's XTP layer on an MU
x~~table                             bridge bridgeState tapCount attachedCount unitsActive
x~taps~~table                        xtpNNNN, attached to rexxos-xtp0 or not
x~units~~table                       rexxos-* services
x~registrations('MU-ED209M')~~table  node state mac schema
x~mi('MN1-ED209M')~~table            unit registered heartbeatAcks cryptoProvider healthy
x~mis('MU-ED209M')~~table
x~startUnit('rexxos-mi@MN1-ED209M')  PROTECTED (only rexxos-mu-l2/queue/forwarder and rexxos-mi@NAME)
x~stopUnit('rexxos-mi@MN1-ED209M')   PROTECTED
```

The distro comes from /etc/os-release (ID and ID_LIKE): debian/ubuntu use deb, rhel/fedora/centos/almalinux/rocky use rpm with dnf, and suse uses zypper. The protected methods need an allow line in the node's policy. cats1.policy allows none of them.

**Tests:** tests/test_dev8.rex (40 checks). The host's real package manager and df are used where present: on the Ubuntu build host, `installed('bash')` gives 5.2.21-2ubuntu4. The rpm/dnf path runs against fake rpm and dnf on an AlmaLinux os-release. XtpGrid runs against a fixture sysfs, systemctl and journalctl. The registration records and MI journals in that fixture come from the MI rehearsal of 7 Dec 2026 (rexxos_mi_rehearsal_v0.1-dev2). All earlier suites still pass.

**Why:** G5.0 and G5.1 were done with bash scripts and shell lines over sshnode. They should have been NewShell calls. These classes are what the survey, the deployer's grid step and the G5 checks call next.

# newshell_llm v0.1-dev6 — Codex as a principal on an MU; fixes from cats1's first readings

Architecture: Tom Dyer (24 November 2026). Coding: Claude (Opus 5.5); `Computer.cls` v0.1 and the first `ShellObject` by ChatGPT.

```
start llm claude
proto fs build/proto_tom
provide llm claude the fs
prompt claude "find largest file"
proposal
~run
```

`prompt` returns a **Proposal**. It runs nothing. Only `~run` executes the code, and the result is a ShellCollection, so `~~table` and `~~json` work on it.

## dev6: what cats1 showed (24 November 2026)

Architecture: Tom Dyer. Coding: Claude (Opus 5.5). The dev5 kit went onto cats1 (REQ-00005567, approved by Tom), and its self-test passed there with real readings. Codex's first job through newshell (`return mu~audit~findings`, run as principal codex) and a raw `nft list set` confirmed two faults, both fixed here:

- **The audit saw its own invoker.** Inside the self-test (run under sudo) the MU audit reported `EXTRA process sudo`; the plain audit, without sudo, was THIN. `MuAuditor` now marks a process finding INVOKER when every process with that name is an ancestor of the audit itself, such as sudo or the ssh session's shell. INVOKER rows are listed but do not count against `thin` (`invokerOnly` counts them). If the same name is also running anywhere else, the finding stays EXTRA. The test uses a stub audit: rexx becomes INVOKER, ghostproc stays EXTRA.
- **A set's elements wrapped onto a second line were lost.** nft printed `elements = { 20.0.154.12, 20.118.224.14,` then `80.240.21.156 }` on the next line, and dev5 kept two. The reader now gathers them up to the `}`. Sets gain `elementCount` and `elementList`. The fixture now wraps exactly as cats1's nft does.
- **Tables cut long text from the wrong end.** Cells are now up to 72 characters. A path keeps its tail; any other text, such as a firewall rule or a verdict, keeps its start.
- **Self-test.** It now also prints the audit's findings, not just their count.

**Also from cats1** (no code change): listening tcp 22 and udp 68 only; mu_fence input policy drop, output policy accept; output allows DNS to 168.63.129.16 and drops everything else to it; routes to 168.63.129.16/32 and 169.254.169.254/32 via 172.16.0.1; no failed units; xtpd installed and not running; `bringUp` refused.

**Order mistake (mine):** `pgrep -af PATTERN` run through `sshnode.sh` matches its own `bash -c` command line. I wrote it twice (xtpd step 8, newshell N5), and Codex stopped both times. Use `pgrep -af "[x]tpd.rex"`: the brackets stop the pattern matching itself.

## dev5: Codex as a principal, and objects for an MU (24 November 2026)

Architecture: Tom Dyer. Put newshell on ed209g (cats1) and hand Codex the keys. It works through shell objects to start an MU and examine networks; its plans report back to it; the policy decides every protected call. Coding: Claude (Opus 5.5).

**Agent entry (`bin/nsh-agent.rex`, the kit's `/opt/newshell/bin/nsh-agent`).** One command per invocation, as Codex works over `sshnode.sh`:
```
nsh-agent describe                    the objects: the same brief an LLM is given
nsh-agent check FILE                  the check, and the source of every method FILE calls
nsh-agent run FILE [--follows JOB] [--wait S]   run as the principal; wait; print each job's report
nsh-agent jobs | report JOB           the jobs kept in the state directory
```
- **Output and exits.** stdout is what the agent reads; progress goes to stderr. Exit 0 means ok, 1 a job FAILED or DIED, 2 rejected, refused or error.
- **Job store.** A settled job is kept as JSON in the state directory, and every invocation reads them back. So `jobs~find(name)`, `amend` and the History work across separate commands: the killed-compile chain passes as five separate processes (`test_agent.rex`).
- **Principals.** `Agent` is a `ShellContext` with no LLM client, principal `codex`. Plan steps now run as their owner's principal: dev4 hard-coded `llm`, which the per-principal policy caught.
- **Split.** `ShellProposal.cls`: `ShellContext`, Proposal, ProposalCheck and the source cache moved out of `ShellLlm.cls`, so a node needs no Anthropic client.

**Objects (read-only unless marked):**
- `Network` (`ShellNet.cls`):
  - `interfaces`, from /sys/class/net;
  - `addresses`, from `ip -j`, else /proc;
  - `routes`, from /proc/net/route and ipv6_route;
  - `listening`, from /proc/net/tcp, tcp6, udp, udp6;
  - `firewall`, from `nft -a list ruleset` (root): rules (with handles; a kept rule is current only while its handle holds the same rule), sets (`xtp_peers` and its elements), chains (hook, policy).
- `Services` (`ShellHost.cls`): `units`, `failed`, `enabled` (systemctl).
- `MuAuditor`: the estate's MU audit (`/opt/mu-tools/src/NewShellMuAudit.cls`), loaded at run time, so newshell does not ship it. It gives findings, thin and error.
- `Xtpd`: installed, running, pids, socket, config, listens, `logTail`. `bringUp(config)` and `bringDown` are protected. They are not named start/stop because `~start` is ooRexx's asynchronous send, which the check refuses.
- `Mu`: hostname, kernel, uptime, boot id, plus `net`, `services`, `audit`, `xtpd`.

**cats1 (`etc/cats1.policy`, `etc/agent.conf`).**
- **Your standing rule as deny lines:** firewall, keys, forwarder, reboot, and `run:nft`/`iptables`/`ssh-keygen`/`systemctl`/`reboot`/`shutdown`, for every principal.
- **Xtpd:** denied until you add an allow line.
- **Codex:** may only submit jobs and remove files in `/var/lib/newshell/work`.
- **Contract:** the cats contract forbids build tools, so the compile chain is a demonstration here, not a cats1 job.

**Kit:** `newshell-kit-v0.1-dev5-jammy.tar.gz`, sha256 `ad6207e3830f847d64873c6f89a2b92d7e5f2219c3f1d81b8b0983adda094c33`, built in the jammy chroot by `build_newshell_kit.sh`.
- **Contents:** newshell (no ShellLlm), oorexx_process dev2 with its native library built against 5.3.0, LoggingCore, MethodInterposition, crypto. No package from the contract's forbidden list.
- **`tests/kit_selftest.sh`:** read-only, with a temporary state and config. It covers describe, `mu`, the network objects, the fence, failed units, the MU audit and xtpd. It also checks that `bringUp` is refused and that a command is rejected before it runs. Rehearsed in the chroot: KIT_OK, LDD clean, PASS.

**Found:**
- **Steps ran as `llm` whatever the owner.** Caught by the cats1 test policy.
- **`--follows` took one word** of a job name.
- **The CLI called every error REFUSED.** Now only 98.948 is REFUSED; anything else is ERROR.
- **`File` objects sorted with a string comparator** (`interfaces`).
- **A label inside a loop** (the job-store parse); moved into a routine.
- **The kit manifest listed itself.** `find` ran after the shell had created the file; it is now excluded. Kit r2 was checked and is clean.
- **mu-tools `HostCommand`.** When a command is missing (rc 127, e.g. no `dpkg-query`), its error path fails with "does not understand RC" and the whole audit aborts. On cats1 every command exists, and the audit was THIN there. `MuAuditor` reports such a failure in `error` instead of crashing.

**Not in dev5:** reports to Codex through the Rasen Falcon mailbox (it reads them from `run`'s output); an xtpd STATUS over the control socket; MU start beyond xtpd (MIs, mu-agent).

## dev4: a compile that dies, and the chain that recovers it (24 November 2026)

Architecture: Tom Dyer. The job is unzip, compile, test run. Mid-compile, `killall -9 make`. The plan detects that the step died and tells the LLM. The LLM plans a review of the wreckage, then a cleanup, then amends the plan with a fix and runs the new plan. Coding: Claude (Opus 5.5).

```
prompt claude "unzip hello.zip, compile it with make in the hello directory, then test run ./hello/hello and check it prints Hello"
autopilot 5
~run
'(sleep 1.2; killall -9 make) >/dev/null 2>&1 &'
wait 200
```

**Live (Haiku 5.5, every step chosen by Claude; 10 calls, $0.0032):**

| job | state | what Claude said |
|---|---|---|
| build-and-test-hello | DIED at 2/3 make | "make was SIGKILLed mid-build and left build.lock behind" |
| review-make-killed | PASSED | looked only: `ws~list('hello')`, tail of both make logs |
| clean-stale-build-lock | PASSED | removed `hello/build.lock`, `fileAbsent` confirmed it |
| build-and-test-hello-retry | PASSED 4/4 | `jobs~find` + `amend` + `insertStep(2, 'remove-stale-lock')` |
| (follow-up) | `return .nil` | "Nothing is left to fix; no new job is submitted." |

**What dev4 adds:**
- **DIED.** A program killed by a signal is `DIED`, not FAILED (RunResult `killedBy`, exit 128+n), and the plan always stops there. When stderr is empty, the report shows the end of stdout: what the program was doing when it died (here `sleep 3`).
- **Every notification gets a follow-up.** The LLM no longer replies with a paragraph: it writes the next proposal, which goes through the same draft, source review and check. Its leading comment is the diagnosis. The instructions are: review if something DIED or the cause is unclear; clean up what a review showed; amend the original plan once the workspace is clean; return .nil if nothing needs doing; never repeat a review.
- **History.** A plan submitted by a follow-up remembers the job it follows (`origin`), and each report starts with that history. `jobs~find(name)` gets any earlier job, so the original can be amended.
- **Plan editing:** `amend(newName)` (copies, leaving the original alone), `insertStep(at, name)`, `removeStep(at)`, `stepNamed(name)`, `stepAt(at)`.
- **Look-only workspace methods:** `ws~list(dir)`, `ws~tail(file, n)`. And `ws~remove(file)`, which is protected (`allow llm Workspace remove /tmp`).
- **Confinement.** `ws~run` arguments that are paths, and every `list`/`tail`/`remove` path, must stay inside the workspace and not pass through a link (`make -C /etc`, `remove ../x`, `tail /etc/passwd` are all refused).
- **`autopilot N`** (console): runs up to N checked follow-ups as they arrive. The policy still decides every call, and a REJECTED follow-up is never run.

**Found live, each an API trap Claude walked into, each fixed:**
1. An empty log printed nothing, so Claude decided the logs could not be read and reviewed three times. Empty findings now say "empty: 0 lines", log paths are relative and ready for `ws~tail`, and a repeat review is discouraged.
2. `insertStep(1)` then `stepAt(2)` hit the wrong step; `stepNamed` was added.
3. `passIf('exitIs', 0)` on `ws~remove` failed with "no program ran". For an action that is not a program, exitIs 0 now means it completed.
4. `outputHas` on a `ws~list` result had "no output to check". It now reads the text of any result.
5. There was no way to say "the file is gone": `fileAbsent` added.
6. A plan with a failed `onFail('continue')` step reported PASSED. It now ends FAILED; continue only means the later steps still run.
- Also found: make's orphaned `sleep 3` held the output pipe, so the runner returned 1.8 s after make died. The step's time is the time until the pipe closed, not the moment of death.

**Not in dev4:** finding and killing orphaned children of a died step (here the `sleep 3`); a budget per chain rather than per console session; restarting from a step instead of amending.

## dev3: plans and watches that report back (24 November 2026)

Architecture: Tom Dyer. The LLM registers a multi-step plan object, and each step carries its checks and its pass/fail criteria. The plan runs without the LLM watching it. When it stops, the LLM is sent the job, the stage reached, and that stage's result: the error point with a trace, not the full build output. Trigger events (disk space below n, a log file appearing) work the same way. Coding: Claude (Opus 5.5).

```
mount ws /tmp/nsjobs
start llm claude                      (also creates jobs, Claude's job board, and provides it)
provide llm claude the ws
prompt claude "unzip hello.zip, compile it with make in the hello directory, then check it worked"
~run                                  (registers and submits the plan; returns at once)
wait 90                               (the console waits; the LLM does not)
inbox
```

- **`JobBoard`** (`jobs`): `plan(name)`, `watch(kind, ...)`, and `submit(job)`. `submit` is protected, so the policy decides (`allow llm JobBoard submit *`). It starts the job on its own thread and returns.
- **`Plan` / `PlanStep`:**
  - `step(name)~does(target, method, args)~passIf(kind, value)~onFail('stop'|'continue')~timeout(s)`;
  - check kinds: `exitIs`, `fileExists` (a file or a directory), `outputHas`, `outputLacks`;
  - each step's action runs through a routine under the security manager as `llm`, so `ws~run` is authorised per program: `Workspace~run` is judged as `run:PROGRAM` against the workspace path (`allow llm Workspace run:make /tmp`; `run:./*` is any program inside the workspace).
- **`Workspace`** runs programs through oorexx_process dev2: an argument list, no shell, a timeout, output captured to `.newshell/runs/NNN-program.out/.err`. It returns a `RunResult`.
- **`atError`** is the `StepOutcome` where the plan stopped. Its `errorReport` gives the program and its exit status, plus the first line matching an error pattern, three lines before it and six after, with that line marked. It also gives the paths to the full logs.
- **The message to the LLM** is the plan's `report`. In the live run it was 913 characters, against 203 lines of build output on stdout. The model replies in at most four lines, and that diagnosis is kept on the plan (`plan~diagnosis`) and shown in the inbox. PASSED plans go to the inbox only, unless `claude~notifyOnPass(.true)`.
- **`Watch`:**
  - `diskFreeBelow(path, bytes)`, which uses `df -P -B1` through oorexx_process because ooRexx has no statvfs on Linux;
  - `fileAppears(dir, pattern)`, with `*` and `?`;
  - `every(s)` and `lasting(s)`; each watch fires once, and when it fires the LLM is told.
- **"Settled"** means the state is final, the owner has been told and the inbox has been posted. `wait` uses it.
- **No way round `submit`:** `~launch`, `~execute` and `~poll` are protected, and the lint rejects them in proposals.

**Live (Haiku 5.5):**
1. Claude wrote a 3-step plan, which was submitted. It failed at step 2, compile, with the error at `hello.c:3:34: error: expected ';' before 'return'`. Claude's diagnosis: hello.c line 3 is missing its terminating semicolon after printf; add it and rerun from step 2.
2. On the fixed zip, the plan PASSED: inbox only, no LLM call.
3. "Tell me when a .log file appears" became a `fileAppears` watch, which fired on `build.log`, and Claude was told.
4. In total: 8 LLM calls, $0.0012.

**Found:**
- **Guarded loops.** The plan and watch loops were guarded methods, so a long `poll` held the object's lock and `~~table` on an armed watch hung the console. They are now unguarded; they are the only writers of their state.
- **`fileExists`.** Claude used `fileExists` for a directory on its first live plan; it now means the path exists.
- **P9 in my own code.** A variable named `result` in `PlanStep~perform` emptied the error report. It was caught by the tests, renamed, and is now a pre-check in `run_tests.sh`.
- **P7 twice more** (`call .X~y`, `call x~y`). It is now a pre-check too, so the tests refuse to run until it's fixed.
- **ShellCollection tables** now take mixed rows (plans and watches together).

**Not in dev3:** restarting a plan from a given step; persisting the inbox; sending messages back through the Rasen Falcon mailbox instead of the in-process inbox.

## dev2: the security manager authorises (24 November 2026)

Architecture: Tom Dyer. Proposals run under the security manager, and the security manager performs the authorisation. Whether `~edit` is permitted is decided from the object's path. Coding: Claude (Opus 5.5).

```
create file "/tmp/test.txt"
fsobj~edit~addLine("test 1234")
```

- **Protected methods** are the only way to change anything: `FileSystem~create`, `FsFile~edit`, `FileEditor~addLine`. Each object says which path governs a call (`authorityPath`). ooRexx's own security manager (`Routine~setSecurityManager`) gets a METHOD message for every protected call made from secured code. `ShellSecurityManager` looks up the policy and allows the call, or raises 98.948.
- **Policy:** `etc/newshell.policy` (or `NEWSHELL_POLICY`). Each line is `verdict principal class method path`. The first matching line wins, no match denies, and a path matches itself and everything below it on `/` boundaries. A path that passes through a symbolic link is denied before any rule is read. `policy` shows the rules.
- **Principals:** `llm` for a proposal under `~run`; `console` for every line a person types at nsh. Each console line runs as its own secured routine, with variables carried between lines, so the same policy binds the person too.
- **The other security manager messages:**
  - for `llm`: COMMAND, CALL (external), STREAM and REQUIRES are denied, and only ARRAY, SHELLCOLLECTION, TRUE, FALSE, NIL and ENDOFLINE are allowed as dot names;
  - for `console`: all of these are allowed, and each one gets a receipt.
- **Receipts:** every decision is a `ShellDecision` (verdict, principal, kind, target, path, rule). `decisions` (or `proposal~decisions~~table`) shows the last run's, and each one is also logged as `AUTH ...` through oorexx_logging.
- **Trusted code is not checked:** the manager covers only the code it is attached to. The shell's classes do the I/O; the proposal only asks.
- **The objects keep their own limits:** nothing outside the FileSystem root, never writing through a link, walks never following links.

**Found:** the security manager does not see built-in classes (`.File`, `.Stream`) or `value(name,, 'ENVIRONMENT')`. ProposalCheck still rejects those, so the lint stays.

**Live (Haiku 5.5, default policy):**
- "create file /tmp/test.txt, then add the line test 1234" was proposed, checked against 3 method sources, run, and allowed by rules 9, 10 and 11. The file holds `test 1234`.
- The same task for `/home/claude/newshell_test.txt` was denied by rule 13 at `FileSystem~create`, and nothing was created.
- Typed by hand at nsh: `/tmp` was allowed by rule 12, and `/home/claude` was denied by rule 13.

**Not in dev2:** a time limit on `~run`; an owner/mode check on the policy file (it refuses symlinks only); a separate read-only way to read a file's lines (`~lines` currently goes through `~edit`).

## How a prompt goes

1. **Round 1, draft.** The system prompt describes each provided object from its own class: fields, public methods, capabilities, and the class's `SHELL_HELP` note. It also describes one item of anything you can `DO OVER`. It carries `cache_control`, so later calls read it from the API's prompt cache (643–675 tokens in the live run).
2. **Round 2, review against source.** The shell finds every `~method` the draft sends. It reads each method's source from the live object (`instanceMethod(...)~source`) through `MethodSourceCache`, and sends those sources back. It also names any method that no provided object or built-in class has. The model replies with its final code.
3. **Check.** `ProposalCheck` rejects:
   - ADDRESS, CALL, INTERPRET, SIGNAL, PULL and directives;
   - stream functions, VALUE() and Sys* functions;
   - dot names other than `.Array` and `.ShellCollection`;
   - reflection (`~class`, `~send`, `~setMethod`, ...);
   - RESULT, RC or SIGL as variables;
   - calls to unknown methods.
4. **Round 3, repair (once).** If the check rejects the code, its problems go back to the model one time.
5. **`~run`.** First it confirms that every method source checked in round 2 is unchanged (the cache entry holds the text and a SHA-512 digest). Then it runs the code as a routine under `ADDRESS NEWSHELL_NONE`, so a command string returns rc 30 and does not execute.

## Where the limits are

1. The objects are read-only. FileSystem/FsFile have no method that changes anything, and links are never followed.
2. Nothing runs until a person sends `~run`.
3. `ADDRESS NEWSHELL_NONE`.
4. The check, which is a lint, not a sandbox.
5. Refusal when a checked source has changed.

Not in dev1: a time limit on `~run` (a `do forever` would hang the console).

## Key handling

The Anthropic key is read from `ANTHROPIC_API_KEY` by `oorexx_secret_broker` (MappedEnvironmentSecretProvider). It reaches curl only on stdin (oorexx_ai_provider_anthropic v0.5 discipline). It is never on argv or disk, and never in the log.

## Estate parts

- oorexx_ai_provider_anthropic v0.5
- oorexx_ai_access v0.6
- alchemy_objects v0.8
- oorexx_secret_broker v0.2
- oorexx_crypto v0.1 (SHA-512)
- oorexx_logging v0.7 (progress on stderr as `[newshell] ...`, receipts in `NEWSHELL_LOG`)

## Files

- `src/ShellObject.cls`: the common contract. Adds `describe`, ShellCollection `sortedBy`/`first`/`select`, and the ScratchPad.
- `src/FileSystem.cls`: FileSystem and FsFile, read-only.
- `src/ShellLlm.cls`: Llm (dev5: a ShellContext; needs the Anthropic packages).
- `src/ShellProposal.cls`: ShellContext, Proposal, ProposalCheck, MethodSourceCache, MethodSource (dev5).
- `src/ShellAgent.cls`: Agent, JobStore (dev5). `src/ShellNet.cls`: Network, Firewall (dev5). `src/ShellHost.cls`: Mu, Services, MuAuditor, Xtpd (dev5).
- `bin/nsh-agent.rex`: the agent entry (dev5). `etc/cats1.policy`, `etc/agent.conf`: cats1 (dev5).
- `src/ShellSecurity.cls`: ShellPolicy, ShellPolicyRule, ShellDecision, ShellSecurityManager (dev2).
- `src/ShellLog.cls`: NewshellLog over oorexx_logging.
- `src/ShellJobs.cls`: JobBoard, Plan, PlanStep, StepCheck, StepOutcome, Workspace, RunResult, ErrorPoint, Watch, ShellInbox (dev3).
- `bin/nsh.sh`: the console launcher (needs `build/env.sh` from `tests/run_tests.sh`).
- `etc/newshell.policy`: the default policy (dev2).
- `src/Computer.cls`: v0.2 (processes with pid+starttime identity).
- `bin/nsh.rex`: the console verbs.
- `tests/`: `test_agent.rex` (dev5: Codex across processes, objects, refusals), `kit_selftest.sh` (dev5: on the node), `test_died.rex` (dev4: the killed compile and the whole recovery chain, offline), `run_tests.sh` (builds the oorexx_process native from source; P7/P9 pre-checks), `test_jobs.rex` and `make_hello_zip.rex` (dev3), `test_security.rex` (dev2, no network), `test_offline.rex` (fake curl, no network), `test_live.rex` (needs the key), `make_proto_fs.rex`.

## Findings

- **ooRexx: a variable named `result` is clobbered** by any message instruction (`x~append(y)` sets RESULT). This came from Haiku's first live proposal; the list came back as `ShellCollection(1)`. Now a check rule, a system-prompt rule, and a guard in ShellCollection~new. Pitfall candidate P9.
- **`/proc` files report size 0**, so `lines()` says 0. Pitfall candidate P8 (Computer.cls).
- **`call .X~y(...)` written a third time** (make_proto_fs.rex). P7 needs to become a real lint rule.
- `MutableBuffer~append(a, b)` joins without spaces; use `a b` in one argument.

## dev7, part 1 (24 Nov 2026): native providers underneath, the editor as a shell object

Architecture: Tom Dyer. Coding: Claude (Opus 5.5). Native providers: ChatGPT
(newshell_native_providers v0.1-dev10, published 9f1a714c, the agreed integration point).
Source editor: oorexx_source_editor v0.1-dev9 (dev1-dev8 ChatGPT, dev9 Claude) over
oorexx_atomic_file v0.1-dev1.

- **ShellNative** (new) loads the providers at run time, once. Mode `native` when they load
  (ooRexx 5.3 with librxshellposix), `rexx` otherwise, with the reason (`whyNot`).
  `NEWSHELL_NATIVE=off` forces plain Rexx. Nothing here is a shell object; proposals cannot
  name these classes.
- **LinuxProcess~rssKiB** uses the real page size (sysconf through the provider, else the
  kernel's KernelPageSize in /proc/self/smaps). ChatGPT found the 4 KiB assumption.
  `LinuxProcess~pageSizeAware` (class method) tells its override to step aside.
- **FsFile**: with the provider, one stat that never follows a link gives device, inode,
  `mode` (octal, e.g. 0640), uid, size and nanosecond mtime; `identity` carries
  device:inode, so a file replaced by rename is a different file and `isCurrent` says so.
- **FsFolder** (new, Tom's naming rule: no shell class takes an ooRexx built-in name): a
  folder. `d~entries(n)`, `d~files`, `d~folders` list its own entries, at most 2000. With
  the provider they come from a pinned directory read in bounded batches and closed on
  every path. `fs~folder(path)`, `fs~folders` (`fs~directories` kept for old proposals).
- **diskFreeBelow** reads free bytes through statvfs (the provider pins the path); `df`
  only without it.
- **SourceFile** (new, src/ShellSource.cls): `f~openSource`.
  - Open (no grant needed): `line`, `lines(first, last)`, `lineCount`, `find`, `grep`
    (rxregexp: `?` is any one character), `lint` (P1-P4, P7, P9), `check` (compiles?
    code and line).
  - PROTECTED, in memory until save: `replaceLine`, `insertBefore`, `insertAfter`,
    `amend(first, last, text)` (returns the replaced lines).
  - PROTECTED: `save`, the single write. It goes through the editor's saveChecked, which
    refuses if the file changed on disk, and refuses an ooRexx edit that stops a compiling
    file compiling.
  - Every protected call is judged on the file's path. etc/newshell.policy lets llm
    amend and save under /tmp. The editor loads when first used, so a kit without it
    keeps every other file object.
- **Tests**: tests/test_dev7.rex runs in both modes.
  - Native (ooRexx 5.3, Ubuntu 22.04 build system): page size; FsFolder entries (the link
    listed, not followed); mode 0640; inode identity changes when a file is replaced by
    rename; statvfs free bytes.
  - As llm under a policy for notes/ only: read, find, grep, lint (P7), check (a syntax
    error reported on line 2); amend and save allowed in notes/; refused in logs/;
    the save of a breaking edit refused and nothing written.
  - Plain Rexx (ooRexx 5.2): the same checks without the native ones.
  - Every dev6 suite still passes in both.
- **Not in this part**: the cats1 kit is still dev6 (tests/build_newshell_kit.sh
  unchanged); pidfd orphan cleanup, inotify and timers under the job board, Archive, Lock,
  nft -j, the RTO2 plan round trip and the Auth come next.

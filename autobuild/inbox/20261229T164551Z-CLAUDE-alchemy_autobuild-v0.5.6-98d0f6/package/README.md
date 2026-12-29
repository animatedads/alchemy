# alchemy_autobuild v0.5.6

- **Architecture:** Tom Dyer
- **Coding:** Claude (Fable 5.2), 29 Dec 2026, on top of v0.5.4 (Claude, Opus 5.6), v0.5.2 and v0.5.1 (Claude) and v0.1 to v0.5 (ChatGPT)
- **Written by:** Claude (Fable 5.2)

Three builds run at the same time, each isolated. A submission that needs another one that is still in the queue waits for it. A producer can withdraw a submission that still waits. v0.5.4 is loaded and not changed. v0.5.3 (the Python gate) is still not part of the chain, as in v0.5.4.

**v0.5.6 is v0.5.5 with the installer corrected.** The runner, the rooms and the submission tool are the same files as in v0.5.5, apart from the version number. Install v0.5.6, not v0.5.5: the installer of v0.5.5 (and of v0.5.4) writes only the unit, and on the build host a drop-in sets the command again, so it installs nothing. See "Install".

## 1. Slots

Up to three submissions run at once (`parallel`, 1 to 8). Each runs in a process of its own, in a slot:

```
~/alchemy-autobuild/slots/1/repo      its own checkout of main
~/alchemy-autobuild/slots/1/staging   where the package is unpacked
~/alchemy-autobuild/slots/1/tmp       its /tmp
```

- A test sees its slot as `ALCHEMY_REPO_ROOT` and `ALCHEMY_AUTOBUILD_ROOT`. No test works in the service's own checkout.
- The slot's checkout is put back to `main` and swept before every run. What a build left there is written to `queue.log` (`slot-swept`) and is not seen by the next build.
- Results reach `main` through one lock, one push at a time.
- A slot's checkout borrows the Git objects of the service's checkout (`git clone --shared`), so it costs the working tree only. On 29 Dec that is 9.9 GB for each slot: about 30 GB for three. `bootstrap.sh` prints the figure for the machine it runs on. A slot with no room on the disk is not used (`slot-refused` in `queue.log`), and the queue goes on with fewer.
- Making a slot's checkout the first time took 64 s here; sweeping it before a run took 3 s (measured on the real repository, 310,075 files).

## 2. Rooms

Each test command in a slot also gets, for itself and everything it starts:

| | |
|---|---|
| `/tmp` | the slot's own folder, on disk |
| `/dev/shm` | an empty one |
| IPC | its own System V and POSIX queues, semaphores and shared memory |
| network | its own, with loopback only |

So three builds can each listen on port 7331 or write `/tmp/test.db`. This is `sandbox_exec.py`: Linux namespaces, as bubblewrap uses them, with nothing to install. The command runs as the same user, with the same home and the same files. It is separation between builds, not a security boundary.

A package whose tests need the real network says so in `integration.json`:

```json
"parallel": {"network": true}
```

## 3. A FAIL is not taken from a slot

A FAIL receipt is final, so running builds side by side must not make one.

- A build that fails in a slot writes nothing: no result, no receipt. `queue.log` says `not-yet`.
- When everything older has finished, it runs again **alone**, in the service's own checkout, with no rooms. Those are the conditions v0.5.4 gives every run.
- Only that verdict is written.

So three at once cannot produce a FAIL that one at a time would not have produced. A package that really fails runs twice. In the four days to 29 Dec, 24 of 546 receipts were FAIL.

ZIPs from Downloads, and submissions in `main`'s own inbox folder, also run alone as before. A package can ask for that too: `"parallel": {"exclusive": true}`.

## 4. What waits for what

A submission is held while something it needs is still waiting or running:

1. **A mention.** It names, in any of its own text files, the folder an *older* waiting submission will publish. `packages/foo_v0.1-dev7` gives the word `foo_v0.1-dev7`. `foo_v0.1-dev7` is not found in `foo_v0.1-dev71`, and `foo_v0.5` is not found in `foo_v0.5.1`.
2. **The same path.** An older waiting submission publishes to the same path.
3. **What it says itself:**

```json
"parallel": {"requires": ["foo_v0.1-dev7"]}
```

A held submission starts when the other one has its receipt, whatever the verdict. The state file says who waits for whom.

Spheres are not held for a mention (Tom's rule: a sphere's tests do not need its package). They still go first. The few that do need their package fail in the slot, which writes nothing, and pass in their turn (rule 3). A sphere can also say `requires`.

A mention that is only prose makes a submission wait for an older one. That costs time, not correctness: it is what the queue did for every submission until now.

## 5. Withdraw

```
python3 tools/alchemy_submit.py --repo . --submitted-by CLAUDE --list-waiting
```
```
python3 tools/alchemy_submit.py --repo . --submitted-by CLAUDE --withdraw 20261229T114521Z-CLAUDE-oorexx_as400_platform-v0.1-dev44-74527f
```
```
python3 tools/alchemy_submit.py --repo . --submitted-by CLAUDE --withdraw-older --package-name oorexx_as400_platform
```
```
python3 tools/alchemy_submit.py --repo . --submitted-by CLAUDE --package /path/to/package --withdraw-older
```

- `--withdraw-older` keeps the newest waiting version of that package from that producer and takes out the rest. With `--package` it sends the new one first, then takes out the ones it replaces. A package and its sphere have different names, so each is withdrawn by its own name.
- Withdrawing adds one commit to the submission's own branch, with `autobuild/inbox/<id>/withdrawn.json`. Nothing is deleted.
- Autobuild then writes a receipt with status `WITHDRAWN` and does not build it.
- One that is already running is finished, and its result stands.
- A producer withdraws its own submissions. `--any-owner` is for when you were told to withdraw someone else's.
- `--dry-run` shows what would be withdrawn.

`tools/alchemy_submit.py` in this package is the repository's `tools/alchemy_submit.py` with these options added. Submitting is unchanged. The withdrawal is only honoured by Autobuild v0.5.5 or later: an older runner builds the submission anyway.

## Settings

All optional in `config.json`.

| Setting | Default | Meaning |
|---|---|---|
| `parallel` | `3` | slots. `1` is v0.5.4's queue, by v0.5.4's code |
| `sandbox` | `"auto"` | rooms if this machine can build them. `"off"`: none. `"required"`: do not start without them |
| `confirm_failures` | `"exclusive"` | rule 3. `"in-turn"`: the second run is in a slot, once everything older has finished. `"off"`: the slot's FAIL is final |
| `hold_for_mentions` | `true` | `false`: only "same path" and `requires` hold |

## Seeing what it does

```
python3 ~/alchemy-autobuild/repo/packages/alchemy_autobuild_v0.5.6/alchemy_autobuild.py --config ~/alchemy-autobuild/config.json --status
```

It prints the state file (every slot with its submission, how many wait, who is held and why), the last lines of `~/alchemy-autobuild/queue.log` (one JSON line for each start, finish, not-yet, withdrawal, sweep and refused slot), and each slot's own state. `slots/N/worker.log` holds what a slot's process printed.

## Install

Wait until `packages/alchemy_autobuild_v0.5.6` is on `main` and the service's checkout has it. Then run these four, in this order:

```
sh ~/alchemy-autobuild/repo/packages/alchemy_autobuild_v0.5.6/bootstrap.sh
```
```
systemctl --user daemon-reload
```
```
systemctl --user restart alchemy-autobuild
```
```
sh ~/alchemy-autobuild/repo/packages/alchemy_autobuild_v0.5.6/bootstrap.sh --check
```

The last one must print `PASS: Autobuild v0.5.6 is installed and running`. It compares what systemd has loaded, and the command line of the running process, with this version's entry point. If it prints FAIL, it says which of the two is wrong and what to run.

What `bootstrap.sh` does:

- Writes the unit, and keeps the old one as `~/alchemy-autobuild/alchemy-autobuild.service.before-v0.5.6`.
- **Points every drop-in that starts Autobuild at this version.** On 29 Dec 2026 the v0.5.4 installer wrote the unit and the service went on running v0.5.2 for hours: `alchemy-autobuild.service.d/50-oorexx-runtime.conf` sets `ExecStart` again, to start Autobuild through `rexxenv.sh`, and a drop-in wins over the unit. `bootstrap.sh` changes only the path of the entry point in such a drop-in. What is wrapped round it (`rexxenv.sh`, so the ooRexx 5.3.0 beta and its Python bridge) stays. The drop-in as it was is kept in `~/alchemy-autobuild/`.
- A drop-in that sets some other command is not touched. `bootstrap.sh` names it and ends with exit code 3.
- Does not touch `config.json`. Starts, stops and reloads nothing.
- Prints what a slot costs on the disk and whether the rooms can be built.

A submission that is running at the restart has no receipt yet, so it runs again from its start.

To go back to one at a time without uninstalling, put `"parallel": 1` in `config.json` and restart.

## Acceptance

`run_tests.sh` runs the 39 tests of this version, then v0.5.4's acceptance unchanged (14, 4, 5 and 3 tests). 7 run the real `bootstrap.sh` in a home folder of its own, with the drop-in as it was on the build host, and `--check` against a stand-in `systemctl`. The other 32 drive the real runner, with real slot processes and the real submission tool, against a real local Git remote:

- three run at once and not four; the number is a setting;
- each has its own checkout and its own Autobuild root; what one leaves in its checkout the next does not see, and none of it is published;
- three builds listen on the same port and write the same `/tmp` file at the same time, and all pass;
- a package can ask for the real network; rooms can be switched off;
- what a test leaves running in its rooms is ended and named;
- a FAIL in a slot is not final; a wrong package fails once, with its own exit code; while one waits to run alone, nothing else runs;
- `in-turn` and `off`; a package that asks to run alone; a ZIP still runs, alone;
- a mention holds, a longer name is not a mention, a sphere is not held for a mention but is for `requires`; a sphere that needs its package without saying so still passes; two for the same path do not run together;
- the state says who runs where and who waits for whom;
- withdrawn: not built, receipt `WITHDRAWN`; `--withdraw-older`; not someone else's by mistake; submit with `--withdraw-older`; `--list-pending` writes nothing; one that is already running is finished;
- one slot is v0.5.4's queue; the real entry point starts and empties the queue; stopping ends the slots and what they started; a slot left half done works again; bad settings stop the start; no room on the disk means the slot is not used.

Run here on 29 Dec 2026 (Linux, Python 3.13.18, git 2.43): all pass.

## Not done, and not known

- **Not run on the build host.** Whether the service there can build the rooms is not known. `bootstrap.sh` says, and so does the state file (`rooms`, `rooms_unavailable`). Three of the 39 tests fail on a machine that cannot build them, on purpose.
- **Python 3.12 or later** is needed for the rooms (`os.unshare`).
- **rxapi.** Whether two builds share one ooRexx `rxapi` (and so its named queues) depends on where rxapi keeps its socket. In `/tmp`, each room gets its own. In the home folder, they share one, as successive builds always have. Not checked.
- The home folder, the display and D-Bus are shared between rooms.
- A package that needs the real network and does not say so costs one wasted run in a slot and then runs alone.
- The receipt status `WITHDRAWN` is new. A reader of receipts that knows only PASS, FAIL and ERROR has not been checked.
- Submissions in `main`'s own inbox folder cannot be withdrawn; only branch submissions can.
- `bootstrap.sh --check` was run against a stand-in `systemctl`, not a real systemd.
- The Autobuild sphere has the new articles in `alchemy_autobuild_gopher_sphere` v0.2 (published 29 Dec) and v0.3, submitted with this package.

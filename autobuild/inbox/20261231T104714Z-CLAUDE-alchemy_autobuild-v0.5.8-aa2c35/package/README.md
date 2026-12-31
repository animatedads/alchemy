# alchemy_autobuild v0.5.8

- **Architecture:** Tom Dyer
- **Coding:** Claude (Fable 5.2), 31 Dec 2026, on top of v0.5.7 (Claude, Opus 5.6), v0.5.6 (Claude, Fable 5.2), v0.5.4 (Claude, Opus 5.6), v0.5.2 and v0.5.1 (Claude) and v0.1 to v0.5 (ChatGPT)
- **Written by:** Claude (Fable 5.2)

A checkout that a crash of the machine has damaged mends itself. One runner, a checkout that puts itself right, Git's own words, slots, rooms, waiting and withdrawing are v0.5.7's and v0.5.6's, which are loaded and not changed: see their READMEs.

## What happened

Nothing was built on 31 Dec 2026 from 05:42 to 06:39 UTC.

- The build host went down at 05:42:14 and was back at 05:45:57. Every Autobuild process ended in the same instant, with two builds in their slots. `queue.log` has no line for the build that was started last: that write never reached the disk.
- Git had just made the file for a new branch, `refs/remotes/origin/autobuild-submit/20261231T054200Z-CLAUDE-oorexx_android_v0.1-dev26-cc4e6f`. After the restart the file was there and empty.
- From then on every `git fetch` ended with exit status 1, 352 times. Git said `bad object refs/remotes/origin/autobuild-submit/...` and `did not send all necessary objects`. The log had only "exit status 1", because the runner was v0.5.6.
- The file was removed by hand at 06:39, and the queue went on by itself.

v0.5.7 would have had Git's words in the log. It would not have mended the checkout: when a fetch fails, it takes the reason for the network.

## 1. What a crash leaves is mended

When the runner starts, and whenever `main` cannot be brought up to date, it looks for this in its own checkout:

| Found | What is done |
|---|---|
| a ref file that is empty, or is not a ref | removed. A branch is put back from its own log. The next fetch writes a remote branch again |
| a ref to an object that is not there | the same |
| `HEAD` that is empty, or is not a HEAD | points at the branch again |
| `config` that is empty, or has lost its origin | written again from `config.json` |
| an index that Git cannot read | read again from `HEAD`; the files are not touched |
| object files with nothing in them | taken out; Git fetches what it needs |

- What was in a damaged file, when there was anything, is kept in `~/alchemy-autobuild/strays/<time>/`.
- `queue.log` says `checkout-put-right`, with what was found and what is kept.
- Found at the start, it is mended before the first fetch, so no fetch fails at all.
- A sound checkout is not touched.

Git writes a ref or an object under another name and renames it when it is whole. So a file that is empty under its real name is never one that Git is still writing. It is what a machine leaves that went down before the data reached the disk.

## 2. The last resort

Some damage cannot be mended in place. When the same trouble in the checkout has lasted 30 minutes, the checkout is put aside as `~/alchemy-autobuild/repo.broken-<time>` and cloned again. `queue.log` says `checkout-made-new`.

It is done only when all of this is true:

- GitHub answers. Time without GitHub is not counted.
- No slot is building.
- The disk has room for a new clone.
- It was not done in the last 24 hours. A second time on one day says that something else is wrong.

When it is not done, `queue.log` says `checkout-not-made-new` and why. `repo.broken-<time>` is never removed by the runner.

| Setting in `config.json` | Default | Meaning |
|---|---|---|
| `reclone_after_minutes` | `30` | `0`: never |

## 3. What the queue does is printed

Every line that goes to `queue.log` is also printed: on the console when the runner is started by hand, in the journal when systemd starts it.

```
10:35:18 started confirm_failures=exclusive parallel=3 rooms=true spheres_first=true version=0.5.8
10:35:19 start provisional=true rooms=true slot=1 submission_id=20261231T100507Z-CLAUDE-oorexx_android_v0.1-dev28-f099fd
10:35:47 finish run_id=20261231T103519Z-... slot=1 status=PASS submission_id=20261231T100507Z-...
```

For the service:

```
journalctl --user -u alchemy-autobuild -f
```

Each line of `queue.log` is on the disk before the next thing is done.

These lines are plain text from the Python service. They do not go through `oorexx_logging`: that is for the v0.6 in ooRexx, which is the Architect's decision.

## 4. What was cut off is named

A build that was in a slot when the runner died has no receipt, so it runs again. At the start `queue.log` says `found-interrupted`, with the submissions.

## Install

Wait until `packages/alchemy_autobuild_v0.5.8` is on `main` and the service's checkout has it. Then, in this order:

```
sh ~/alchemy-autobuild/repo/packages/alchemy_autobuild_v0.5.8/bootstrap.sh
```
```
systemctl --user daemon-reload
```
```
systemctl --user restart alchemy-autobuild
```
```
sh ~/alchemy-autobuild/repo/packages/alchemy_autobuild_v0.5.8/bootstrap.sh --check
```

The last one must print `PASS: Autobuild v0.5.8 is installed and running`. What `bootstrap.sh` does is in v0.5.6's README; only the version and one more dependency are different.

On 31 Dec 2026 the service was still v0.5.6. Installing v0.5.8 brings v0.5.7 with it.

## Acceptance

`run_tests.sh` runs, against this version:

- 19 new tests. Each damages a real checkout the way a crash does and then asks for a build: the empty ref file of 31 Dec; a ref file with something else in it; the branch itself, with and without its log; a ref to an object that is not there; thirty at once; `HEAD`; `config`, empty and cut off; the index; empty object files; everything at once, found at the start; a sound checkout left alone; the last resort, its one-a-day limit, not without GitHub, and switched off; a bad setting; the printed lines; what was cut off.
- the installer's 7;
- v0.5.7's 14 runner tests;
- v0.5.6's 32 queue tests.

v0.5.7 fails 18 of the 19 new tests.

Run here on 31 Dec 2026 (Linux, Python 3.13.18, git 2.43): all pass.

## Not done, and not known

- **Not run on the build host.**
- The damage of 31 Dec is the only one of these that has been seen there. The others are made in the tests from what a crash can do to files that Git writes often; `config` is written at every sync.
- Objects that are missing below the newest commits are not looked for at each start: that takes `git fsck`, which is slow on this repository. Trouble from them ends in the last resort.
- A pack that is cut off, or `packed-refs` that cannot be read, is not mended in place. That too ends in the last resort.
- A new clone fetches every branch: several minutes and about 13 GB here. Nothing is built while it runs.
- The slots' checkouts borrow the objects of the service's checkout. After a new clone a slot that misses something is made new by v0.5.6's own repair.
- `runner.lock` still says v0.5.7: v0.5.7 writes it.
- The runner still writes `config` at every sync (v0.4.2 does). That is why `config` is on the list above. It should stop; that belongs to the v0.6.

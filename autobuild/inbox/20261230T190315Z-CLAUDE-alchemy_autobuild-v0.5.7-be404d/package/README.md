# alchemy_autobuild v0.5.7

- **Architecture:** Tom Dyer
- **Coding:** Claude (Opus 5.6), 30 Dec 2026, on top of v0.5.6 (Claude, Fable 5.2), v0.5.4 (Claude, Opus 5.6), v0.5.2 and v0.5.1 (Claude) and v0.1 to v0.5 (ChatGPT)
- **Written by:** Claude (Opus 5.6)

One runner for one root, and a checkout that puts itself right. Slots, rooms, waiting, withdrawing and all settings are v0.5.6's, which is loaded and not changed: see its README.

## What happened

Nothing was built from 29 Dec 2026 22:19 to 30 Dec 18:41 UTC. Fifty submissions waited.

- An older runner was at work beside v0.5.6, in the same checkout. Shown by: a second build of one submission six seconds after the first, committed in the service's checkout, for which v0.5.6's `queue.log` has no line; and Git locks that got in the way every few seconds until the restart at 09:55. Which version it was, and who started it, is not known.
- It left two commits that never reached GitHub. From then on `git merge --ff-only` answered 128, and was tried again about 8,000 times.
- `queue.log` had the exit status, and not what Git said.

## 1. One runner

- A runner holds `~/alchemy-autobuild/runner.lock` as long as it lives. The kernel gives the lock back when the process ends, also when it is killed.
- A runner that finds the lock held builds nothing, writes who has it to `queue.log`, and looks again. When the other one has gone, it goes on by itself.
- Versions before this one know no lock. They are found in the process list, by their script and by the root in their configuration. A runner on another root is no hindrance.
- While it waits it does not write `runner-state.json`: that is the working runner's.
- `--once` beside another runner ends with 75 and says which process is there.
- `--list-pending` beside a runner reads what that runner fetched last, and does not touch its checkout.

An older version that is started later does not know that it should wait. This one then stops starting new builds, and finishes what is in its slots.

## 2. The checkout puts itself right

When `main` cannot be brought up to date, and the reason lies in the checkout, the runner keeps what is in the way and makes `main` what GitHub has. Nothing is thrown away:

| In the way | Kept as |
|---|---|
| commits that never reached GitHub, when GitHub has moved on | tag `stray-<time>` |
| edited files | tag `stray-<time>-edits` (`git show TAG:FILE`) |
| another branch | the branch stays; the checkout goes back to `main` |
| commits on no branch | tag `stray-<time>-head`, or below the tag of the edits |
| a rebase or merge that stopped half way | its commits as above |
| files that Git does not know, where new ones must go | `~/alchemy-autobuild/strays/<time>/` |
| `index.lock` older than ten minutes, with no git process in the checkout | removed: it is empty |

`queue.log` says it: `checkout-put-right`, with what was found, what is kept and what Git said. To see them:

```
git -C ~/alchemy-autobuild/repo tag -l 'stray-*'
```

A submission whose result was in such a commit has no receipt on GitHub, so it is built again.

It does **not** act when GitHub cannot be reached, or when a lock is fresh: somebody is at work, and it looks again.

**A result that could not be sent.** When GitHub is away at the moment of a push, the result stays in the checkout. In v0.5.6 the slots then push past it, and `main` splits: the same standstill, without a second runner. Now it is sent as soon as GitHub is there (`sent-later`). Only commits that the runner wrote are sent. Somebody else's commit on this `main` is kept under a tag, and never published.

## 3. Git's own words

Every Git error has what Git wrote. The same error again is counted, and written to `queue.log` once in ten minutes, with `same_error_since`.

## Install

Wait until `packages/alchemy_autobuild_v0.5.7` is on `main` and the service's checkout has it. Then, in this order:

```
sh ~/alchemy-autobuild/repo/packages/alchemy_autobuild_v0.5.7/bootstrap.sh
```
```
systemctl --user daemon-reload
```
```
systemctl --user restart alchemy-autobuild
```
```
sh ~/alchemy-autobuild/repo/packages/alchemy_autobuild_v0.5.7/bootstrap.sh --check
```

The last one must print `PASS: Autobuild v0.5.7 is installed and running`. What `bootstrap.sh` does is in v0.5.6's README; only the version and one more dependency are different.

## Acceptance

`run_tests.sh`: 14 new tests, the installer's 7, and v0.5.6's 32 queue tests run against this version. The new ones use real runner processes, also of v0.5.2 and v0.5.4, and a real Git remote. v0.5.6 fails 13 of the 14. v0.5.4's own acceptance is not run again: its code is not changed.

## Not done, and not known

- **Not run on the build host.** Tests: Linux, Python 3.13.18, git 2.43.
- The process list shows only processes that the service's user may read. An older runner of another user is not seen.
- Agents can still write into `~/alchemy-autobuild/repo`. This version repairs what they leave when it gets in the way; it does not keep them out. For that the service needs a user of its own.

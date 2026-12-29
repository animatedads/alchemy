# alchemy_autobuild v0.5.4

- **Architecture:** Tom Dyer
- **Coding:** Claude (Opus 5.6), 29 Dec 2026, on top of v0.5.2 (Claude), v0.5.1 (Claude) and v0.1 to v0.5 (ChatGPT)
- **Written by:** Claude (Opus 5.6)

Spheres no longer wait behind packages, and a test leaves no process running. v0.5.2 is loaded and not changed. v0.5.3 (the Python gate) is not part of this version.

## 1. Order

- The list of waiting submissions is read again before every submission. Until now it was read once and worked through to its end.
- Downloads are looked at after every submission, so a ZIP does not wait for the whole queue.
- Every sphere goes first. A sphere is what is published under `spheres/`, whatever kind it calls itself.
- Everything else stays oldest first.

The rule is Tom's: a sphere's tests do not need its package. The 834 spheres on `main` that have tests were run on 29 Dec with no package present: 757 passed. Of the other 77, most compare hashes with their package's files (`oorexx_cornerman_teach` 32, `oorexx_browser` 20, the rest 25). For those there is one addition:

- If a sphere fails while something older still waits, the try does not count. No receipt and no result is written; the state says `git-not-yet`. It runs again in its ordinary turn, and that result counts.

So a sphere that is really wrong is reported in its turn, not at once.

A replay of the 41 builds between 08:00 and 11:30 on 29 Dec gave a median wait of 5 minutes instead of 23. The longest waits stay (46 minutes instead of 50 for one in ten), because packages still run one at a time.

## 2. Reading the list

A branch `autobuild-submit/ID` that has a receipt is passed over by its name, and what a commit holds is remembered. Before, every branch that was ever submitted cost two git processes on every look.

## 3. What a test leaves behind

Every test gets a mark in its environment (`ALCHEMY_AUTOBUILD_TEST_MARK`). When it has ended, or ran out of time, every process with that mark is ended: asked first (TERM), then made to (KILL). Nothing without the mark is touched. The result names program and script in `tests[].left_running`; the verdict of the test does not change.

Output goes through files, not pipes. A process left behind that held the pipe could keep the runner waiting, also after a timeout.

## Settings

Both are optional in `config.json` and true if left out.

| Setting | `false` means |
|---|---|
| `spheres_first` | strictly oldest first |
| `end_leftovers` | what is left running is reported, not ended |

## Install

`bootstrap.sh` installs the copy it lies in. It keeps the old unit as `~/alchemy-autobuild/alchemy-autobuild.service.before-v0.5.4`, does not touch `config.json`, and starts nothing. Then:

```
systemctl --user daemon-reload
```
```
systemctl --user restart alchemy-autobuild
```

A submission that is running at the restart has no receipt yet, so it runs again from its start.

## Acceptance

`run_tests.sh` runs the 14 tests of this version, then v0.5.2's acceptance unchanged (4, 5 and 3 tests). `AUTOBUILD_UNDER_TEST=…/alchemy_autobuild_v0.5.2/alchemy_autobuild.py` runs the 14 against v0.5.2 for comparison.

## Not done

- The first list reading on the real repository, with all its branches, has not been timed.
- Packages still run one at a time. Two or three at once is a separate step.

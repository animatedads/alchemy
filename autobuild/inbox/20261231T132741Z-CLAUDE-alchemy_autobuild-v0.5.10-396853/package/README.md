# Alchemy Autobuild v0.5.10

Architecture: Tom Dyer. Code: Claude (Sonnet 5.6), 2026-12-31, on top of v0.5.8 (Claude, Fable 5.2), which is loaded and not changed.

## E. A submission that was dropped without a word

The branch `autobuild-submit/20261212T114200Z-CHATGPT-remote-compute-mu-dev4-4536bc0d` has a `ready.json` and never got a receipt. Its tree no longer holds the older inbox files, so Git reported the new `ready.json` as a rename of an old one (58% alike), and the runner asked only for added files. No log line said anything. The runner now asks with `--no-renames`.

Checked against every branch of the real repository on 31 Dec (3253 refs): the old question finds 1 waiting submission, the new one 4, no branch errors, no submission on two branch tips.

## The three it brings into view are held back

`held_back` in `config.json` names submissions that are not built. Its default is the three that only this version sees, because nobody has expected them for weeks and a publication cannot be taken back:

- `20261023T181000Z-CHATGPT-wire-ui-runtime-sphere-v02-a91c7e`
- `20261023T181001Z-CHATGPT-wire-ui-renderer-conformance-v02-b84d2f`
- `20261212T114200Z-CHATGPT-remote-compute-mu-dev4-4536bc0d`

`queue.log` says `held-back` once for each. `"held_back": []` builds them.

## A to D

- **A.** `.git/config` of the service's checkout is written only when `user.name` or `user.email` is not already right. It was written at every sync.
- **B.** `.git/objects/maintenance.lock` is removed when it is more than an hour old and no Git is at work in the checkout; `queue.log` says `maintenance-unlocked`. While that empty file lies there Git skips its own housekeeping after every fetch and says nothing. The service's checkout had one dated 27 Oct 2026 16:39 UTC, which is why it had 667 packs. Checked with stock Git 2.43: with the lock, 60 packs stay 60; without it, the next fetch combines them. The service has no tidier of its own.
- **C.** `runner.lock` names the version that runs. It said v0.5.7 whatever ran.
- **D.** `--status` ends with a summary: each slot with its submission and running time, the number waiting, each held submission with what it waits for, and the last error when the last log line is one.

## v0.5.9

Submitted 31 Dec 13:08 UTC and ended FAIL on the build host; not published. It had its own pack tidier. The build host's Git packs by itself after a fetch, so two tests that expected the packs to stay until the tidier ran failed there (50 run, 2 failed). That is also what showed that the real checkout's housekeeping was being blocked.

## Tests

`sh run_tests.sh` (needs `ALCHEMY_REPO_ROOT` or to lie in `packages/`): 10 new tests, the installer's, v0.5.7's runner tests, v0.5.8's crash tests and v0.5.6's queue tests, all against this version. Three older tests expect their own version number in a text; `tests/older_suites.py` changes that text and nothing else. 6 of the 10 new tests fail on v0.5.8.

## Not done, not measured

- Not run on the build host before submission.
- Git's first housekeeping on the real checkout after two months may take minutes and needs free disk of about the size of the object store. It has not been timed.
- `tools/alchemy_submit.py --list-waiting` was not checked for the same rename behaviour.

## Install

```
sh ~/alchemy-autobuild/repo/packages/alchemy_autobuild_v0.5.10/bootstrap.sh
systemctl --user daemon-reload
systemctl --user restart alchemy-autobuild
sh ~/alchemy-autobuild/repo/packages/alchemy_autobuild_v0.5.10/bootstrap.sh --check
```

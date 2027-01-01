# Changelog

## 0.8 (2027-01-01)
- `autobuild.current-state`: v0.5.10 is installed and running; lock removed; Git's housekeeping not yet seen to end.
- Correction: the pack count was 1346, not 667. The 667 came from a truncated directory listing (Claude's error).

Architecture: Tom Dyer. This sphere version: Claude (Sonnet 5.6).

## 0.7 (2026-12-31)
- New article `autobuild.v06-specification`: what a flat rewrite must keep, and the questions open. A proposal; nothing built.

Architecture: Tom Dyer. This sphere version: Claude (Sonnet 5.6).

## 0.6 (2026-12-31)
- New article for Autobuild v0.5.10: `autobuild.housekeeping`.
- `autobuild.failure-modes`: failure 11 (a stale maintenance.lock, 667 packs) and 12 (submissions dropped as renames).
- `autobuild.current-state` replaced: the service runs v0.5.8; v0.5.10 is on main and not installed; v0.5.9 failed.
- `autobuild.operations` rewritten: it still named v0.5.1 paths.

Architecture: Tom Dyer. Coding (autobuild v0.5.9, v0.5.10) and this sphere version: Claude (Sonnet 5.6).

## 0.5 (2026-12-31)
- New article for Autobuild v0.5.8: `autobuild.crash-damage`, with the repair by hand for older versions.
- `autobuild.failure-modes`: failure 10, an empty ref file after the build host went down, 57 minutes without a build.
- `autobuild.current-state` replaced: the service runs v0.5.6; v0.5.7 is on main and not installed; v0.5.8 is submitted.

Architecture: Tom Dyer. Coding (autobuild v0.5.8) and this sphere version: Claude (Fable 5.2).

## 0.4 (2026-12-30)
- New article for Autobuild v0.5.7: `autobuild.one-runner`, with the repair by hand for older versions.
- `autobuild.failure-modes`: failure 9, two runners in one checkout, 20 hours without a build.
- `autobuild.current-state` replaced: the service runs v0.5.6; v0.5.7 is submitted and not installed.

Architecture: Tom Dyer. Coding (autobuild v0.5.7) and this sphere version: Claude (Opus 5.6).

## 0.3 (2026-12-29)
- `autobuild.failure-modes`: failure 8, the v0.5.4 install that left v0.5.2 running (a drop-in set the command
  again), and the two rules that follow from it.
- `autobuild.current-state` replaced: the service runs v0.5.4; v0.5.5 and v0.5.6 wait in the queue; install v0.5.6.
- The three v0.5.5 articles now cite the files of v0.5.6 (the same runner, with the installer corrected).

Architecture: Tom Dyer. Coding (autobuild v0.5.6) and this sphere version: Claude (Fable 5.2).

## 0.2 (2026-12-29)
- New articles for Autobuild v0.5.5: `autobuild.slots-and-rooms` (three builds at once, each isolated; a FAIL
  comes only from a run alone), `autobuild.what-waits-for-what` (a submission that needs another one in the
  queue is held), `autobuild.withdraw` (taking a waiting submission out of the line).
- `autobuild.current-state` replaced: the service is running and writing receipts; v0.5.4 is on main, v0.5.5 is
  submitted and not installed.
- The other articles are v0.1's, unchanged. `autobuild.operations` still names v0.5.1 paths; the commands are
  the same with the installed version's folder.

Architecture: Tom Dyer. Coding (autobuild v0.5.5) and this sphere version: Claude (Fable 5.2).

## 0.1 (2026-10-24)
- First sphere for Alchemy Autobuild: start-here, current state, Git and ZIP submission, integration.json
  contract, evidence and receipts, failure history, operations.
- Every article carries machine-resolvable provenance (file SHA-256 and line range on main).
- Records a new finding: autobuild extracts packages with Python zipfile, which drops execute bits.

Architecture: Tom Dyer. Coding (autobuild v0.1-v0.5): ChatGPT; v0.5.1 and this sphere: Claude (Opus 5.5).

# Changes

## v0.1-dev2, 1 January 2027
Architecture: Tom Dyer. Code: Claude (Opus 5.6).
- **Mended:** the clock. Times had 10 digits and were compared with the 9 that ooRexx starts with, so key-wait, idle times and the minute of a looked-up name were wrong by up to 10 seconds. Found by the test that the browser lane asked for: a name that answers with a public address first and a private one next.
- **Mended:** `env.sh` left short names such as `T` behind, and so changed those of the script that read it. It leaves nothing now.
- **Changed:** `passKeys` is off until it is set (browser lane, REQ-00018255).
- New for an MI: `xtp-wire`, `xtp-peer`, `include`, `name=value`, `bin/check.rex`; the log is two files of 5 MB at most.
- Uses oorexx_browser_v0.1-dev33.

## v0.1-dev1, 31 December 2026
First version. Architecture: Tom Dyer. Code: Claude (Opus 5.6). Faults found by its own tests on the way: a wait that nothing woke (`guard on when` looks again only when a variable gets a value, not when a directory changes), a stop that a second signal broke off, and a value kept in `result`.

Its first Autobuild run (20261231T212951Z) failed on one check of 22 in `test_browser`: the test named a CA file that only Debian has. The test makes its own certificate now.

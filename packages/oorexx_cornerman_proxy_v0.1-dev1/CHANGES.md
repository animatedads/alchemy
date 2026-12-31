# Changes

## v0.1-dev1, 31 December 2026
First version. Architecture: Tom Dyer. Code: Claude (Opus 5.6). Faults found by its own tests on the way: a wait that nothing woke (`guard on when` looks again only when a variable gets a value, not when a directory changes), a stop that a second signal broke off, and a value kept in `result`.

Its first Autobuild run (20261231T212951Z) failed on one check of 22 in `test_browser`: the test named a CA file that only Debian has. The test makes its own certificate now.

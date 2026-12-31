# Changes

## v0.1-dev1, 31 December 2026
First version. Architecture: Tom Dyer. Code: Claude (Opus 5.6). Faults found by its own tests on the way: a wait that nothing woke (`guard on when` looks again only when a variable gets a value, not when a directory changes), a stop that a second signal broke off, and a value kept in `result`.

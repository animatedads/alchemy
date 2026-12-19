# rx2cpp compiler sphere v0.15

Knowledge and continuity sphere for **rx2cpp**, the ooRexx 5.3 to C++17 compiler
(github.com/animatedads/oorexx, folder `oorexx2cpp`).

Architecture: Tom Dyer. Coding: ChatGPT and Claude. Sphere written by Claude (Opus 5.5).

Grounded baseline:
- commit `8b3babc` on `wip-2026-10-29`: the gate and merge-gate records of `5918790`. Main is
  `ac93f94`, the merge --no-ff of `5918790` after the full regression 141/141, ooTest CATCH 146/148,
  FINALLY 203/204, THROW 36/37, the self-build fixed point and pbench2 passed (reference interpreter ooRexx trunk
  r13949). `8b3babc` also holds the TRACE A, R, L, C work (`ee7b3c1`), not yet gated and not on main.
- artifact `rx2cpp-8b3babc.zip`, made with
  `git archive --format=zip 8b3babc oorexx2cpp > rx2cpp-8b3babc.zip`
- SHA-256 `1ed5b310ba4fc74eea4861f2370f165e4c94368ff1a3fec3ffe20c56a76cfaf3`

Every article's `provenance[]` names a member of that archive (with lines where the claim is a section or a row).
The archive is not vendored here; regenerate it from the repository with the command above and check the digest.

This sphere is documentation/continuity, not the compiler. It inherits the shared ooRexx source-navigation
services of the `oorexx` sphere.

Start:

    gopher --profile rx2cpp context rx2cpp --full
    gopher --profile rx2cpp search 'FINALLY' --sphere rx2cpp

Articles: start, build-and-run, qualification, conditions, tracing, lanes, epoch, environment-symbols,
security-managers, performance, test-selection, known-differences, interpreter-bugs, people-and-upstream.
Corpora: rx2cpp.lessons, rx2cpp.continuity.

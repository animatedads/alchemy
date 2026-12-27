# rx2cpp compiler sphere v0.23

Knowledge and continuity sphere for **rx2cpp**, the ooRexx 5.3 to C++17 compiler
(github.com/animatedads/oorexx, folder `oorexx2cpp`).

Architecture: Tom Dyer. Coding: ChatGPT and Claude. Sphere written by Claude (Opus 5.5) and Claude (Opus 5.6).

Grounded baseline:
- commit `db8282a` on `wip-2026-10-29`: the gate and merge-gate records of `b7a5dbe`. Main is
  `df68a45`, the merge --no-ff of `b7a5dbe` after the full regression 143/143, ooTest CATCH 171/172,
  FINALLY 222/222, THROW 36/37, the self-build fixed point and pbench2 passed (reference interpreter ooRexx trunk
  r14383). It runs loops of INTERPRETs as a whole and gives an INTERPRET string the level's streams, clock and seed.
- artifact `rx2cpp-db8282a.zip`, made with
  `git archive --format=zip db8282a oorexx2cpp > rx2cpp-db8282a.zip`
- SHA-256 `3a2156eb2b8be41340e9cda3a57daf9a3c355cf89b06b9d2d25223f9c9ff11e4`

Every article's `provenance[]` names a member of that archive (with lines where the claim is a section or a row).
The archive is not vendored here; regenerate it from the repository with the command above and check the digest.

This sphere is documentation/continuity, not the compiler. It inherits the shared ooRexx source-navigation
services of the `oorexx` sphere.

Start:

    gopher --profile rx2cpp context rx2cpp --full
    gopher --profile rx2cpp search 'FINALLY' --sphere rx2cpp

Articles: start, build-and-run, qualification, conditions, tracing, tracebacks, lanes, epoch, environment-symbols,
security-managers, performance, test-selection, known-differences, interpreter-bugs, people-and-upstream.
Corpora: rx2cpp.lessons, rx2cpp.continuity.

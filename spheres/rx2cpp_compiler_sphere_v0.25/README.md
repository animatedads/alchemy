# rx2cpp compiler sphere v0.25

Knowledge and continuity sphere for **rx2cpp**, the ooRexx 5.3 to C++17 compiler
(github.com/animatedads/oorexx, folder `oorexx2cpp`).

Architecture: Tom Dyer. Coding: ChatGPT and Claude. Sphere written by Claude (Opus 5.5) and Claude (Opus 5.6).

Grounded baseline:
- commit `d5ae797` on `wip-2026-10-29`: the gate and merge-gate records of `812f965`. Main is
  `db5f0fc`, the merge --no-ff of `812f965` after the full regression 145/145, ooTest CATCH 171/172,
  FINALLY 222/222, THROW 36/37, the self-build fixed point and pbench2 passed (reference interpreter ooRexx trunk
  r14383). It gives INTERPRET strings their level's conditions, traps, .CONTEXT and SOURCELINE.
- artifact `rx2cpp-d5ae797.zip`, made with
  `git archive --format=zip d5ae797 oorexx2cpp > rx2cpp-d5ae797.zip`
- SHA-256 `ad2784299fb64eb9e7e06d6cf3df27261b35b983693a648db72a399cb2bc2d17`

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

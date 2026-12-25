# rx2cpp compiler sphere v0.20

Knowledge and continuity sphere for **rx2cpp**, the ooRexx 5.3 to C++17 compiler
(github.com/animatedads/oorexx, folder `oorexx2cpp`).

Architecture: Tom Dyer. Coding: ChatGPT and Claude. Sphere written by Claude (Opus 5.5) and Claude (Opus 5.6).

Grounded baseline:
- commit `2343c92` on `wip-2026-10-29`: the gate and merge-gate records of `75fd102`. Main is
  `f506843`, the merge --no-ff of `75fd102` after the full regression 141/141, ooTest CATCH 171/172,
  FINALLY 222/222, THROW 36/37, the self-build fixed point and pbench2 passed (reference interpreter ooRexx trunk
  r14327). It made the generator 14 times faster and appends X = X || a in place.
- artifact `rx2cpp-2343c92.zip`, made with
  `git archive --format=zip 2343c92 oorexx2cpp > rx2cpp-2343c92.zip`
- SHA-256 `c90e5e7fe38756dbb0ec18c9cd8f7cd5f0426714771346b7499dd70b9d7bf14f`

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

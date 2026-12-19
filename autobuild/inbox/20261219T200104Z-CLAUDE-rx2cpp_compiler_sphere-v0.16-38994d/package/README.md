# rx2cpp compiler sphere v0.16

Knowledge and continuity sphere for **rx2cpp**, the ooRexx 5.3 to C++17 compiler
(github.com/animatedads/oorexx, folder `oorexx2cpp`).

Architecture: Tom Dyer. Coding: ChatGPT and Claude. Sphere written by Claude (Opus 5.5).

Grounded baseline:
- commit `66cc5a4` on `wip-2026-10-29`: the gate and merge-gate records of `fee227f`. Main is
  `cb8fbe3`, the merge --no-ff of `fee227f` after the full regression 141/141, ooTest CATCH 170/172,
  FINALLY 218/222, THROW 36/37, the self-build fixed point and pbench2 passed (reference interpreter ooRexx trunk
  r14150). It brought TRACE A, R, L, C (`ee7b3c1`) to main.
- artifact `rx2cpp-66cc5a4.zip`, made with
  `git archive --format=zip 66cc5a4 oorexx2cpp > rx2cpp-66cc5a4.zip`
- SHA-256 `0fc515d15067b032ce8e0e06961c8804d1fc16e60d1409f42e4cd7cf973c2679`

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

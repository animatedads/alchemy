# rx2cpp compiler sphere v0.13

Knowledge and continuity sphere for **rx2cpp**, the ooRexx 5.3 to C++17 compiler
(github.com/animatedads/oorexx, folder `oorexx2cpp`).

Architecture: Tom Dyer. Coding: ChatGPT and Claude. Sphere written by Claude (Opus 5.5).

Grounded baseline:
- commit `9324197` on `wip-2026-10-29`: the gate and merge-gate records of `9e52944`; its code is
  main `71335f0` (merge --no-ff of `9e52944` after the full regression 141/141, ooTest CATCH 146/148,
  FINALLY 203/204, THROW 36/37, the self-build fixed point and pbench2 passed; reference interpreter ooRexx trunk r13929)
- artifact `rx2cpp-9324197.zip`, made with
  `git archive --format=zip 9324197 oorexx2cpp > rx2cpp-9324197.zip`
- SHA-256 `7fe22ab5775b07a71a056ab237d6bff43cd48fda6938d4074ae2475cc35281bc`

Every article's `provenance[]` names a member of that archive (with lines where the claim is a section or a row).
The archive is not vendored here; regenerate it from the repository with the command above and check the digest.

This sphere is documentation/continuity, not the compiler. It inherits the shared ooRexx source-navigation
services of the `oorexx` sphere.

Start:

    gopher --profile rx2cpp context rx2cpp --full
    gopher --profile rx2cpp search 'FINALLY' --sphere rx2cpp

Articles: start, build-and-run, qualification, conditions, lanes, epoch, environment-symbols, security-managers,
performance, test-selection, known-differences, interpreter-bugs, people-and-upstream.
Corpora: rx2cpp.lessons, rx2cpp.continuity.

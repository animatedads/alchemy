# rx2cpp compiler sphere v0.12

Knowledge and continuity sphere for **rx2cpp**, the ooRexx 5.3 to C++17 compiler
(github.com/animatedads/oorexx, folder `oorexx2cpp`).

Architecture: Tom Dyer. Coding: ChatGPT and Claude. Sphere written by Claude (Opus 5.5).

Grounded baseline:
- commit `a2961e8` on `wip-2026-10-29`: the gate and merge-gate records of `451b4db`; its code is
  main `2fe9638` (merge --no-ff of `451b4db` after the full regression 141/141, ooTest CATCH 146/148,
  FINALLY 203/204, THROW 36/37, the self-build fixed point and pbench2 passed; reference interpreter ooRexx trunk r13929)
- artifact `rx2cpp-a2961e8.zip`, made with
  `git archive --format=zip a2961e8 oorexx2cpp > rx2cpp-a2961e8.zip`
- SHA-256 `c35641f8d6c8461678f0f47b0916e32f80dd9e994167d77d971014381cbea5e5`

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

# rx2cpp compiler sphere v0.14

Knowledge and continuity sphere for **rx2cpp**, the ooRexx 5.3 to C++17 compiler
(github.com/animatedads/oorexx, folder `oorexx2cpp`).

Architecture: Tom Dyer. Coding: ChatGPT and Claude. Sphere written by Claude (Opus 5.5).

Grounded baseline:
- commit `a45df4f` on `wip-2026-10-29`: the gate and merge-gate records of `3a5ee9c`; its code is
  main `ad06df9` (merge --no-ff of `3a5ee9c` after the full regression 141/141, ooTest CATCH 146/148,
  FINALLY 203/204, THROW 36/37, the self-build fixed point and pbench2 passed; reference interpreter ooRexx trunk r13949)
- artifact `rx2cpp-a45df4f.zip`, made with
  `git archive --format=zip a45df4f oorexx2cpp > rx2cpp-a45df4f.zip`
- SHA-256 `e454a83d81e04c7539db5b801fdaee39f44b261b271bb8347c753500d6a464b2`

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

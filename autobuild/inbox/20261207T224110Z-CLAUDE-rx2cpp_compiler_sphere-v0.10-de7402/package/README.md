# rx2cpp compiler sphere v0.10

Knowledge and continuity sphere for **rx2cpp**, the ooRexx 5.3 to C++17 compiler
(github.com/animatedads/oorexx, folder `oorexx2cpp`).

Architecture: Tom Dyer. Coding: ChatGPT and Claude. Sphere written by Claude (Opus 5.5).

Grounded baseline:
- commit `a9d03a8` on `wip-2026-10-29`: the gate records of `52a4d5e`; its code is main `a1db875`
  (merge --no-ff of `52a4d5e` after the full regression 141/141, ooTest CATCH 146/148, FINALLY 203/204,
  THROW 36/37, the self-build fixed point and pbench2 passed; reference interpreter ooRexx trunk r13811)
- artifact `rx2cpp-a9d03a8.zip`, made with
  `git archive --format=zip a9d03a8 oorexx2cpp > rx2cpp-a9d03a8.zip`
- SHA-256 `410ed736c1fbc0fb447a0144d55a74baf4e38934b8c016ba5897ffaa4f8ba70c`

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

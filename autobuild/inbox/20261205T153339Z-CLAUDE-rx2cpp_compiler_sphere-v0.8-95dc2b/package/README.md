# rx2cpp compiler sphere v0.8

Knowledge and continuity sphere for **rx2cpp**, the ooRexx 5.3 to C++17 compiler
(github.com/animatedads/oorexx, folder `oorexx2cpp`).

Architecture: Tom Dyer. Coding: ChatGPT and Claude. Sphere written by Claude (Opus 5.5).

Grounded baseline:
- commit `7fb560e` on `wip-2026-10-29`: the gate records of `0286bf6`; its code is main `d511d6e`
  (merge --no-ff of `0286bf6` after the full regression 141/141, ooTest CATCH 146/148, FINALLY 200/204,
  THROW 36/37, the self-build fixed point and pbench2 passed; reference interpreter ooRexx trunk r13811)
- artifact `rx2cpp-7fb560e.zip`, made with
  `git archive --format=zip 7fb560e oorexx2cpp > rx2cpp-7fb560e.zip`
- SHA-256 `561989633afcd2f3f82e6fe909f219d26b6adf4da6acd60a114e9824e91a99bc`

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

# rx2cpp compiler sphere v0.22

Knowledge and continuity sphere for **rx2cpp**, the ooRexx 5.3 to C++17 compiler
(github.com/animatedads/oorexx, folder `oorexx2cpp`).

Architecture: Tom Dyer. Coding: ChatGPT and Claude. Sphere written by Claude (Opus 5.5) and Claude (Opus 5.6).

Grounded baseline:
- commit `c31cf5b` on `wip-2026-10-29`: the gate and merge-gate records of `f79d9f7`. Main is
  `3d7b113`, the merge --no-ff of `f79d9f7` after the full regression 142/142, ooTest CATCH 171/172,
  FINALLY 222/222, THROW 36/37, the self-build fixed point and pbench2 passed (reference interpreter ooRexx trunk
  r14383). It made calls on the hot paths cheaper, compiles DO WITH and raises NOSTRING for a built-in's arguments.
- artifact `rx2cpp-c31cf5b.zip`, made with
  `git archive --format=zip c31cf5b oorexx2cpp > rx2cpp-c31cf5b.zip`
- SHA-256 `f5a0f8d6e31fdf11a271d733281c6ef4a0e783b6943d2b2bbc2672a13af29be8`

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

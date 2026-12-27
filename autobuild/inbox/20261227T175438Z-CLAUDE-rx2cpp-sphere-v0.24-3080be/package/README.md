# rx2cpp compiler sphere v0.24

Knowledge and continuity sphere for **rx2cpp**, the ooRexx 5.3 to C++17 compiler
(github.com/animatedads/oorexx, folder `oorexx2cpp`).

Architecture: Tom Dyer. Coding: ChatGPT and Claude. Sphere written by Claude (Opus 5.5) and Claude (Opus 5.6).

Grounded baseline:
- commit `d555918` on `wip-2026-10-29`: the gate and merge-gate records of `6a64653`. Main is
  `b96f403`, the merge --no-ff of `6a64653` after the full regression 144/144, ooTest CATCH 171/172,
  FINALLY 222/222, THROW 36/37, the self-build fixed point and pbench2 passed (reference interpreter ooRexx trunk
  r14383). It makes single INTERPRETs and trapped errors cheap and shares exposed variables with INTERPRET strings.
- artifact `rx2cpp-d555918.zip`, made with
  `git archive --format=zip d555918 oorexx2cpp > rx2cpp-d555918.zip`
- SHA-256 `da4586b35dbb7597166437ac2defd6ea072b1f529974fcc541e08dc27a9e1ce5`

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

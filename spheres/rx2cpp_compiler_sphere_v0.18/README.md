# rx2cpp compiler sphere v0.18

Knowledge and continuity sphere for **rx2cpp**, the ooRexx 5.3 to C++17 compiler
(github.com/animatedads/oorexx, folder `oorexx2cpp`).

Architecture: Tom Dyer. Coding: ChatGPT and Claude. Sphere written by Claude (Opus 5.5) and Claude (Opus 5.6).

Grounded baseline:
- commit `4dc0e53` on `wip-2026-10-29`: the gate and merge-gate records of `f6ca550`. Main is
  `81849f2`, the merge --no-ff of `f6ca550` after the full regression 141/141, ooTest CATCH 171/172,
  FINALLY 222/222, THROW 36/37, the self-build fixed point and pbench2 passed (reference interpreter ooRexx trunk
  r14244). It gave errors in compiled code the interpreter's tracebacks.
- artifact `rx2cpp-4dc0e53.zip`, made with
  `git archive --format=zip 4dc0e53 oorexx2cpp > rx2cpp-4dc0e53.zip`
- SHA-256 `f985f67ed5accaa5153c1d3abb7049291b202f4e0f9a201bc62cf8d5e7186313`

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

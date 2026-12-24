# rx2cpp compiler sphere v0.19

Knowledge and continuity sphere for **rx2cpp**, the ooRexx 5.3 to C++17 compiler
(github.com/animatedads/oorexx, folder `oorexx2cpp`).

Architecture: Tom Dyer. Coding: ChatGPT and Claude. Sphere written by Claude (Opus 5.5) and Claude (Opus 5.6).

Grounded baseline:
- commit `c2defaf` on `wip-2026-10-29`: the gate and merge-gate records of `5b459c2`. Main is
  `940b575`, the merge --no-ff of `5b459c2` after the full regression 141/141, ooTest CATCH 171/172,
  FINALLY 222/222, THROW 36/37, the self-build fixed point and pbench2 passed (reference interpreter ooRexx trunk
  r14327). It made an unknown message NOMETHOD for the code that traps it.
- artifact `rx2cpp-c2defaf.zip`, made with
  `git archive --format=zip c2defaf oorexx2cpp > rx2cpp-c2defaf.zip`
- SHA-256 `1e1c05c9ed4b8bff1372a2991f2a0cd7d3366a5c5f25aa80c892e52e5cf8e972`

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

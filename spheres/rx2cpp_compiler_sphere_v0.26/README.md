# rx2cpp compiler sphere v0.26

Knowledge and continuity sphere for **rx2cpp**, the ooRexx 5.3 to C++17 compiler
(github.com/animatedads/oorexx, folder `oorexx2cpp`).

Architecture: Tom Dyer. Coding: ChatGPT and Claude. Sphere written by Claude (Opus 5.5) and Claude (Opus 5.6).

Grounded baseline:
- commit `59dab41` on `wip-2026-10-29`: the gate and merge-gate records of `5fc97a8`. Main is
  `917a1da`, the merge --no-ff of `5fc97a8` after the full regression 146/146, ooTest CATCH 171/172,
  FINALLY 222/222, THROW 36/37, the self-build fixed point and pbench2 passed (reference interpreter ooRexx trunk
  r14383). RAISE PROPAGATE takes its operands; a RAISE reaches an interpreted caller.
- artifact `rx2cpp-59dab41.zip`, made with
  `git archive --format=zip 59dab41 oorexx2cpp > rx2cpp-59dab41.zip`
- SHA-256 `313a3a48bb6cf281c6e092370a9eeea7d56a82d919a80ed262a5ec5e5a25711b`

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

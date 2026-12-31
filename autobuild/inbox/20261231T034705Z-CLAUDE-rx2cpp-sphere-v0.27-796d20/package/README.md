# rx2cpp compiler sphere v0.27

Knowledge and continuity sphere for **rx2cpp**, the ooRexx 5.3 to C++17 compiler
(github.com/animatedads/oorexx, folder `oorexx2cpp`).

Architecture: Tom Dyer. Coding: ChatGPT and Claude. Sphere written by Claude (Opus 5.5) and Claude (Opus 5.6).

Grounded baseline:
- commit `bd690ab9` on `wip-2026-10-29`: the gate and merge-gate records of `3066ae3`. Main is
  `b150cf41`, the merge --no-ff of `3066ae3` after the full regression 146/146, ooTest CATCH 171/172,
  FINALLY 222/222, THROW 36/37, the self-build fixed point and pbench2 passed (reference interpreter ooRexx trunk
  r14482). .CONTEXT works as a value; STACKFRAMES has compiled activations.
- artifact `rx2cpp-bd690ab9.zip`, made with
  `git archive --format=zip bd690ab9 oorexx2cpp > rx2cpp-bd690ab9.zip`
- SHA-256 `598c7ad640b57179dd41d52f61a8209f847972ab444ce587d9468f104ac5ab64`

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

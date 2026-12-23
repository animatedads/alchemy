# rx2cpp compiler sphere v0.17

Knowledge and continuity sphere for **rx2cpp**, the ooRexx 5.3 to C++17 compiler
(github.com/animatedads/oorexx, folder `oorexx2cpp`).

Architecture: Tom Dyer. Coding: ChatGPT and Claude. Sphere written by Claude (Opus 5.5).

Grounded baseline:
- commit `5b81b02` on `wip-2026-10-29`: the gate and merge-gate records of `a2e20a3`. Main is
  `93b277c`, the merge --no-ff of `a2e20a3` after the full regression 141/141, ooTest CATCH 170/172,
  FINALLY 218/222, THROW 36/37, the self-build fixed point and pbench2 passed (reference interpreter ooRexx trunk
  r14244). It ported trunk r14151-r14244 (PARSE <n) and gave compiled code error 11.1 for a deep recursion.
- artifact `rx2cpp-5b81b02.zip`, made with
  `git archive --format=zip 5b81b02 oorexx2cpp > rx2cpp-5b81b02.zip`
- SHA-256 `2e756e8877d851bf54ac8ed72232ed7e15a0a8660a2757e30a7e02fc7b9b3296`

Every article's `provenance[]` names a member of that archive (with lines where the claim is a section or a row).
The archive is not vendored here; regenerate it from the repository with the command above and check the digest.

This sphere is documentation/continuity, not the compiler. It inherits the shared ooRexx source-navigation
services of the `oorexx` sphere.

Start:

    gopher --profile rx2cpp context rx2cpp --full
    gopher --profile rx2cpp search 'FINALLY' --sphere rx2cpp

Articles: start, build-and-run, qualification, conditions, tracing, lanes, epoch, environment-symbols,
security-managers, performance, test-selection, known-differences, interpreter-bugs, people-and-upstream.
Corpora: rx2cpp.lessons, rx2cpp.continuity.

# rx2cpp compiler sphere v0.28

Knowledge and continuity sphere for **rx2cpp**, the ooRexx 5.3 to C++17 compiler
(github.com/animatedads/oorexx, folder `oorexx2cpp`).

Architecture: Tom Dyer. Coding: ChatGPT and Claude. Sphere written by Claude (Opus 5.5) and Claude (Opus 5.6).

**Branch work, not on main:** branch `wip-2026-10-29` is at commit `682c324e` (records `ee63e78c`) and is NOT merged
to main. Its gate ran against ooRexx trunk r14504 and passed. See article `rx2cpp.branch-work`, whose provenance is the
second archive `rx2cpp-ee63e78c.zip` (SHA-256 `d353485ca9f48823b15883f242e718227dc863a5ab188e1142edfe3fc77fc32a`,
`git archive --format=zip ee63e78c oorexx2cpp`).

Grounded baseline (main):
- commit `bd690ab9` on `wip-2026-10-29`: the gate and merge-gate records of `3066ae3`. Main is
  `b150cf41`, the merge --no-ff of `3066ae3` after the full regression 146/146, ooTest CATCH 171/172,
  FINALLY 222/222, THROW 36/37, the self-build fixed point and pbench2 passed (reference interpreter ooRexx trunk
  r14482). .CONTEXT works as a value; STACKFRAMES has compiled activations.
- artifact `rx2cpp-bd690ab9.zip`, made with
  `git archive --format=zip bd690ab9 oorexx2cpp > rx2cpp-bd690ab9.zip`
- SHA-256 `598c7ad640b57179dd41d52f61a8209f847972ab444ce587d9468f104ac5ab64`

Every other article's `provenance[]` names a member of that archive (with lines where the claim is a section or a row).
The archive is not vendored here; regenerate it from the repository with the command above and check the digest.

This sphere is documentation/continuity, not the compiler. It inherits the shared ooRexx source-navigation
services of the `oorexx` sphere.

Start:

    gopher --profile rx2cpp context rx2cpp --full
    gopher --profile rx2cpp search 'FINALLY' --sphere rx2cpp

Articles: start, branch-work, build-and-run, qualification, conditions, tracing, tracebacks, lanes, epoch, environment-symbols,
security-managers, performance, test-selection, known-differences, interpreter-bugs, people-and-upstream.
Corpora: rx2cpp.lessons, rx2cpp.continuity.

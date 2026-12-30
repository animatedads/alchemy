# Rexxmas security manager: time budget (prepared, not merged)

Architecture Tom Dyer; code Muse (Meta Muse), 22 Dec 2026.
Prepared after the hostile-PAC comparison with QuickJS: the
100,000-iteration loop budget took ~21s to exhaust, too
generous against a 10s proxy timeout, and its cost depends on
the loop body. This adds a wall-clock budget to
JSSecurityManager. Nothing here is merged into the main
engine tree or submitted anywhere.

## API

    manager~setTimeLimit(2)   -- seconds per window, fractions ok
    -- or .JSSecurityManager~new(dir with "timeLimit")
    -- 0 = no time budget (default; unchanged semantics)

The window arms on the first examined call or loop iteration
after construction or resetCounts, so a resident host that
resets per query gives each query its own allowance. Checked
every 128 loop iterations and every 128 examined calls.
report gains timeLimitSeconds and windowElapsedSeconds.
Denials name themselves and go in the ledger once:
"RangeError: SecurityManager: time budget of 2 seconds
exhausted (2.085 seconds elapsed)".

Clock is .DateTime ticks+microseconds, not time("E"): that
timer belongs to the host program.

## Verified (this machine, ooRexx 5.3.0)

- tests/test_security.rex PASS, 34 asserts (6 new: runaway
  loop stopped at a 0.5s limit in 0.55s, named in the error,
  report elapsed, resetCounts rearms, limit 0 restores).
- run-pac.rex hostile.pac.js with setTimeLimit(2): all four
  queries stopped at 2.00-2.09s each, resident process alive
  and answering the next query. Compare qjs on linux-2:
  99.9% CPU, 4.5 minutes and counting, external kill only.
- run-pac.rex proxy-test.pac.js: unchanged answers, 1-85ms.
- run-pac.rex hosts-20000.pac.js: ready 45.0s once (parse),
  fallthrough queries 0.77-1.26s, no false trip at 2s.

## Honest limits

- Bounds execution, not parsing: the 20,000-host parse is
  inside "ready", before any query window matters. A PAC
  whose top level loops would trip; one that merely parses
  slowly would not.
- A long stretch of plain statements with neither loops nor
  calls (the 20,000-way if-chain) is caught only at its next
  loop or call.
- Deep recursion trips on time (0.5s limit, tripped at call
  1,280, 0.533s elapsed) but unwinding ~1,279 JS frames
  through ooRexx took ~30s total. Recursion wants a depth
  limit as well; not built here.
- Memory and import() disclosure (Rony's other points) are
  untouched.

## Files

time-budget.patch (vs ~/workspace/js-engine), src/JSObject.cls,
tests/test_security.rex, README.md, run-pac.rex (now sets a
2s per-query limit), hostile.pac.js, proxy-test.pac.js.

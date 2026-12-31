# Changelog

## 0.28 (2026-12-31)
- Records only. New article rx2cpp.branch-work: the work on wip-2026-10-29 (682c324e, records ee63e78c), NOT merged to
  main, gated against ooRexx trunk r14504: the plan, the gate, the repair, what was found. Nothing said about main changed.

## 0.27 (2026-12-31)
- Rebased on rx2cpp bd690ab9 (archive sha256 598c7ad6...c5ab64): the gate and merge-gate
  records of 3066ae3, merged to main as b150cf41; reference interpreter ooRexx trunk r14482.
- tracebacks: STACKFRAMES of compiled code, .CONTEXT as a value. conditions: the frame of a compiled routine.
  known-differences: three items closed, two new (an external HALT, USE ARG >name).
- qualification: the 3066ae3 gate and the merge gate (4.29x / 1.65x).
- 3 lessons added; continuity records replaced.

## 0.26 (2026-12-29)
- Rebased on rx2cpp 59dab41 (archive sha256 313a3a48...25711b): the gate and merge-gate
  records of 5fc97a8, merged to main as 917a1da; reference interpreter ooRexx trunk r14383.
- conditions: RAISE PROPAGATE, raising to an interpreted caller. performance: the cost of a wrong argument.
  known-differences: three items closed, one new (a routine's NOMETHOD).
- qualification: the 5fc97a8 gate and the merge gate (4.07x / 1.74x).
- 2 lessons added; continuity records replaced.

## 0.25 (2026-12-29)
- Rebased on rx2cpp d5ae797 (archive sha256 ad278429...bc2d17): the gate and merge-gate
  records of 812f965, merged to main as db5f0fc; reference interpreter ooRexx trunk r14383.
- conditions: an INTERPRET string and its level. performance: the cost of an exception per frame. known-differences:
  the INTERPRET strings, RAISE operands and SENDWITH line closed; what is open now.
- qualification: the 812f965 gate and the merge gate (4.09x / 1.74x).
- 3 lessons added; continuity records replaced.

## 0.24 (2026-12-27)
- Rebased on rx2cpp d555918 (archive sha256 da4586b3...9e1ce5): the gate and merge-gate
  records of 6a64653, merged to main as b96f403; reference interpreter ooRexx trunk r14383.
- performance: plain INTERPRET strings, trapped errors, local references. conditions: shared exposed variables, late
  condition objects. known-differences: three INTERPRET strings left of six; RAISE operands.
- qualification: the 6a64653 gate and the merge gate (4.35x / 1.73x).
- 3 lessons added; continuity records replaced.

## 0.23 (2026-12-27)
- Rebased on rx2cpp db8282a (archive sha256 3a2156eb...ff11e4): the gate and merge-gate
  records of b7a5dbe, merged to main as df68a45; reference interpreter ooRexx trunk r14383.
- performance: rolled loops of INTERPRETs. conditions: what an INTERPRET string shares with its level.
- known-differences: six INTERPRET strings listed. interpreter-bugs: trunk read to ff6e97e6.
- qualification: the b7a5dbe gate and the merge gate (4.21x / 1.66x).
- 3 lessons added; continuity records replaced.

## 0.22 (2026-12-26)
- Correction of 0.21, same content: its tests/run.sh searched for a term the search does not index (trappedBif, in an
  invariant only) and failed, while its QUALIFICATION.txt said it passed. The package had been submitted without
  looking at that result. The term is replaced; the test passes on this package.

## 0.21 (2026-12-26)
- Rebased on rx2cpp c31cf5b (archive sha256 f5a0f8d6...f29be8): the gate and merge-gate
  records of f79d9f7, merged to main as 3d7b113; reference interpreter ooRexx trunk r14383.
- performance: calls on the hot paths (14% fewer instructions on pbench2).
- conditions, known-differences: NOSTRING of built-in arguments, DO WITH, DO OVER, object tails, RC objects now match.
- qualification: the f79d9f7 gate and the merge gate (4.25x / 1.59x).
- 2 lessons added; continuity records replaced.
## 0.20 (2026-12-25)
- Rebased on rx2cpp 2343c92 (archive sha256 c90e5e7f...7bf14f): the gate and merge-gate
  records of 75fd102, merged to main as f506843; reference interpreter ooRexx trunk r14327.
- performance: the generator 14 times faster, rx::Append, the forced collections, why the Release ratio moves.
- build-and-run: generate large programs with the compiled compiler.
- qualification: the 75fd102 gate and the merge gate (4.24x / 1.09x).
- 2 lessons added; continuity records replaced.
## 0.19 (2026-12-24)
- Rebased on rx2cpp c2defaf (archive sha256 1e1c05c9...f8e972): the gate and merge-gate
  records of 5b459c2, merged to main as 940b575; reference interpreter ooRexx trunk r14327.
- conditions: NOMETHOD for unknown messages, FORWARD's traps, NOSTRING in CATCH, NUMERIC in PROCEDURE routines.
- interpreter-bugs: trunk r14267-r14327 read, #2314 ported.
- known-differences: NOMETHOD closed; NOSTRING and SENDWITH tickets.
- qualification, performance: the 5b459c2 gate and the merge gate (3.94x / 1.35x).
- 2 lessons added; continuity records replaced.
## 0.18 (2026-12-24)
- Rebased on rx2cpp 4dc0e53 (archive sha256 f985f67e...186313): the gate and merge-gate
  records of f6ca550, merged to main as 81849f2; reference interpreter ooRexx trunk r14244.
- New article tracebacks: source lines, POSITION and indentation of errors in compiled code.
- conditions: RAISE PROPAGATE from an internal routine; SIGL and POSITION of END, WHEN, CATCH, FINALLY, ITERATE.
- known-differences: the traceback entry replaced by what is left; the NOMETHOD ticket.
- qualification, performance: the f6ca550 gate, instruction counts, the merge gate (3.95x / 1.19x).
- 3 lessons added; continuity records replaced.
## 0.17 (2026-12-23)
- Rebased on rx2cpp 5b81b02 (archive sha256 2e756e88...9b3296): the gate and merge-gate
  records of a2e20a3, merged to main as 93b277c; reference interpreter ooRexx trunk r14244.
- interpreter-bugs: trunk r14151-r14244 read; #2271 (PARSE <n) ported, the rest identical or out of compiled code's path.
- conditions: error 11.1 for a deep recursion (rx::checkStackSpace), found by the trunk fixture's case E.
- start, build-and-run, qualification, tracing, performance, known-differences, people: the a2e20a3 gate,
  the merge gate (3.43x / 1.52x), the r14244 kit.
- 3 lessons added (jobs die with the turn; a trunk fixture finds old gaps; ooTest errors); continuity records replaced.
## 0.16 (2026-12-19)
- Rebased on rx2cpp 66cc5a4 (archive sha256 0fc515d1...3c2679): the gate and merge-gate
  records of fee227f, merged to main as cb8fbe3; reference interpreter ooRexx trunk r14150.
- tracing: gated and on main (no longer work in progress); the endLoop quirk still in r14150.
- build-and-run: r14150, 711 message texts; interpreter mixins from .ENVIRONMENT (interpreter_mixins.rex).
- conditions: RAISE HALT / NOMETHOD in an INTERPRET string becomes its activation's error
  (interpret_raise_halt.rex); acceptance on test/trunk's new copies (CATCH 170/172, FINALLY 218/222).
- qualification, performance, known-differences, interpreter-bugs, people: the 91276c9 and fee227f gates,
  the merge gate (3.99x / 1.61x), the traceback source-line tests.
- 2 lessons added (a link is two paths; new test copies find gaps); continuity records replaced.
## 0.15 (2026-12-19)
- Rebased on rx2cpp 8b3babc (archive sha256 1ed5b310...6cfaf3): the gate and merge-gate
  records of 5918790, merged to main as ac93f94; reference interpreter still ooRexx trunk r13949.
- conditions: a CALL ON set by an INTERPRET string stays after it (RexxActivation::trapOn), handlers by label or by
  name, the condition handed to a handler the string's trap calls; fixture interpret_call_on_set.rex. Gap left: a trap
  clause in a branch the string did not run.
- tracing (new article): TRACE A, R, L, C in compiled code (ee7b3c1, on wip, not yet gated): traced bodies,
  run-time indentation, TraceObjects, >I> / <I<, the refusals, the interpreter's endLoop indentation quirk followed.
- interpreter-bugs: trunk r13950-r14150 read, nothing to port. performance: 5918790's gate (3.94x / 1.38x on a
  slow sitting, control run of two builds) and the merge gate (4.10x / 1.53x) on a new host.
- 2 lessons added (a restart takes /tmp; the host moves the times); continuity records replaced.
## 0.14 (2026-12-11)
- Rebased on rx2cpp a45df4f (archive sha256 e454a83d...a464b2): the gate and merge-gate
  records of 3a5ee9c, merged to main as ad06df9; the reference interpreter moves to ooRexx trunk r13949.
- conditions: trunk #2217 (r13934) ported - an EXIT in a CALL ON handler drops the pending handlers, a SIGNAL ON trap
  that starts FINALLY clauses holds them until its label; a new ERROR / FAILURE for a waiting handler is ignored
  (isErrorPending); fixture call_on_finally.rex.
- start, build-and-run, qualification, performance, interpreter-bugs: reference r13949; gate of 3a5ee9c (4.19x
  Debug, 1.41x Release; merge gate 4.10x / 1.40x).
- 2 lessons added; continuity records replaced.
## 0.13 (2026-12-11)
- Rebased on rx2cpp 9324197 (archive sha256 7fe22ab5...5281bc): the gate and merge-gate
  records of 9e52944, merged to main as 71335f0 (reference still ooRexx trunk r13929).
- conditions, performance: INTERPRET's cost - only the variables the string names go in and back, one .local box,
  ADDRESS / TRACE kept only when changed, the helper text cached by signature (549k -> 211k instructions per
  INTERPRET); fixture interpret_used.rex.
- qualification, start, interpreter-bugs: the second r13929 gate (4.19x Debug, 1.44x Release; merge gate
  4.04x / 1.48x); trunk r13930-r13949 checked, #2217 to port.
- 2 lessons added; continuity records replaced.
## 0.12 (2026-12-11)
- Rebased on rx2cpp a2961e8 (archive sha256 c35641f8...bea5e5): the gate and merge-gate
  records of 451b4db, merged to main as 2fe9638. The reference interpreter is now ooRexx trunk r13929.
- conditions: RAISE SYNTAX without RETURN past internal routines (raiseExit) and its POSITION; #2212 CALL ON order;
  #2215 ADDRESS / TRACE into an INTERPRET string and back; RC and SIGL on a trapped INTERPRET path; the internal
  routine's SIGNAL ON SYNTAX trap; two limits recorded (also in known-differences).
- performance, qualification, interpreter-bugs, start, build-and-run: r13929 gate, pbench2 4.09x Debug, 1.47x Release;
  merge gate 4.06x / 1.44x.
- 2 lessons added; continuity records replaced; the builder now also writes integration.json, the test's pins,
  QUALIFICATION.txt, qualification/build/ and MANIFEST.sha256 (v0.11 did those by hand).
## 0.11 (2026-12-08)
- Rebased on rx2cpp dc5b759 (archive sha256 54a47209...baf110): the gate records of
  055329a, merged to main as 4c6d02d.
- conditions and performance: INTERPRET in a loop (the helper's translation kept per site, every API reference
  released; 40-80x the interpreter and growing before, linear now); pbench2 3.90x Debug, 1.45x Release; merge gate.
- 2 lessons added; continuity records replaced.
## 0.10 (2026-12-07)
- Rebased on rx2cpp a9d03a8 (archive sha256 410ed736...8ba70c): the gate records of
  52a4d5e, merged to main as a1db875.
- conditions: the INTERPRET helper is a trampoline (EXIT, RAISE with and without RETURN in the string told apart by
  the interpreter); CALL ON at the string's clause boundary; gaps updated.
- known-differences: EXIT / plain RAISE / CALL ON in INTERPRET strings and the failed-command trace removed; what is
  left recorded.
- performance: pbench2 4.05x Debug, 1.52x Release; merge gate. interpreter-bugs: trunk r13819-r13857 checked.
- 4 lessons added; continuity records replaced.
## 0.9 (2026-12-05)
- Rebased on rx2cpp f75ed8c (archive sha256 445d7b44...f8012e): the gate records of
  3463038, merged to main as 787eba2.
- conditions: the FINALLY rule for INTERPRET strings (the interpreter's own run-time check) and for internal
  routines (98.953 in the routine); RX2CPP_ICALL raises a trapped condition again as itself; gaps updated.
- qualification and performance: FINALLY 203/204; pbench2 4.07x Debug, 1.44x Release; merge gate.
- known-differences and interpreter-bugs updated; 3 lessons added; continuity records replaced.
## 0.8 (2026-12-05)
- Rebased on rx2cpp 7fb560e (archive sha256 56198963...1a99bc): the gate records of
  0286bf6, merged to main as d511d6e. Reference interpreter now ooRexx trunk r13811 (was r13762).
- conditions: CALL and SIGNAL from an INTERPRET string to the method's labels, the implicit EXIT of internal
  routines, RAISE PROPAGATE 98.918, the FINALLY RAISE EXIT rule; gaps updated.
- qualification: the ooTest group runner is in the repository (ootest/rfe31/run_group.sh); FINALLY 200/204.
- performance: pbench2 on r13811 (4.25x Debug, 1.56x Release) and the merge gate.
- known-differences, interpreter-bugs (r13763-r13818 checked), build-and-run (generated message table),
  people-and-upstream updated; 4 lessons added; continuity records replaced.

## 0.7 (2026-12-04)
- Rebased on rx2cpp baf9135 (archive sha256 2a5664e5...8af650): the gate records of
  db29905, merged to main as 43e0018. Reference interpreter now ooRexx trunk r13762 (was r13196 in 0.6).
- New article conditions: CATCH / FINALLY / THROW (RFE #31), ::OPTIONS condition SYNTAX, INTERPRET traps, #2202,
  the no-result mark fix (db29905).
- New article test-selection: reads and coverage, run_selected.sh (work in progress only).
- qualification: the seven-step gate (141 scripts; ooTest CATCH 146/148, FINALLY 188/204, THROW 36/37; fixed point;
  pbench2 Debug and Release; records; merge --no-ff -F; merge-gate pbench2).
- performance: the callgrind series (rexxcps compile 6,705 M -> 2,968 M); pbench2 new baseline on r13762
  (4.11x Debug, 1.47x Release; the r13640 allocator).
- known-differences, interpreter-bugs, people-and-upstream, build-and-run, epoch updated; 7 lessons added;
  continuity records replaced (baseline, oracle, fixed point, regression, pbench2, trunk) and added (ooTest, gate order).
- Provenance recomputed from section headings and rows of the new archive.
- README of 0.6 still named the 0.4 baseline (e3d8d00) while its articles used 462b445: corrected here.

## 0.6 (2026-10-27)
- Rebased on rx2cpp main 462b445 (archive sha256 019f665b...7b2934): d43c058, the merge of wip-2026-10-13 at
  59d2019 (138 scripts, fixed point native 179 s / interpreted 275 s, merge gate 38.0 s against 117.5 s), then the
  handoff records for that code; 39 provenance entries.
- performance: the cycle-collector leak (617,823 states, about 2.1 GB, to bounded, 315 MB) and the callgrind-led
  call-path work (80.1 G to 65.6 G instructions a pass); rexxcps still slower compiled (Value copies); callgrind
  for flat profiles.
- lessons: exceptions in hot paths; cycles through the interpreter; statistics free when off; flat profiles;
  memory of parallel builds.
- continuity: baseline, fixed point, regression (138 scripts, two-hour jobs), environment cache per name.
- qualification: results at 59d2019 / d43c058; resumable regression across two-hour jobs.

## 0.5 (2026-10-26)
- qualification: fifth gate, pbench2 on the exact merged commit; gates qualify the commit they ran on.
  Reason: e3d8d00 was merged on a benchmark of 61285d6, and fa1179f's 55 s -> 103 s regression had passed the
  regression and the fixed point (found by checking this session's reasoning with Reasoned Thought FactsMatrix).
- performance: main e3d8d00 measured, 54.1 s against 144.8 s interpreted (2.68x), 79,398 trips a pass;
  trips are about 1% on pbench2, so "crossings dominate" is now "can dominate: count and sample first".
- lessons: benchmark the merged commit.
- start: main is updated only after the merged commit is benchmarked too.
- Provenance unchanged (32 entries against rx2cpp-e3d8d00.zip); the benchmark rows are in rx2cpp commit 7f40a61.

## 0.4 (2026-10-25)
- Rebased on rx2cpp main e3d8d00 (archive sha256 1f97f043...47e16e), merged after the full regression (137
  scripts at cd77a49) and the fixed point (native 250 s, interpreted 344 s) passed; 32 provenance entries.
- environment-symbols: kept per name (.environment's own LOCAL method entry had disabled the cache), QuietEpoch.
- performance: Rexx Parser 2.46x (55.0 s against 135.3 s), trip cost and counting.
- lessons: the never-kept cache; strings compared with .nil.
- qualification and continuity: workstation tests through the project mailbox (component rx2cpp).

## 0.3 (2026-10-24)
- Rebased on rx2cpp main fa1179f (archive sha256 7c660568...b62089), merged after the full regression (137
  scripts, SKIP bsf / python / kernel objects) and the self-build fixed point (native 226 s, interpreted 317 s) passed.
- environment-symbols: fixed class tables taken once at library load (StringTableAt, no allocation per lookup).
- lessons: allocation where the interpreter allocates none changes collection timing (test_object_lifetime.sh).
- qualification: fetch main explicitly before pushing; merge commit keeps tested hashes.

## 0.2 (2026-10-23)
- Rebased on rx2cpp commit 43b440e (archive sha256 10af342e...7d3035); 27 provenance entries, ranges recomputed.
- interpreter-bugs: bug 2 ticket ready (TICKET_bug2.md), patch verified on a trunk a4210fc build; procedure now
  includes building trunk and testing unpatched and patched.
- security-managers: two more cases checked identical (same-activation protected send; protected MAKESTRING / =
  reached by language operations).
- continuity: Plan42 downstream pin record.

## 0.1 (2026-10-23)
- First rx2cpp sphere (Claude (Opus 5.5); architecture Tom Dyer).
- Grounded in rx2cpp commit c5c7b22: standing rules, build and qualification procedure, native lane,
  interpreter epoch, environment-symbol cache, security managers, performance, known differences,
  interpreter bugs and upstream status, people.
- Corpus rx2cpp.lessons: approaches that failed and why.

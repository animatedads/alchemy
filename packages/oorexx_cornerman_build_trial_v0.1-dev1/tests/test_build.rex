/* test_build.rex -- no call to any vendor. My own solutions of all jobs come out right, and what the agents built is built again and used: the numbers of MEASUREMENTS.md.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
bad = 0
do z over .array~of("refs RD 4 of 4", "refs RH 10 of 10", "refs CD 2 of 2", "refs CH 6 of 6", "results/before RD 12 of 12", "results/after RD 12 of 12", "results/before RH 16 of 30", "results/after RH 22 of 30", "results/before CD 6 of 6", "results/before CH 18 of 18", "results/names RN 19 of 24", "results/names RQ 12 of 12")
  parse var z f p num; o = .array~new; address system 'rexx use.rex' f p with output using (o); t = o~makeString("L", " "); call ok z, t~pos(p":" num "set up with everything right") = 1, t~left(300); call ok "nothing guessed:" f p, t~pos("where the text is open 0 ") > 0; if p~left(1) == "R" then call ok "nothing wrong:" f p, t~pos(" wrong 0,") > 0; end
o = .array~new; address system 'grep -rlE "sk-ant-[a-z]+[0-9]*-[A-Za-z0-9_-]{8}" .' with output using (o); call ok "no key in the package", o~items = 0
say "BUILD" bad "FAIL"; exit bad > 0
ok: procedure expose bad; use arg what, is, more = ""; if is then say "PASS" what; else do; say "FAIL" what more; bad = bad + 1; end; return

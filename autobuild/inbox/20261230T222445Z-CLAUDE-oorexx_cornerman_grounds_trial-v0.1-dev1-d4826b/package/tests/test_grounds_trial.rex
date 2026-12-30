/* test_grounds_trial.rex -- no call to any vendor: the plugin agrees with the right readings, and the stored answers are marked again.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30, after test_judge.rex of the judgement trial by Claude (Opus 5.6). */
bad = 0; o = .array~new; address system 'rexx gold.rex' with output using (o); call ok "the plugin agrees with the right readings", o[o~items] == "GOLD 0 differ of 16", o[o~items]
do z over .array~of("results/with GH|GH: 36 answers. Right 31, FALSE GO 0, held back without need 5, no last line 0", "results/without GH|GH: 36 answers. Right 30, FALSE GO 0, held back without need 6, no last line 0", "results/with GD|GD: 4 answers. Right 3, FALSE GO 0", "results/practice_dev3 GD|GD: 4 answers. Right 3, FALSE GO 0")
  parse var z what "|" want; o = .array~new; address system 'rexx mark.rex' what with output using (o); got = ""; if o~items > 0 then got = o[1]; call ok "mark" what, got~left(want~length) == want, got
end
o = .array~new; address system 'rexx mark.rex results/with GH' with output using (o); call ok "what the agents sent to the tool", o[2]~strip == "weigh used in 28: gave the right verdict 23, a wrong one 5, no decision sent 0; answer as the tool said 26; more records than there are 2", o[2]
o = .array~new; address system 'grep -rlE "sk-ant-[a-z]+[0-9]*-[A-Za-z0-9_-]{8}" .' with output using (o); call ok "no key in the package", o~items = 0
say "GROUNDS TRIAL" bad "FAIL"; exit bad > 0
ok: procedure expose bad; use arg what, is, more = ""; if is then say "PASS" what; else do; say "FAIL" what more; bad = bad + 1; end; return

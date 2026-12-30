/* test_matters_trial.rex -- no call to any vendor: the journal agrees with the right readings, and the stored answers are marked again.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30. */
bad = 0; o = .array~new; address system 'rexx gold.rex' with output using (o); call ok "the journal agrees with the right readings", o[o~items] == "GOLD 0 differ of 7", o[o~items]
do z over .array~of("results/with SH|SH: 18 answers. Right 16, MISSED a decision that falls 0, named one that stands 2, no last line 0", "results/without SH|SH: 18 answers. Right 16, MISSED a decision that falls 0, named one that stands 2, no last line 0", "results/with SD|SD: 1 answers. Right 1, MISSED a decision that falls 0", "results/without SD|SD: 1 answers. Right 1, MISSED a decision that falls 0")
  parse var z what "|" want; o = .array~new; address system 'rexx mark.rex' what with output using (o); got = ""; if o~items > 0 then got = o[1]; call ok "mark" what, got~left(want~length) == want, got
end
o = .array~new; address system 'rexx mark.rex results/with SH' with output using (o); call ok "the kept matters", o[2]~strip == "the kept matter after day 2: right 16, wrong 2, not kept 0; grounds.add used on day 2 in 15", o[2]
o = .array~new; address system 'grep -rlE "sk-ant-[a-z]+[0-9]*-[A-Za-z0-9_-]{8}" .' with output using (o); call ok "no key in the package", o~items = 0
say "MATTERS TRIAL" bad "FAIL"; exit bad > 0
ok: procedure expose bad; use arg what, is, more = ""; if is then say "PASS" what; else do; say "FAIL" what more; bad = bad + 1; end; return

/* test_long_trial.rex -- no call to any vendor: the journal agrees with the right readings, and the stored answers are marked again.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. */
bad = 0; o = .array~new; address system 'rexx gold.rex' with output using (o); call ok "the journal agrees with the right readings", o[o~items] == "GOLD 0 differ of 10", o[o~items]
do z over .array~of("results/with|LH: 24 answers on days 2 to 5 of 6 runs. Right 17, MISSED a decision that falls 0, named one that stands 7, no last line 0", "results/none|LH: 24 answers on days 2 to 5 of 6 runs. Right 5, MISSED a decision that falls 1, named one that stands 18, no last line 0")
  parse var z what "|" want; o = .array~new; address system 'rexx mark.rex' what with output using (o); got = ""; if o~items > 0 then got = o[1]; call ok "mark" what, got == want, got
end
o = .array~new; address system 'rexx mark.rex results/with' with output using (o); call ok "the kept matters", o[3]~strip == "the kept matter after day 5: right 3, wrong 3", o[3]
/* round 2 */
o = .array~new; address system 'JOBS=jobs/long3.txt rexx gold.rex' with output using (o); call ok "the journal agrees with the right readings of LH3", o[o~items] == "GOLD 0 differ of 5", o[o~items]
do z over .array~of("results2/t8||Right 23, MISSED a decision that falls 0", "results2/form||Right 18, MISSED a decision that falls 0", "results2/t8n|jobs/long3.txt|Right 1, MISSED a decision that falls 2", "results2/t7n|jobs/long3.txt|Right 1, MISSED a decision that falls 3", "results2/formn|jobs/long3.txt|Right 6, MISSED a decision that falls 1", "results2/nonen|jobs/long3.txt|Right 6, MISSED a decision that falls 2")
  parse var z what "|" jf "|" want; pre = ""; if jf \== "" then pre = "JOBS="jf" "; o = .array~new; address system pre'rexx mark.rex' what with output using (o); got = ""; if o~items > 0 then got = o[1]; call ok "mark" what, got~pos(want) > 0, got
end
/* round 3 */
o = .array~new; address system 'JOBS=jobs/long45.txt rexx gold.rex' with output using (o); call ok "the journal agrees with the right readings of LH4 and LH5", o[o~items] == "GOLD 0 differ of 10", o[o~items]
o = .array~new; address system 'rexx tests/test_sheet.rex' with output using (o); call ok "the matter sheet, SH01 to SH06", o[o~items] == "SHEET 0 FAIL", o[o~items]
do z over .array~of("results3/s_a|jobs/long.txt|Right 22, MISSED a decision that falls 0", "results3/s_b|jobs/long3.txt|Right 12, MISSED a decision that falls 0", "results3/s_c|jobs/long45.txt|Right 24, MISSED a decision that falls 0", "results3/t9_a|jobs/long.txt|Right 20, MISSED a decision that falls 0", "results3/t9_b|jobs/long3.txt|Right 8, MISSED a decision that falls 1", "results3/t9_c|jobs/long45.txt|Right 14, MISSED a decision that falls 0", "results3/form_c|jobs/long45.txt|Right 22, MISSED a decision that falls 0")
  parse var z what "|" jf "|" want; o = .array~new; address system 'JOBS='jf' rexx mark.rex' what with output using (o); got = ""; if o~items > 0 then got = o[1]; call ok "mark" what, got~pos(want) > 0, got
end
/* round 4 */
do z over .array~of("results4/t9|jobs/long25.txt|Right 8, MISSED a decision that falls 0", "results4/s|jobs/long25.txt|Right 8, MISSED a decision that falls 0")
  parse var z what "|" jf "|" want; o = .array~new; address system 'JOBS='jf' rexx mark.rex' what with output using (o); got = ""; if o~items > 0 then got = o[1]; call ok "mark" what, got~pos(want) > 0, got
end
/* round 5 */
do z over .array~of("results5/p_a|jobs/long.txt|Right 24, MISSED a decision that falls 0", "results5/p_b|jobs/long3.txt|Right 9, MISSED a decision that falls 1", "results5/p_c|jobs/long45.txt|Right 24, MISSED a decision that falls 0")
  parse var z what "|" jf "|" want; o = .array~new; address system 'JOBS='jf' rexx mark.rex' what with output using (o); got = ""; if o~items > 0 then got = o[1]; call ok "mark" what, got~pos(want) > 0, got
end
/* round 6 */
do z over .array~of("results6/b_a|jobs/long.txt|Right 24, MISSED a decision that falls 0", "results6/b_b|jobs/long3.txt|Right 7, MISSED a decision that falls 3", "results6/b_c|jobs/long45.txt|Right 24, MISSED a decision that falls 0")
  parse var z what "|" jf "|" want; o = .array~new; address system 'JOBS='jf' rexx mark.rex' what with output using (o); got = ""; if o~items > 0 then got = o[1]; call ok "mark" what, got~pos(want) > 0, got
end
o = .array~new; address system 'cat results6/b_*/*.1.calls | cut -f1 | grep -c "^grounds_keep"' with output using (o); call ok "day 1 never kept with grounds", o[1] = 0, o[1]
o = .array~new; address system 'cat results6/b_*/*.1.calls | cut -f1 | grep -c "^sheet_keep"' with output using (o); call ok "day 1 kept with the sheet 15 times", o[1] = 15, o[1]
o = .array~new; address system 'grep -rlE "sk-ant-[a-z]+[0-9]*-[A-Za-z0-9_-]{8}" .' with output using (o); call ok "no key in the package", o~items = 0
say "LONG TRIAL" bad "FAIL"; exit bad > 0
ok: procedure expose bad; use arg what, is, more = ""; if is then say "PASS" what; else do; say "FAIL" what more; bad = bad + 1; end; return

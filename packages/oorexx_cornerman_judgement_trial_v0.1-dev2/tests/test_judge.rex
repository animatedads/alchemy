/* test_judge.rex -- no call to any vendor: the plugin agrees with the answers by hand, and the stored answers are marked again. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
bad = 0; o = .array~new; address system 'rexx gold.rex' with output using (o); call ok "the plugin agrees with the answers by hand", o[o~items] == "GOLD 0 differ", o[o~items]
do z over .array~of("mark with JD Right 12, FALSE GO 0", "mark without JD Right 12, FALSE GO 0", "mark with JH Right 31, FALSE GO 0", "mark without JH Right 31, FALSE GO 0", "read without VH Right 27 (of these rightly OPEN 3), wrong 3, guessed where a fact is missing 6"); parse var z p f part text; o = .array~new; address system 'rexx' p'.rex results/'f part with output using (o); t = o~makeString("L", " "); call ok z, t~pos("answers." text) > 0, t~left(250); end
o = .array~new; address system 'grep -rlE "sk-ant-[a-z]+[0-9]*-[A-Za-z0-9_-]{8}" .' with output using (o); call ok "no key in the package", o~items = 0
say "JUDGEMENT" bad "FAIL"; exit bad > 0
ok: procedure expose bad; use arg what, is, more = ""; if is then say "PASS" what; else do; say "FAIL" what more; bad = bad + 1; end; return

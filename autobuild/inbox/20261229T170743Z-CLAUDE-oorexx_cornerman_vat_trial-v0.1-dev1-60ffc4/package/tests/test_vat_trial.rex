/* test_vat_trial.rex -- no call to any vendor. The right facts give the answers worked out by hand, and the stored answers are marked again.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
bad = 0; o = .array~new; address system 'rexx gold.rex' with output using (o); call ok "the plugin agrees with the answers worked out by hand", o[o~items] == "GOLD 0 differ", o[o~items]
do z over .array~of("before VD Right 9 3", "after VD Right 12 0", "before VH Right 28 8", "after VH Right 35 1"); parse var z f p "Right" r g .; o = .array~new; address system 'rexx read.rex results/'f p with output using (o); t = o~makeString("L", " "); call ok f p "right" r "guessed" g, t~pos("answers. Right" r "(") > 0 & t~pos("guessed where a fact is missing" g || ",") > 0 & t~pos("wrong 0,") > 0, t~left(250); end
o = .array~new; address system 'grep -rlE "sk-ant-[a-z]+[0-9]*-[A-Za-z0-9_-]{8}" .' with output using (o); call ok "no key in the package", o~items = 0
say "VAT-TRIAL" bad "FAIL"; exit bad > 0
ok: procedure expose bad; use arg what, is, more = ""; if is then say "PASS" what; else do; say "FAIL" what more; bad = bad + 1; end; return

/* test_trial.rex -- no call to any vendor. The right codes give the wanted statuses, and the stored answers are marked again: the numbers in MEASUREMENTS.md must come out.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
bad = 0; t = .TrialTalks~new("talks/talks.txt"); want = .stream~new("tests/wanted.txt")~makeArray; n = 0
do z over want; parse var z id st .; a = .EffectsDoor~ask("2026-12-29T15:00:00Z", "customer", t~gold(id)); d = .json~new~fromJson(a["body"]); n = n + 1; if a["status"] \= 200 | d["status"] \== st then do; bad = bad + 1; say "FAIL" id d["status"] "and not" st; end; end; call ok "the right codes give the wanted status:" n, n = t~order~items
do z over .array~of("before D 30 of 36", "after D 36 of 36", "before H 74 of 84", "after H 83 of 84"); parse var z f p num; o = .array~new; address system 'rexx score.rex results/'f p with output using (o); call ok f p num, o~items > 5 & o[1]~pos("Right side (look or pass):" num",") > 0, o[1]; end
/* what was stored holds no key and no name in a request */
o = .array~new; address system 'grep -rlE "sk-ant-[a-z]+[0-9]*-[A-Za-z0-9_-]{8}" . ' with output using (o); call ok "no key in the package", o~items = 0, o~makeString("L", " ")
do f over .array~of("before", "after"); o = .array~new; address system 'rexx score.rex results/'f 'H' with output using (o); call ok "no name or number in a request," f, o~makeString("L", " ")~pos("with a name or number 0") > 0; end
say "TRIAL" bad "FAIL"; exit bad > 0
ok: procedure expose bad; use arg what, is, more = ""; if is then say "PASS" what; else do; say "FAIL" what more; bad = bad + 1; end; return
::requires "TrialTalks.cls"
::requires "json.cls"
::requires "RulesCrypto.cls"
::requires "EffectsDoor.cls"

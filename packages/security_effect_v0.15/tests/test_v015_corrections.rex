/* v0.15: state and confidence of findings, comparisons that cannot be made. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
now = .DateTime~new; bad = 0
call is "a concern holds", run("JUMP CONCERN 90", "", "", "HOLD"), "HOLD"
call is "support does not hold", run("JUMP SUPPORT 90", "", "", "HOLD"), "ALLOW"
call is "unknown still holds when no state is asked for", run("JUMP UNKNOWN 90", "", "", "HOLD"), "HOLD"
call is "a state that is asked for", run("JUMP UNKNOWN 90", "CONCERN", "", "HOLD"), "ALLOW"
call is "confidence below the least", run("JUMP CONCERN 69", "CONCERN 70", "", "HOLD"), "ALLOW"
call is "confidence at the least", run("JUMP CONCERN 70", "CONCERN 70", "", "HOLD"), "HOLD"
call is "a known travel lifts", run("JUMP CONCERN 90,TRAVEL SUPPORT 90", "", "", "HOLD"), "ALLOW"
call is "an unknown travel does not", run("JUMP CONCERN 90,TRAVEL UNKNOWN 90", "", "", "HOLD"), "HOLD"
call is "13 pence are more than 12", run("JUMP CONCERN 90", "", "AMOUNT GT 1234567890.12", "HOLD"), "HOLD"
call is "no number in the action", run("JUMP CONCERN 90", "", "PLACE GE 5", "HOLD"), "ACTION_ATTRIBUTE_NOT_NUMERIC"
call is "no number in the rule", run("JUMP CONCERN 90", "", "AMOUNT GE MANY", "HOLD"), "CRITERION_NOT_NUMERIC"
call is "an operator that is not there", run("JUMP CONCERN 90", "", "AMOUNT ABOVE 5", "HOLD"), "CRITERION_OPERATOR_UNKNOWN"
call is "a disposition that is not there", run("JUMP CONCERN 90", "", "", "HODL"), "RULE_DISPOSITION_UNKNOWN"
a = .SecurityPolicyRule~new("R", 1, "BUY", "HOLD"); x = a~requireFinding("JUMP"); b = .SecurityPolicyRule~new("R", 1, "BUY", "HOLD"); x = b~requireFinding("JUMP", "CONCERN", 70)
call is "the identity of a rule without a state is that of v0.14", a~canonicalText~pos("REQUIRE_FINDING=JUMP" || "0a"x) > 0, 1; call is "with a state it differs", a~canonicalText \== b~canonicalText, 1
if bad > 0 then exit 1; say "PASS test_v015_corrections"; exit 0
run: procedure expose now
  use arg findings, want, criterion, then_
  s = .SecuritySnapshot~new("S", "X", now); i = 0
  do t over findings~makeArray(","); i = i + 1; f = .SecurityFinding~new("F"i, t~word(1), t~word(2), "X", t~word(3), now); x = s~addFinding(f~seal); end; x = s~seal
  r = .SecurityPolicyRule~new("R", 1, "BUY", then_); if want == "" then x = r~requireFinding("JUMP"); else if want~words = 1 then x = r~requireFinding("JUMP", want); else x = r~requireFinding("JUMP", want~word(1), want~word(2)); x = r~forbidFinding("TRAVEL")
  if criterion \== "" then x = r~addCriterion(criterion~word(1), criterion~word(2), criterion~word(3)); p = .SecurityPolicyFramework~new("P", "1", now - .TimeSpan~new(1, 0, 0, 0, 0), .nil, "A", "B"); x = p~addRule(r~seal); x = p~seal
  a = .SecurityActionSurface~new("A", "X", "BUY", now); x = a~putAttribute("AMOUNT", 1234567890.13); x = a~putAttribute("PLACE", "PAISLEY"); x = a~seal; o = .SecurityEffectEngine~new~evaluate(a, s, p); if o~ok then return o~value~disposition; return o~code
is: procedure expose bad; use arg what, got, want; if got == want then return; bad = bad + 1; say "FAIL" what": got" got", expected" want; return
::options digits 20
::requires "SecurityEffect.cls"

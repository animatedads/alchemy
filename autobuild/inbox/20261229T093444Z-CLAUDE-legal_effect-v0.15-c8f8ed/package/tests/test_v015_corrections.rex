/* test_v015_corrections.rex -- what v0.15 corrects. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
bad = 0
do pair over .array~of("REQUIRES_OBLIGATION REVIEW", "REVIEW REQUIRES_OBLIGATION", "REQUIRES_OBLIGATION STATUS_EFFECT", "STATUS_EFFECT REQUIRES_OBLIGATION")
  call is "the order of norms does not decide:" pair, status(pair), "REVIEW_REQUIRED"
end
call is "a duty alone", status("REQUIRES_OBLIGATION"), "CONDITIONAL"
call is "a prohibition outranks a review", status("REVIEW PROHIBITED"), "BLOCKED"
call is "and the other way round", status("PROHIBITED REVIEW FORBIDDEN"), "BLOCKED"
call is "a disposition that is misspelt", status("FORBIDDEN"), "REVIEW_REQUIRED"
call is "a permission", status("PERMITTED"), "ADMISSIBLE"
call is "a conclusion in words of its own", status("ENGLISH_RULE_APPLIES", , , "STATUS"), "ADMISSIBLE"
call is "a norm for the whole state holds in a city", status("PROHIBITED", "CALIFORNIA/*", "CALIFORNIA/LOS_ANGELES"), "BLOCKED"
call is "a norm for the city does not hold in another", status("PROHIBITED", "CALIFORNIA/FRESNO", "CALIFORNIA/LOS_ANGELES"), "ADMISSIBLE"
call is "nor does the state hold elsewhere", status("PROHIBITED", "CALIFORNIA/*", "NEVADA/RENO"), "ADMISSIBLE"
if bad > 0 then exit 1
say "LEGAL EFFECT V0.15 CORRECTIONS: OK"; exit 0
is: procedure expose bad
  use arg what, got, want
  if got \== want then do; say "FAIL" what "got" got "expected" want; bad += 1; end
  return
status: procedure
  use arg dispositions, forPlace = "", at = "", type = "RULE"
  g = .LegalRuleGeneration~new("G", "1"); x = g~addSource(.NormativeSource~new("S", "POLICY", "House rules")); n = 0
  do d over dispositions~makeArray(" ")
    n += 1; norm = .LegalNorm~new("N"n, "S", "1", type, "ACT", d); if forPlace <> "" then x = norm~addJurisdiction(.LegalJurisdictionClaim~new(forPlace~makeArray("/")[1], forPlace~makeArray("/")[2])); x = g~addNorm(norm)
  end
  x = g~seal; c = .LegalContext~new("E", "2026-01-01"); if at <> "" then x = c~addJurisdiction(.LegalJurisdictionClaim~new(at~makeArray("/")[1], at~makeArray("/")[2]))
  return .LegalEffectEngine~new~evaluate(.LegalAction~new("ACT"), g, c)~value~status
::requires "LegalEffect.cls"

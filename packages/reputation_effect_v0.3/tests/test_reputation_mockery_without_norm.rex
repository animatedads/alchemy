/* v0.3: a joke about a competitor, with a current event about it and no brand norm on file, stopped the program. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
at = .DateTime~fromIsoDate("2026-12-28T12:00:00.000000")
do expected over .array~of("", 90, 20)
  s = .ReputationSnapshot~new("S", at, at); x = s~addCoverageGeography("GB")
  e = .ReputationEvent~new("E", "OUTAGE", "", at, at, 90, "NONE"); x = e~addSubject("ACTOR", "THEM", 100); x = e~addGeographicEffect(.ReputationGeographicEffect~new("E", "GB", "*", 90, "ADVERSE", 100, at)); x = e~seal; x = s~addEvent(e)
  x = s~addRelationship(.ReputationRelationship~new("R", "US", "COMPETITOR", "THEM"))
  if expected <> "" then x = s~addBrandNorm(.ReputationBrandNorm~new("N", "US", "GB", "*", "COMPETITIVE_MOCKERY", expected, 80))
  x = s~seal; a = .ReputationActionSurface~new("A", "US", "PUBLICATION", at, "NORMAL", "THEM"); x = a~addGeography("GB"); x = a~addBehaviorClass("COMPETITIVE_MOCKERY"); x = a~seal
  c = .ReputationGeographyCatalog~new; x = c~add(.ReputationGeography~new("GB")); r = .ReputationEngine~new~evaluate(a, s, c, .ReputationConceptGraph~new)
  if \r~ok then do; say "FAIL" r~code; exit 1; end
  codes = ""; do i over r~value~geographicDecisions[1]~items; codes = codes i~code; end
  want = " OPPORTUNISTIC_NEWSJACKING"; if expected = 90 then want = " BRAND_NORM_COHERENCE"
  if codes \== want then do; say "FAIL norm" expected "gives" codes "expected" want; exit 1; end
end
say "PASS test_reputation_mockery_without_norm"; exit 0
::requires "ReputationEffect.cls"

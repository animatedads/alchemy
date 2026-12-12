/* Assert independent expected values, not merely equivalence to the same code. */
probe = .BrandNarrativeEstateProbe~new
expected = .directory~new
expected["NO_CHANGE"] = "EVIDENCE_ONLY_NO_RUNTIME_CHANGE"
expected["MISSING"] = "FRESH_AUTHORITY_VERIFICATION_REQUIRED"
expected["DENY"] = "AUTHORITY_VERIFICATION_DENIED"
expected["WRONG_POLICY"] = "AUTHORITY_VERIFICATION_POLICY_REF_MISMATCH"
expected["WRONG_GOVERNANCE"] = "AUTHORITY_VERIFICATION_GOVERNANCE_REF_MISMATCH"
expected["MOCK_REVIEW"] = "READY_FOR_NARRATIVE_SELECTION"
do request over expected~allIndexes~sort
  call assertEqual "NONE", probe~effects(request)
  call assertEqual expected[request] "NO_DISPATCH NONE", probe~handle(request, .nil)
  say "PASS" request
end
call assertEqual "6", probe~state
call assertEqual "REJECTED_UNKNOWN_PROBE", probe~handle("PUBLISH", .nil)
call assertEqual "6", probe~state
restored = .BrandNarrativeEstateProbe~new
restored~state = probe~state
call assertEqual "6", restored~state
call assertEqual probe~handle("NO_CHANGE", .nil), restored~handle("NO_CHANGE", .nil)
call assertEqual probe~state, restored~state
say "PASS state restoration and deterministic next request; unknown publication request rejected"
exit 0
assertEqual: procedure
  use strict arg expected, actual
  if expected \== actual then do
    say "FAIL expected=" expected "actual=" actual
    exit 1
  end
  return
::requires "BrandNarrativeEstateProbe.cls"

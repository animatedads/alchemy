/* Synthetic qualification-only resident service. Architecture: Tom Dyer.
 * Exercises real Brand domain classes; never accepts customer data or calls world.
 * Its count is the entire deterministic state. The grid owns replay and fencing.
 */
::class BrandNarrativeEstateProbe public
::method init
  expose completed
  completed = 0
::attribute state get
  expose completed
  return completed~string
::attribute state set
  expose completed
  use strict arg incoming
  if \incoming~datatype("W") then raise syntax 93.900 array("INVALID_PROBE_STATE")
  if incoming < 0 then raise syntax 93.900 array("INVALID_PROBE_STATE")
  if incoming > 1000000 then raise syntax 93.900 array("INVALID_PROBE_STATE")
  if incoming \== incoming~trunc~string then raise syntax 93.900 array("INVALID_PROBE_STATE")
  completed = incoming
::method effects
  use strict arg request
  return "NONE"
::method handle
  expose completed
  use strict arg request, world
  select
    when request == "NO_CHANGE" then do
      decision = .TestNarrativeFixture~governance("NO_CHANGE", .false)
      expected = "EVIDENCE_ONLY_NO_RUNTIME_CHANGE"
      verifier = .nil
    end
    when request == "MISSING" then do
      decision = .TestNarrativeFixture~governance("APPROVE_CONTROLLED_PILOT", .true)
      expected = "FRESH_AUTHORITY_VERIFICATION_REQUIRED"
      verifier = .nil
    end
    when request == "DENY" then do
      decision = .TestNarrativeFixture~governance("APPROVE_CONTROLLED_PILOT", .true)
      expected = "AUTHORITY_VERIFICATION_DENIED"
      verifier = .TestNarrativeAuthorityVerifier~new("DENY")
    end
    when request == "WRONG_POLICY" then do
      decision = .TestNarrativeFixture~governance("APPROVE_CONTROLLED_PILOT", .true)
      expected = "AUTHORITY_VERIFICATION_POLICY_REF_MISMATCH"
      verifier = .TestNarrativeAuthorityVerifier~new("WRONG_POLICY")
    end
    when request == "WRONG_GOVERNANCE" then do
      decision = .TestNarrativeFixture~governance("APPROVE_CONTROLLED_PILOT", .true)
      expected = "AUTHORITY_VERIFICATION_GOVERNANCE_REF_MISMATCH"
      verifier = .TestNarrativeAuthorityVerifier~new("WRONG_GOVERNANCE")
    end
    when request == "MOCK_REVIEW" then do
      decision = .TestNarrativeFixture~governance("APPROVE_CONTROLLED_PILOT", .true)
      expected = "READY_FOR_NARRATIVE_SELECTION"
      verifier = .TestNarrativeAuthorityVerifier~new
    end
    otherwise return "REJECTED_UNKNOWN_PROBE"
  end
  intervention = .TestNarrativeFixture~intervention
  projected = .BrandNarrativeProjectionEngine~new~project(intervention, decision, "ESTATE-PROBE")
  if \projected~ok then raise syntax 93.900 array("PROBE_PROJECTION_FAILED")
  directive = projected~value
  if directive~status \== "PROPOSED_NOT_ACTIVE" then raise syntax 93.900 array("PROBE_ACTIVATION_ESCALATION")
  handoff = .BrandNarrativeHandoffEngine~new~prepare(directive, decision, "ESTATE-HANDOFF", "", .nil, verifier)
  if request == "NO_CHANGE" then call checkStage handoff, expected
  else if request == "MOCK_REVIEW" then call checkStage handoff, expected
  else do
    if handoff~ok then raise syntax 93.900 array("PROBE_UNEXPECTED_ALLOW")
    if handoff~code \== expected then raise syntax 93.900 array("PROBE_WRONG_REJECTION")
  end
  if completed >= 1000000 then raise syntax 93.900 array("PROBE_LIMIT")
  completed += 1
  return expected "NO_DISPATCH NONE"

::routine checkStage
  use strict arg handoff, expected
  if \handoff~ok then raise syntax 93.900 array("PROBE_UNEXPECTED_REJECTION")
  if handoff~value~stage \== expected then raise syntax 93.900 array("PROBE_WRONG_STAGE")
  if handoff~value~authorityMode \== "NO_DISPATCH" then raise syntax 93.900 array("PROBE_DISPATCH_ESCALATION")
  if handoff~value~publicationAuthority \== "NONE" then raise syntax 93.900 array("PROBE_PUBLICATION_ESCALATION")
  return
::requires "TestBrandNarrativeFixtures.cls"

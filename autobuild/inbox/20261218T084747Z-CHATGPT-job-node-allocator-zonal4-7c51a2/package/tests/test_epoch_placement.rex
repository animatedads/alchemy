/* Placement and renewal must retain milliseconds under the default precision. */
numeric digits 9
base="1770000000000"
one="1770000000001"
two="1770000000002"
three="1770000000003"
ten="1770000000010"
r=.NodeCapabilityRegistry~new
cap=.NodeCapabilityStatement~new("N1",1,"proof",.array~of("GB"),.nil,.nil,.nil,.nil,.nil,.nil,"X86_64",1024,1024,1,"runtime")
if \r~advertiseCapability(cap) then call fail "capability"
obs=.NodeCapacityObservation~new("N1",1,1,base,ten,512,512,1,0,0,0,"obs")
if \r~observeCapacity(obs) then call fail "capacity"
req=.JobNodeRequirement~new(.array~of("GB"))
job=.JobPlacementRequest~new("J1",req,"OWNER")
alloc=.JobNodeAllocator~new(r)
d=alloc~allocate(job,base,2)
if \d~placed then call fail "placement"
if d~lease~issuedEpochMs\==base | d~lease~expiresEpochMs\==two then call fail "lease timestamps"
if \alloc~verifyLease(d~lease,job,one) then call fail "early expiry"
if alloc~verifyLease(d~lease,job,two) then call fail "late expiry"
renewed=alloc~renewPlacement(d~lease,job,one,100)
if \renewed~placed then call fail "renewal"
if renewed~lease~issuedEpochMs\==one | renewed~lease~expiresEpochMs\==ten then call fail "renewal capacity bound"
if \alloc~verifyLease(renewed~lease,job,three) then call fail "renewed lease"
say "PASS placement and renewal preserve millisecond epochs under NUMERIC DIGITS 9"
exit 0
fail:
  parse arg message
  say "FAIL" message
  exit 1
::requires "JobNodeAllocator.cls"

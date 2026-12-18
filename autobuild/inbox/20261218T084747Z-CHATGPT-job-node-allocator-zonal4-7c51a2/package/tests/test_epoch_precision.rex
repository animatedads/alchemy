/* Precision regression for authority-bearing millisecond epochs. */
numeric digits 9
base="1770000000000"
t1="1770000000001"
t2="1770000000002"

if .JobNodeEpochMs~normalize(base)<>base then call fail "normalize lost millisecond epoch"
if .JobNodeEpochMs~add(base,1)<>t1 then call fail "add collapsed adjacent millisecond"
if \.JobNodeEpochMs~lt(base,t1) then call fail "lt collapsed adjacent millisecond"
if \.JobNodeEpochMs~ge(t1,t1) then call fail "exact expiry comparison failed"

cap=.NodeCapabilityStatement~new("N1",1,"P",.array~of("GB"),.array~new,.array~new,.array~new,.array~new,.array~new,"X86_64",1024,1024,1,.true)
obs=.NodeCapacityObservation~new("N1",1,1,base,t2,512,512,1,0,0,0,"OBS")
if obs~isExpired(t1) then call fail "capacity expired one millisecond early"
if \obs~isExpired(t2) then call fail "capacity did not expire at exact millisecond"

lease=.JobNodePlacementLease~new("P1","J1","N1","OWNER",1,1,base,t2,"R","C","O",1,"PR","","",1,0,"")
if lease~isExpired(t1) then call fail "lease expired one millisecond early"
if \lease~isExpired(t2) then call fail "lease did not expire at exact millisecond"
canon=lease~canonical
if canon~pos("issued="||base)=0 | canon~pos("expires="||t2)=0 then call fail "canonical lease lost exact epoch"

hb=.JobNodeHeartbeat~new("N1",1,1,base,t2,"HB","")
if hb~isExpired(t1) then call fail "heartbeat expired one millisecond early"
if \hb~isExpired(t2) then call fail "heartbeat did not expire at exact millisecond"
if hb~canonical~pos("issued="||base)=0 | hb~canonical~pos("expires="||t2)=0 then call fail "canonical heartbeat lost exact epoch"

say "PASS precision-safe millisecond epoch contract under caller NUMERIC DIGITS 9"
exit 0

fail:
  parse arg message
  say "FAIL" message
  exit 1

::requires "JobNodeAllocator.cls"
::requires "JobNodeLiveness.cls"

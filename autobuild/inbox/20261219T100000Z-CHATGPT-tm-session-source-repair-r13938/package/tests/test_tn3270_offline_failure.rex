t=.FailingTransport~new
s=.TN3270LiveSession~new(t,.TN3270Wire~new,"OFFLINE")
owner=.Object~new
other=.Object~new
r=s~claimExclusiveOwner(owner)
if \r~ok then call fail "claim"
r=s~open(other)
if r~ok | t~opens<>0 then call fail "wrong owner opened transport"
r=s~open(owner)
if r~ok | t~opens<>1 | s~state<>"ERROR" then call fail "open failure not propagated"
r=s~close(other)
if r~ok | t~closes<>0 then call fail "wrong owner closed transport"
r=s~close(owner)
if \r~ok | t~closes<>1 | s~state<>"CLOSED" then call fail "owner close"
r=s~releaseExclusiveOwner(owner)
if \r~ok then call fail "release"
say "PASS TN3270 offline failure paths"
exit 0
fail: procedure
 parse arg why
 say "FAIL" why
 exit 1
::class FailingTransport public
::attribute opens get
::attribute closes get
::method init
 expose opens closes
 opens=0; closes=0
::method open
 expose opens
 opens=opens+1
 return .TerminalResult~failure("OFFLINE_OPEN_FAILURE")
::method close
 expose closes
 closes=closes+1
 return .TerminalResult~success(.true)
::requires "TN3270LiveSession.cls"

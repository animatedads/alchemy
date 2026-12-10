/* Architecture: Tom Dyer. Code: ChatGPT. Isolated lifecycle fixture. */
s=.FixtureServer~new
h=.SipServiceLifecycle~new(s)
call check h~state=="BOUND" & h~boundPort==5060,"bound after server port check"
call check h~poll(0.25)[1]=="timeout" & s~polls==1,"poll delegates"
call check rejectPoll(h,2),"unbounded poll refused"
call check s~polls==1 & h~state=="BOUND","invalid request has no side effect"
call check h~close & h~state=="STOPPED" & h~boundPort==0,"close withdraws local readiness"
call check h~close & s~closes==1,"idempotent close"
call check rejectPoll(h,0) & s~polls==1,"stopped service cannot poll"
s=.FixtureServer~new; s~port=0
call check rejectBoot(s) & s~closes==1,"failed bind closes server"
s=.FixtureServer~new; h=.SipServiceLifecycle~new(s); s~failPoll=.true
call check rejectPoll(h,0) & h~state=="FAILED" & s~closes==1 & h~boundPort==0,"poll fault closes and fails"
call check \h~close & s~closes==1,"failed service not reported stopped"
s=.FixtureServer~new; h=.SipServiceLifecycle~new(s); s~failClose=.true
call check \h~close & h~state=="FAILED" & h~boundPort==0,"close fault not reported stopped"
call check \h~close & s~closes==1,"failed close not retried blindly"
s=.FixtureServer~new; h=.SipServiceLifecycle~new(s); s~haltPoll=.true
call check haltPoll(h) & h~state=="STOPPED" & s~closes==1,"halt closes and propagates"
say "PASS SIP service lifecycle 13 assertions"
exit 0
check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array("FAIL" label)
  say "PASS" label
  return
rejectPoll: procedure
  use strict arg host,timeout
  signal on syntax name rejected
  ignore=host~poll(timeout)
  return .false
rejected:
  return .true
haltPoll: procedure
  use strict arg host
  signal on halt name halted
  ignore=host~poll(0)
  return .false
halted:
  return .true
rejectBoot: procedure
  use strict arg server
  signal on syntax name rejected
  ignore=.SipServiceLifecycle~new(server)
  return .false
rejected:
  return .true
::requires "sip_service_lifecycle.cls"
::class FixtureServer
::attribute port
::attribute polls get
::attribute closes get
::attribute failPoll
::attribute failClose
::attribute haltPoll
::method init
  expose port polls closes failPoll failClose haltPoll
  port=5060; polls=0; closes=0; failPoll=.false; failClose=.false; haltPoll=.false
::method poll
  expose polls failPoll haltPoll
  use strict arg seconds
  polls+=1
  if haltPoll then raise halt
  if failPoll then raise syntax 88.900 array("fixture poll failure")
  return .array~of("timeout")
::method close
  expose closes failClose
  closes+=1
  if failClose then raise syntax 88.900 array("fixture close failure")

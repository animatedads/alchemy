/* MX wire edge may receive local mail, never authenticate a relay.
   It also cannot accept truncated DATA. */
svc=.FixtureService~new
server=.SmtpWireServer~new(svc)
socket=.FixtureSocket~new(.array~of("EHLO client.test","MAIL FROM:<a@outside.test>","RCPT TO:<b@local.test>","DATA","Subject: truncated","","body"))
server~serveClient(socket)
if svc~accepts<>0 then do; say "FAIL accepted truncated DATA"; exit 1; end
socket=.FixtureSocket~new(.array~of("EHLO client.test","MAIL FROM:<a@outside.test>","RCPT TO:<b@local.test>","DATA","Subject: complete","","body",".","QUIT"))
server~serveClient(socket)
if svc~accepts<>1 | svc~relayAllowed then do; say "FAIL MX boundary"; exit 1; end
say "test_mx_ingress_boundary: PASS"
exit 0
::class FixtureService
::attribute accepts get
::attribute relayAllowed get
::method init
  expose accepts relayAllowed
  accepts=0; relayAllowed=.true
::method acceptInbound
  expose accepts relayAllowed
  use strict arg session,message,allowRelay
  accepts+=1; relayAllowed=allowRelay
  return .SmtpResult~success
::class FixtureSocket
::method init
  expose lines i
  use strict arg lines
  i=1
::method recv
  expose lines i
  use strict arg n
  if i>lines~items then return ""
  out=lines[i]||"0d0a"x; i+=1; return out
::method send
  use strict arg data
  return data~length
::method close
  return .true
::method string
  return "fixture"
::requires "SmtpWireServer.cls"
::requires "SmtpCore.cls"

/* Adapts one verified fixture request/session to the already accepted
 * GridMailDemoHost. This is not a replacement Queue Fabric transport or
 * production remote-submission codec. It admits only one exact test request. */
::class SmtpXtpDemoMailbox public
::method init
  expose request session
  use strict arg request,session
::method recv
  expose request session
  use strict arg name
  if name<>"SMTP1" then return .nil
  if \ .SmtpXtpFixture~bound(session,"acceptor",.SmtpXtpFixture~ALICE,.SmtpXtpFixture~ALICE_KEY) then raise syntax 88.900 array("Native XTP admission evidence lost")
  msg=request; request=.nil
  return msg
::method incarnation
  use strict arg name
  if name=="APP1" then return 1
  return .nil
::method say
  use strict arg who,zone,line
  say who zone line
::method send
  expose session
  use strict arg origin,destination,msg
  if origin<>"SMTP1" | destination<>"APP1" then return .false
  if \ .SmtpXtpFixture~bound(session,"acceptor",.SmtpXtpFixture~ALICE,.SmtpXtpFixture~ALICE_KEY) then return .false
  return .SmtpXtpFixture~transmit(session,msg["type"]||"|"||msg["requestId"]||"|"||msg["spoolId"]||"|"||msg["code"])
::requires "SmtpXtpFixture.cls"

/* svc_task.rex: the emulator's xtpqf_task.rex (dev22, Claude (Opus 5.5), grid chat) with the receiving end replaced by
   the grid kit G7.1's QueueXtpSessionService (unchanged) and a handler that hands each frame to QueueXtpListener's own
   checks.  Probe by Claude (Opus 5.5), node-deploy chat, 13 Dec 2026.  Architecture: Tom Dyer.
   Was: xtpqf_task.rex ME OTHER N KEY RUNDIR -- one task of tests/unit_xtpqf.sh: a Queue Fabric manager that receives over
   QueueXtpListener and sends N messages to the other task over QueueXTPClientTransport, both at once, on XTP
   sessions over UDP.  The TWOWAY case Estate Jobs' kit check found deadlocked on Queue Fabric's TCP transport.
   rexxos_grid_emulator v0.1-dev22.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 13 Dec 2026. */
parse arg me other n key run .
provider=gridInstallCrypto()
call value "XTP_ROUTE_FILE", run"/routes.tsv", "ENVIRONMENT"
codec=.QueueGraphPayloadCodec~new
mgr=.ObjectQueueManager~new(run"/"me".in", codec, "admin")
ignore=mgr~createQueue("INBOX", "PERMANENT", "GRID", 1000, "admin"); ignore=mgr~grant("INBOX", "grid-peer", .QueueAccess~PUT, "admin")
fab=.QueueChannelFabric~new("GRID."me, mgr, .QueueInProcessTransport~new, "admin")
ignore=fab~defineReceiverChannel("IN."other, "GRID."other, "grid-peer", "TEMPORARY", "admin"); ignore=fab~startReceiverChannel("IN."other, "admin")
lis=.KitHandler~new("GRID."me, "127.0.0.1", 0, fab)
ignore=lis~trustPeer("GRID."other, "grid-peer", "k1", key, .array~of("127.0.0.1"))
svc=.nil
do 24 while svc==.nil
  port=random(41000, 60999); route=.QueueXtpListener~routeName("GRID."me, port)
  call xtpRouteWrite run"/routes.tsv", route, "127.0.0.1:"port
  svc=newService(route, lis)
end
if svc==.nil then do; say "FAIL" me "no session service"; exit 1; end
call lineout run"/"me".port", port; call lineout run"/"me".port"
say me "listening on route" route "(kit QueueXtpSessionService, carrier" svc~carrier") crypto" provider
srv=.SvcServer~new(svc); srv~go
do 400 until SysFileExists(run"/"other".port"); call SysSleep 0.05; end
op=linein(run"/"other".port")
smgr=.ObjectQueueManager~new(run"/"me".out", codec, "admin")
ignore=smgr~createQueue("XMIT", "TEMPORARY", "GRID", 64, "admin")
tr=.QueueXTPClientTransport~new("queue.transport", "admin", .nil, .nil, "none")
ignore=tr~registerEndpoint("GRID."other, .QueueXtpListener~routeName("GRID."other, op), run"/routes.tsv", "grid-peer", "k1", key, 3000, 3)
sf=.QueueChannelFabric~new("GRID."me, smgr, tr, "admin")
ignore=sf~defineSenderChannel("LINK", "XMIT", "GRID."other, "IN."me, "admin", "grid-peer", 1, "TEMPORARY", "admin"); ignore=sf~startSenderChannel("LINK", "admin")
ignore=sf~defineRemoteQueue("REMOTE", "INBOX", "GRID."other, "XMIT", "LINK", "GRID", "TEMPORARY", "admin", "admin"); ignore=sf~grantRemotePut("REMOTE", "producer", "admin")
t0=time("E"); bad=0
do i=1 to n
  o=.table~new; o["securityDomain"]="GRID"
  r=sf~put("REMOTE", me" says "i, o, "producer"); if \r~ok then bad+=1
  r=sf~pump("LINK", 1, "admin"); if \r~ok then do; bad+=1; say me "pump" r~code r~detail~makeString~left(100); ignore=sf~startSenderChannel("LINK", "admin"); end
end
sentT=time("E")-t0; call lineout "STDERR", "TRACE sent"
got=0; inOrder=1
do 800 while got<n
  g=mgr~get("INBOX", "admin")
  if \g~ok then do; call SysSleep 0.05; iterate; end
  got+=1; call lineout "STDERR", "TRACE got" got; if g~value~payload\==other" says "got then inOrder=0
end
call lineout "STDERR", "TRACE stopping"; srv~stop; call lineout "STDERR", "TRACE stopped"
say "RESULT" me "sent" n-bad "of" n "in" format(sentT,,2)"s; received" got "of" n"; in order" inOrder"; refused by service" svc~refused
exit (bad>0 | got<n | \inOrder)
::routine newService
  use strict arg route, handler
  signal on syntax name nope
  return .QueueXtpSessionService~new(route, "queue.transport", handler, 10000, 5000, , "none", .nil, "udp")
nope:
  return .nil
::class SvcServer
::method init
  expose svc
  use strict arg svc
::method go
  expose svc
  reply
  ignore=svc~run(0, 250)
::method stop unguarded
  expose svc
  svc~stop
/* the probe's only new code: the kit service calls handle(frame, carrier, source); the emulator's checks answer it */
::class KitHandler subclass QueueXtpListener
::method handle
  use strict arg frame, carrier, source
  return self~answer(frame, source)[1]
::requires "QueueXtpSessionService.cls"
::requires "QueueXtpListener.cls"
::requires "GridEmulator.cls"

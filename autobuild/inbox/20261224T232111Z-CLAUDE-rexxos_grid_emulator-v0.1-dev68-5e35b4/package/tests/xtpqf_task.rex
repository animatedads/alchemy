/* xtpqf_task.rex ME OTHER N KEY RUNDIR -- one task of tests/unit_xtpqf.sh: a Queue Fabric manager that receives over
   QueueXtpListener and sends N messages to the other task over QueueXTPClientTransport, both at once, on XTP
   sessions over UDP.  The TWOWAY case Estate Jobs' kit check found deadlocked on Queue Fabric's TCP transport.
   rexxos_grid_emulator v0.1-dev22; dev26: the receiver is the grid kit's QueueXtpSessionService.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 13 Dec 2026. */
parse arg me other n key run .
provider=gridInstallCrypto()
call value "XTP_ROUTE_FILE", run"/routes.tsv", "ENVIRONMENT"
codec=.QueueGraphPayloadCodec~new
mgr=.ObjectQueueManager~new(run"/"me".in", codec, "admin")
ignore=mgr~createQueue("INBOX", "PERMANENT", "GRID", 1000, "admin"); ignore=mgr~grant("INBOX", "grid-peer", .QueueAccess~PUT, "admin")
fab=.QueueChannelFabric~new("GRID."me, mgr, .QueueInProcessTransport~new, "admin")
ignore=fab~defineReceiverChannel("IN."other, "GRID."other, "grid-peer", "TEMPORARY", "admin"); ignore=fab~startReceiverChannel("IN."other, "admin")
lis=.QueueXtpListener~new("GRID."me, "127.0.0.1", 0, fab)
ignore=lis~trustPeer("GRID."other, "grid-peer", "k1", key, .array~of("127.0.0.1"))
if \lis~start then do; say "FAIL" me "listener:" lis~lastError; exit 1; end
call lineout run"/"me".port", lis~port; call lineout run"/"me".port"
say me "listening on route" .QueueXtpListener~routeName("GRID."me, lis~port) "crypto" provider
srv=.XtpqfServer~new(lis); srv~go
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
sentT=time("E")-t0
got=0; inOrder=1
do 800 while got<n
  g=mgr~get("INBOX", "admin")
  if \g~ok then do; call SysSleep 0.05; iterate; end
  got+=1; if g~value~payload\==other" says "got then inOrder=0
end
srv~stop
say "RESULT" me "sent" n-bad "of" n "in" format(sentT,,2)"s; received" got "of" n"; in order" inOrder"; refused by listener" lis~refused
exit (bad>0 | got<n | \inOrder)
::class XtpqfServer
::method init
  expose lis on
  use strict arg lis; on=1
::method go
  expose lis on
  reply
  ignore=lis~serve          /* dev26: the grid kit's session service serves until stop */
::method stop unguarded
  expose on lis
  on=0; ignore=lis~stop
::requires "QueueXtpListener.cls"
::requires "GridEmulator.cls"

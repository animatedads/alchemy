/* xtpqf_task.rex ME OTHER N KEY RUNDIR -- one task of tests/unit_xtpqf.sh: a Queue Fabric manager that receives over
   QueueXtpListener and sends N messages to the other task over QueueXTPClientTransport, both at once, on XTP
   sessions over UDP.  The TWOWAY case Estate Jobs' kit check found deadlocked on Queue Fabric's TCP transport.
   rexxos_grid_emulator v0.1-dev22.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 13 Dec 2026. */
parse arg me other n key run .
bridge=value("QF_CRYPTO_FOREIGN_BRIDGE",,"ENVIRONMENT")
if bridge=="" then exit 2
installed=.CryptoForeignRuntimeInstaller~install(bridge)
digest=.CryptoHash~hashString("abc","SHA256")
e=installed["broker"]~lastEvidence
if digest~lower\=="ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" then exit 2
if e~outcomeCode\=="COMPLETED" | e~providerId\=="foreign.openssl.crypto" then exit 2
provider=e~providerId
call value "XTP_ROUTE_FILE", run"/routes.tsv", "ENVIRONMENT"
codec=.QueueGraphPayloadCodec~new
mgr=.ObjectQueueManager~new(run"/"me".in", codec, "admin")
ignore=mgr~createQueue("INBOX", "PERMANENT", "GRID", 1000, "admin"); ignore=mgr~grant("INBOX", "grid-peer", .QueueAccess~PUT, "admin")
fab=.QueueChannelFabric~new("GRID."me, mgr, .QueueInProcessTransport~new, "admin")
ignore=fab~defineReceiverChannel("IN."other, "GRID."other, "grid-peer", "TEMPORARY", "admin"); ignore=fab~startReceiverChannel("IN."other, "admin")
lis=.QueueXtpListener~new("GRID."me, "127.0.0.1", 0, fab, , , "queue.transport.qgraph2")
ignore=lis~trustPeer("GRID."other, "grid-peer", "k1", key, .array~of("127.0.0.1"))
if \lis~start then do; say "FAIL" me "listener:" lis~lastError; exit 1; end
call lineout run"/"me".port", lis~port; call lineout run"/"me".port"
say me "listening on route" .QueueXtpListener~routeName("GRID."me, lis~port) "crypto" provider
srv=.XtpqfServer~new(lis); srv~go
do 400 until SysFileExists(run"/"other".port"); call SysSleep 0.05; end
op=linein(run"/"other".port")
smgr=.ObjectQueueManager~new(run"/"me".out", codec, "admin")
ignore=smgr~createQueue("XMIT", "PERMANENT", "GRID", 64, "admin")
wireCodec=.QueueGraphBinaryCodec~new(codec~typeRegistry)
tr=.QueueXTPClientTransport~new("queue.transport.qgraph2", "admin", wireCodec, .nil, "none")
ignore=tr~registerEndpoint("GRID."other, .QueueXtpListener~routeName("GRID."other, op), run"/routes.tsv", "grid-peer", "k1", key, 3000, 6)
sf=.QueueChannelFabric~new("GRID."me, smgr, tr, "admin")
ignore=sf~defineSenderChannel("LINK", "XMIT", "GRID."other, "IN."me, "admin", "grid-peer", 1, "TEMPORARY", "admin"); ignore=sf~startSenderChannel("LINK", "admin")
ignore=sf~defineRemoteQueue("REMOTE", "INBOX", "GRID."other, "XMIT", "LINK", "GRID", "TEMPORARY", "admin", "admin"); ignore=sf~grantRemotePut("REMOTE", "producer", "admin")
sizes=.array~of(4,160,256,512)
if n\=sizes~items then exit 2
t0=time("E"); bad=0
do i=1 to n
  o=.table~new; o["securityDomain"]="GRID"
  o["persistent"]=.true
  payload=me" says "i||xrange("00"x,"ff"x)~copies(sizes[i])||"00ff"x
  r=sf~put("REMOTE", payload, o, "producer"); if \r~ok then bad+=1
  r=sf~pump("LINK", 1, "admin"); if \r~ok then do; bad+=1; say me "pump" r~code r~detail~makeString~left(100); ignore=sf~startSenderChannel("LINK", "admin"); end
  actual=tr~rpc~lastFrameBytes
  say "WIRE" me i payload~length actual
  if actual<payload~length | actual>payload~length+2048 then do; say "FAIL wire overhead"; bad+=1; end
end
sentT=time("E")-t0
got=0; inOrder=1
do 800 while got<n
  g=mgr~get("INBOX", "admin")
  if \g~ok then do; call SysSleep 0.05; iterate; end
  got+=1; expected=other" says "got||xrange("00"x,"ff"x)~copies(sizes[got])||"00ff"x
  if g~value~payload\==expected then inOrder=0
end
extra=mgr~get("INBOX","admin")
if extra~ok then do; say "FAIL duplicate"; exit 5; end
if smgr~depth("XMIT","admin")~value["ready"]\=0 then do; say "FAIL sender retained"; exit 3; end
call lineout run"/"me".done","done"; call lineout run"/"me".done"
do 400 until SysFileExists(run"/"other".done"); call SysSleep 0.05; end
if \SysFileExists(run"/"other".done") then do; say "FAIL peer not done"; exit 4; end
srv~stop; srv~awaitStopped; ignore=lis~stop
say "RESULT" me "sent" n-bad "of" n "in" format(sentT,,2)"s; received" got "of" n"; in order" inOrder"; refused by listener" lis~refused
exit (bad>0 | got<n | \inOrder)
::class XtpqfServer
::method init
  expose lis on done
  use strict arg lis; on=1; done=.false
::method go
  expose lis on done
  reply
  do while on; ignore=lis~serveOne; end
  done=.true
::method stop unguarded
  expose on
  on=0
::method awaitStopped
  expose done
  guard on when done
::requires "QueueXtpListener.cls"
::requires "CryptoForeignRuntimeProvider.cls"

::requires "QueueGraphBinaryCodec.cls"

/* QueueXtpListener.cls -- the receiving end of queue.transport/2 over XTP sessions on UDP, into a Queue Fabric
 * channel fabric.  The XTP counterpart of Queue Fabric's QueueSocketListener (same calls: trustPeer, start, serveOne,
 * stop, port), so a task that talks Queue Fabric over TCP can move to XTP over UDP by changing two lines.
 * rexxos_grid_emulator v0.1-dev22.
 *
 * Architecture: Tom Dyer (13 Dec 2026: "you need to ensure that queue fabric can be carried between tasks on the
 * emulator.  I would suggest using xtp over udp").  Coding: Claude (Opus 5.5).
 *
 * The sender is Queue Fabric's own QueueXTPClientTransport (ObjectQueueXTPTransport.cls, the grid kit's deps/qf,
 * carried here unchanged): registerEndpoint(remoteManager, .QueueXtpListener~routeName(remoteManager, port),
 * routeFile, principal, keyId, keyHex).  Frames are sealed and authenticated by Queue Fabric's link key
 * (QueueXTPWire); the XTP session is the carrier (protection 'none': loopback inside one machine).  This class answers
 * DELIVER (into the fabric's receiver channel named in the frame, which checks its source manager) and PROBE, as the
 * grid's QueueXtpRequestHandler does, without the grid's own services.
 *
 * Routes.  Every listener and sender of one run share one XTP route file (XTP_ROUTE_FILE).  start writes this
 * listener's route, QX.<manager>.<port>  4  udp  127.0.0.1:<port>, appended under a lock, then listens on it;
 * port 0 picks a free port.  A revived unit listens on a new port under a new route name.
 *
 *   lis=.QueueXtpListener~new("GRID.MI1", "127.0.0.1", 0, fabric)
 *   ignore=lis~trustPeer("GRID.MU-LON", "grid-peer", "k1", keyHex, .array~of("127.0.0.1"))
 *   if lis~start then do while running; r=lis~serveOne; end      -- r: QueueOperationResult
 */
::class QueueXtpListener public
::constant SERVICE "queue.transport"
::attribute managerName get
::attribute port get
::attribute lastError get
::method served
  expose svc
  if svc==.nil then return 0
  return svc~served
::method refused
  expose svc
  if svc==.nil then return 0
  return svc~refused
::method sessionService      /* dev26: the grid kit's QueueXtpSessionService that receives for this listener */
  expose svc
  return svc
::method module_version class
  return "0.1-dev26"
::method module_lastChanged class
  return "2026-12-13"
::method routeName class            /* the XTP route a sender names for this listener */
  use strict arg managerName, port
  return "QX."managerName"."port

::method init
  expose managerName bindHost port fab codec peers svc lastError acceptMs
  use strict arg managerName, bindHost, port, fab, codec=.nil, acceptMs=250
  if codec==.nil then codec=fab~queueManager~payloadCodec
  if codec~hasMethod("typeRegistry") then ignore=codec~typeRegistry~register(.QueueTransmissionEnvelope~PERSISTENT_TYPE, .QueueTransmissionEnvelopeFactory~new)
  peers=.table~new; svc=.nil; lastError=""

::method trustPeer
  expose peers
  use strict arg sourceManager, principal, keyId, keyHex, allowedIps
  p=.directory~new; p["principal"]=principal; p["key_id"]=keyId; p["key_hex"]=keyHex~lower; p["ips"]=allowedIps
  peers[sourceManager"|"principal"|"keyId]=p
  return p

::method start
  expose managerName bindHost port svc lastError
  routeFile=value("XTP_ROUTE_FILE",,"ENVIRONMENT")
  if routeFile=="" then do; lastError="XTP_ROUTE_FILE_UNSET"; return .false; end
  tries=1; if port=0 then tries=24
  do t=1 to tries
    p=port; if p=0 then p=random(41000, 60999)
    name=.QueueXtpListener~routeName(managerName, p)
    call xtpRouteWrite routeFile, name, bindHost":"p
    s=self~open(name)
    if s\==.nil then do; svc=s; port=p; return .true; end
  end
  return .false
/* dev26 (REQ-00011425): the receiving end is the grid kit's own QueueXtpSessionService, unchanged, so the emulator
   has the same request deadline (10 s), reply deadline (5 s), size bound (MAX_FRAME_BYTES) and "QF XTP SESSION" journal
   lines as ED209M.  This object is its handler: the checks below answer each request.  Up to dev25 this class read
   the sessions itself. */
::method open private           /* the kit's session service on this route, or .nil (lastError says why) */
  expose lastError
  use strict arg name
  signal on syntax name bindFailed
  return .QueueXtpSessionService~new(name, self~SERVICE, self, 10000, 5000, , "none", .nil, "udp")
bindFailed:
  lastError="LISTEN_FAILED:" condition("O")["ADDITIONAL"]~makeString~left(160)
  return .nil

::method serve                  /* serve until stop: the kit service's own loop */
  expose svc acceptMs
  if svc==.nil then return 0
  return svc~run(0, acceptMs)

::method stop unguarded         /* the kit service's stop is unguarded since G7.2; it ends serve within acceptMs */
  expose svc
  if svc\==.nil then svc~stop
  return .true

::method handle unguarded       /* called by the kit service: request bytes in, reply bytes out */
  use strict arg frame, carrier, source
  return self~answer(frame, source)[1]

/* the reply bytes for one request, and the result for the caller */
::method answer private
  expose managerName fab codec peers
  use strict arg frame, source
  peek=.QueueXTPWire~parse(frame)
  if peek==.nil then return .array~of("UNAUTHENTICATED:XTP_FRAME_INVALID", .QueueOperationResult~failure("XTP_FRAME_INVALID", source))
  p=peers[peek["source_manager"]"|"peek["principal"]"|"peek["key_id"]]
  if p==.nil then return .array~of("UNAUTHENTICATED:PEER_NOT_TRUSTED", .QueueOperationResult~failure("PEER_NOT_TRUSTED", peek["source_manager"]))
  ip=source; if ip~pos(":")>0 then ip=ip~left(ip~lastPos(":")-1)
  ok=0; do a over p["ips"]; if a==ip then ok=1; end
  if \ok then return self~fail(peek, p, "SOURCE_BINDING_MISMATCH", ip)
  if peek["destination_manager"]\==managerName then return self~fail(peek, p, "DESTINATION_MANAGER_MISMATCH", peek["destination_manager"])
  opened=.QueueXTPWire~open(p["key_hex"], frame, "REQ")
  if \opened~ok then return self~fail(peek, p, opened~code, opened~detail)
  cmd=.QueueRecordCodec~decode(opened~value["plaintext"])
  if cmd==.nil then return self~fail(peek, p, "TRANSPORT_COMMAND_INVALID", "")
  if cmd~items<2 then return self~fail(peek, p, "TRANSPORT_COMMAND_INVALID", "")
  if cmd[2]\==.QueueXTPTransportBuild~PROTOCOL then return self~fail(peek, p, "TRANSPORT_COMMAND_INVALID", "")
  if cmd[1]=="PROBE" then
    return .array~of(self~respond(peek, p, .QueueRecordCodec~encode("HEALTH", .array~of(.QueueXTPTransportBuild~PROTOCOL, "OK", .QueueClock~timestamp))), .QueueOperationResult~success(.nil, "PROBE"))
  if cmd[1]\=="DELIVER" | cmd~items\=3 then return self~fail(peek, p, "DELIVERY_INVALID", cmd[1])
  signal on syntax name badEnvelope
  envelope=codec~decode(cmd[3])
  signal off syntax
  receive=fab~receiveEnvelope(envelope, peek["receiver_channel"], peek["principal"])
  okText="0"; if receive~ok then okText="1"
  tid=""; pid=""; qn=""; at=""; rs=""; dup="0"
  r=receive~value
  if r\==.nil then do
    if r~hasMethod("TRANSFERID") then tid=r~transferId
    if r~hasMethod("PACKAGEID") then pid=r~packageId
    if r~hasMethod("QUEUENAME") then qn=r~queueName
    if r~hasMethod("ACCEPTEDAT") then at=r~acceptedAt
    if r~hasMethod("SOURCEMANAGER") then rs=r~sourceManager
    if r~hasMethod("DUPLICATE") then if r~duplicate then dup="1"
  end
  plain=.QueueRecordCodec~encode("RESULT", .array~of(.QueueXTPTransportBuild~PROTOCOL, okText, receive~code, receive~detail, tid, pid, qn, at, rs, dup))
  return .array~of(self~respond(peek, p, plain), receive)
badEnvelope:
  return self~fail(peek, p, "ENVELOPE_DECODE_FAILED", "")

::method respond private
  expose managerName
  use strict arg h, p, plain
  return .QueueXTPWire~response(p["key_hex"], h["correlation"], managerName, h["source_manager"], h["receiver_channel"], h["principal"], h["key_id"], h["nonce"], plain)
::method fail private
  use strict arg h, p, code, detail
  plain=.QueueRecordCodec~encode("RESULT", .array~of(.QueueXTPTransportBuild~PROTOCOL, "0", code, detail, "", "", "", "", "", "0"))
  return .array~of(self~respond(h, p, plain), .QueueOperationResult~failure(code, detail))

/* One route file per run, shared by every process.  Lines are only ever appended, each whole, under a lock (a
   directory: mkdir is atomic), so a reader (libxtp, at every open) sees a route complete or not at all.  ooRexx's
   SysFileMove and File~renameTo will not replace a file, so the file is never rewritten.  A route is never removed:
   its name holds the port, so a stale one names nothing a sender asks for. */
::routine xtpRouteWrite public
  use strict arg file, name, destination
  lock=file".lock"
  do i=1 to 500
    if SysMkDir(lock)=0 then leave
    call SysSleep 0.01
  end
  new=\SysFileExists(file)
  s=.stream~new(file); ignore=s~open("write append")
  text=""
  if new then text="#peer	layer	carrier	destination	interface	metric	enabled	wire_filters	multicast"||"0a"x
  text=text||name"	4	udp	"destination"		10	1	none	0"||"0a"x
  ignore=s~charout(text)
  ignore=s~close
  call SysRmDir lock
  return

::requires "ObjectQueueXTPTransport.cls"
::requires "QueueXtpSessionService.cls"    /* dev26: the grid kit G7.2 receiver */
::requires "ObjectQueueChannels.cls"

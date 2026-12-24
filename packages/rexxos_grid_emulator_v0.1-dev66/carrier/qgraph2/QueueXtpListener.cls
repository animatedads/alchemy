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
::attribute served get
::attribute refused get
::method module_version class
  return "0.1-dev22"
::method module_lastChanged class
  return "2026-12-13"
::method routeName class            /* the XTP route a sender names for this listener */
  use strict arg managerName, port
  return "QX."managerName"."port

::method init
  expose managerName bindHost port fab codec peers lis lastError served refused acceptMs serviceName
  use strict arg managerName, bindHost, port, fab, codec=.nil, acceptMs=250, serviceName="queue.transport"
  if serviceName\=="queue.transport" & serviceName\=="queue.transport.compact" & serviceName\=="queue.transport.stream" & serviceName\=="queue.transport.qgraph2" then raise syntax 88.900 array("Unsupported Queue XTP service profile")
  if serviceName=="queue.transport.qgraph2" then do
    if codec==.nil then codec=.QueueGraphBinaryCodec~new(fab~queueManager~payloadCodec~typeRegistry)
    else if \codec~isA(.QueueGraphBinaryCodec) then raise syntax 88.900 array("QGRAPH2 transport codec required")
  end
  else if codec==.nil then codec=fab~queueManager~payloadCodec
  if codec~hasMethod("typeRegistry") then ignore=codec~typeRegistry~register(.QueueTransmissionEnvelope~PERSISTENT_TYPE, .QueueTransmissionEnvelopeFactory~new)
  peers=.table~new; lis=.nil; lastError=""; served=0; refused=0

::method trustPeer
  expose peers
  use strict arg sourceManager, principal, keyId, keyHex, allowedIps
  p=.directory~new; p["principal"]=principal; p["key_id"]=keyId; p["key_hex"]=keyHex~lower; p["ips"]=allowedIps
  peers[sourceManager"|"principal"|"keyId]=p
  return p

::method start
  expose managerName bindHost port lis lastError
  routeFile=value("XTP_ROUTE_FILE",,"ENVIRONMENT")
  if routeFile=="" then do; lastError="XTP_ROUTE_FILE_UNSET"; return .false; end
  tries=1; if port=0 then tries=24
  do t=1 to tries
    p=port; if p=0 then p=random(41000, 60999)
    name=.QueueXtpListener~routeName(managerName, p)
    call xtpRouteWrite routeFile, name, bindHost":"p
    l=self~open(name)
    if l\==.nil then do; lis=l; port=p; return .true; end
  end
  return .false
::method open private           /* the session listener on this route, or .nil (lastError says why) */
  expose lastError serviceName
  use strict arg name
  signal on syntax name bindFailed
  return .XtpSessionListener~new(name, serviceName, .false)
bindFailed:
  lastError="LISTEN_FAILED:" condition("O")["ADDITIONAL"]~makeString~left(160)
  return .nil

::method stop
  expose lis
  if lis==.nil then return .true
  l=lis; lis=.nil
  ignore=l~close
  return .true

/* Accept one session (or wait acceptMs for one) and answer it.  .nil result value: nothing arrived. */
::method serveOne
  expose lis acceptMs served refused lastError serviceName
  if lis==.nil then return .QueueOperationResult~failure("LISTENER_STOPPED")
  signal on syntax name failed
  s=lis~accept(acceptMs)
  if s==.nil then return .QueueOperationResult~success(.nil, "IDLE")
  info=s~info
  source=info["PEER"]~string
  frameLimit=.QueueXTPTransportBuild~MAX_FRAME_BYTES
  if serviceName=="queue.transport.stream" | serviceName=="queue.transport.qgraph2" then frameLimit=.QueueXtpCompactFrame~STREAM_LIMIT
  request=self~readBounded(s,frameLimit,18000) /* one logical message, multiple native packets */
  if request==.nil then do; ignore=s~close(1000); refused+=1; return .QueueOperationResult~failure("XTP_SESSION_ENDED_EMPTY", source); end
  if request~length>frameLimit then do; ignore=s~abort; refused+=1; return .QueueOperationResult~failure("XTP_FRAME_TOO_LARGE", request~length); end
  if serviceName=="queue.transport.compact" | serviceName=="queue.transport.stream" | serviceName=="queue.transport.qgraph2" then do
    request=.QueueXtpCompactFrame~unpack(request,frameLimit)
    if request==.nil then do
      ignore=s~abort; refused+=1
      return .QueueOperationResult~failure("XTP_COMPACT_FRAME_INVALID")
    end
  end
  out=self~answer(request, source)
  reply=out[1]
  if serviceName=="queue.transport.compact" | serviceName=="queue.transport.stream" | serviceName=="queue.transport.qgraph2" then do
    reply=.QueueXtpCompactFrame~pack(reply,frameLimit)
    if reply==.nil then do
      ignore=s~abort; refused+=1
      return .QueueOperationResult~failure("XTP_COMPACT_REPLY_REJECTED")
    end
  end
  written=s~write(reply, .true, 5000)
  if written\=reply~length then do
    ignore=s~abort; refused+=1
    return .QueueOperationResult~failure('XTP_WRITE_UNCERTAIN')
  end
  ignore=s~close(1000)
  if \out[2]~ok then refused+=1; else served+=1
  return out[2]
failed:
  co=condition("O"); lastError=co["MESSAGE"]~string~left(160)
  if var("s") then if s\==.nil then do; signal on syntax name gone; ignore=s~abort; end
gone:
  return .QueueOperationResult~failure("XTP_SESSION_ERROR", lastError)

/* Bounded reassembly: do not decode or enqueue anything before complete EOM. */
::method readBounded private
  numeric digits 20
  use strict arg session,limit,budget
  clock=.QueueXtpClock~new
  deadline=clock~nowMs+budget
  out=.mutablebuffer~new('')
  do forever
    remaining=deadline-clock~nowMs
    if remaining<1 then raise syntax 88.900 array('XTP request deadline')
    part=session~read(min(32768,limit-out~length+1),remaining)
    marker=session~lastFlag
    if part==.nil then raise syntax 88.900 array('XTP missing request bytes')
    if out~length+part~length>limit then raise syntax 88.900 array('XTP request size bound')
    if clock~nowMs>=deadline then raise syntax 88.900 array('XTP request deadline')
    if marker=='END' then do
      if out~length=0 & part~length=0 then return .nil
      raise syntax 88.900 array('XTP request ended before EOM')
    end
    if marker=='TIMEOUT' then raise syntax 88.900 array('XTP request timeout')
    if marker\=='' & marker\=='EOM' then raise syntax 88.900 array('XTP request marker invalid')
    if part~length=0 then raise syntax 88.900 array('XTP request made no progress')
    out~append(part)
    if marker=='EOM' then return out~string
  end
/* the reply bytes for one request, and the result for the caller */
::method answer private
  expose managerName fab codec peers serviceName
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
  plain=opened~value["plaintext"]
  if serviceName=="queue.transport.qgraph2" & plain~left(5)=="QFD2!" then do
    graph=.QueueBinaryDeliver~unpack(plain)
    if graph==.nil then return self~fail(peek,p,"BINARY_DELIVER_INVALID","")
    cmd=.array~of("DELIVER",.QueueXTPTransportBuild~PROTOCOL,graph)
  end
  else do
    cmd=.QueueRecordCodec~decode(plain)
    if serviceName=="queue.transport.qgraph2" & cmd\==.nil then do
      if cmd~items>0 then if cmd[1]=="DELIVER" then return self~fail(peek,p,"BINARY_DELIVER_REQUIRED","")
    end
  end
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
::requires "ObjectQueueChannels.cls"

::requires "QueueXtpCompactFrame.cls"

::requires 'QueueXtpSessionWire.cls'

::requires "QueueGraphBinaryCodec.cls"
::requires "QueueBinaryDeliver.cls"

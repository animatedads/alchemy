/* Queue Fabric queue.transport/2 carried by native XTP transactions.
 * No TCP or UDP carrier is used by this adapter: XTP raw IPv4 protocol 36 or direct
 * Ethernet EtherType 0x817D, as the route table chooses.
 * dev4 (Claude (Opus 5.5), 9 Dec 2026): in-process XTP sessions (XTP dev38); no shell,
 * helper process or temporary file.  Architecture: Tom Dyer.
 */

::class QueueXTPTransportBuild public
::constant VERSION "0.1-dev4"
::constant PROTOCOL "queue.transport/2"
::constant CARRIER_PROFILE "queue.transport/2-over-xtp/0.1"
::constant MAX_FRAME_BYTES 49152

::class QueueXTPNonceSource public
::method nextNonceHex
  use strict arg
  s=.stream~new("/dev/urandom")
  signal on notready name failed
  b=s~charin(,32)
  signal off notready
  ignore=s~close
  if b~length<>32 then raise syntax 88.900 array("Queue XTP nonce source returned wrong byte count")
  return c2x(b)~lower
failed:
  signal off notready
  ignore=s~close
  raise syntax 88.900 array("Queue XTP nonce source unavailable")

::class QueueXTPCrypto public
::method seal class
  use strict arg keyHex,direction,correlation,sourceManager,destinationManager,receiverChannel,principal,keyId,nonceHex,plaintext
  rootText=.QueueXTPTransportBuild~CARRIER_PROFILE||"0a"x||direction||"0a"x||correlation||"0a"x||sourceManager||"0a"x||destinationManager||"0a"x||receiverChannel||"0a"x||principal||"0a"x||keyId||"0a"x||nonceHex
  root=.QueueHmacSha512~digest(keyHex,rootText)
  encKey=.QueueHmacSha512~digest(root,"ENC")~left(64)
  macKey=.QueueHmacSha512~digest(root,"MAC")
  streamNonce=.QueueHmacSha512~digest(root,"NONCE")~left(24)
  cipher=.ChaCha20~encrypt(plaintext~string,encKey,streamNonce)
  cipherHex=c2x(cipher)~lower
  authText=rootText||"0a"x||cipherHex
  tag=.QueueHmacSha512~digest(macKey,authText)
  return .array~of(cipherHex,tag)

::method open class
  use strict arg keyHex,direction,correlation,sourceManager,destinationManager,receiverChannel,principal,keyId,nonceHex,cipherHex,tag
  if cipherHex<>"" then if verify(cipherHex,"0123456789abcdef")<>0 | cipherHex~length//2<>0 then return .QueueOperationResult~failure("XTP_SECURE_CIPHERTEXT_INVALID")
  rootText=.QueueXTPTransportBuild~CARRIER_PROFILE||"0a"x||direction||"0a"x||correlation||"0a"x||sourceManager||"0a"x||destinationManager||"0a"x||receiverChannel||"0a"x||principal||"0a"x||keyId||"0a"x||nonceHex
  root=.QueueHmacSha512~digest(keyHex,rootText)
  encKey=.QueueHmacSha512~digest(root,"ENC")~left(64)
  macKey=.QueueHmacSha512~digest(root,"MAC")
  streamNonce=.QueueHmacSha512~digest(root,"NONCE")~left(24)
  expected=.QueueHmacSha512~digest(macKey,rootText||"0a"x||cipherHex)
  if \.QueueHmacSha512~secureEquals(expected,tag~string~lower) then return .QueueOperationResult~failure("XTP_SECURE_AUTHENTICATION_FAILED")
  signal on syntax name decryptFailed
  plain=.ChaCha20~decrypt(x2c(cipherHex),encKey,streamNonce)
  signal off syntax
  return .QueueOperationResult~success(plain)
decryptFailed:
  signal off syntax
  return .QueueOperationResult~failure("XTP_SECURE_DECRYPT_FAILED")

::class QueueXTPWire public
::method request class
  use strict arg keyHex,correlation,sourceManager,destinationManager,receiverChannel,principal,keyId,nonceHex,plaintext
  sealed=.QueueXTPCrypto~seal(keyHex,"C2S",correlation,sourceManager,destinationManager,receiverChannel,principal,keyId,nonceHex,plaintext)
  return .QueueRecordCodec~encode("QFXTP",.array~of(.QueueXTPTransportBuild~PROTOCOL,"REQ",correlation,sourceManager,destinationManager,receiverChannel,principal,keyId,nonceHex,sealed[1],sealed[2]))

::method response class
  use strict arg keyHex,correlation,sourceManager,destinationManager,receiverChannel,principal,keyId,nonceHex,plaintext
  sealed=.QueueXTPCrypto~seal(keyHex,"S2C",correlation,sourceManager,destinationManager,receiverChannel,principal,keyId,nonceHex,plaintext)
  return .QueueRecordCodec~encode("QFXTP",.array~of(.QueueXTPTransportBuild~PROTOCOL,"RESP",correlation,sourceManager,destinationManager,receiverChannel,principal,keyId,nonceHex,sealed[1],sealed[2]))

::method parse class
  use strict arg frame
  row=.QueueRecordCodec~decode(frame)
  if row==.nil | row~items<>12 then return .nil
  if row[1]<>"QFXTP" | row[2]<>.QueueXTPTransportBuild~PROTOCOL then return .nil
  d=.Directory~new
  d["kind"]=row[3]; d["correlation"]=row[4]; d["source_manager"]=row[5]; d["destination_manager"]=row[6]
  d["receiver_channel"]=row[7]; d["principal"]=row[8]; d["key_id"]=row[9]; d["nonce"]=row[10]; d["cipher"]=row[11]; d["tag"]=row[12]
  return d

::method open class
  use strict arg keyHex,frame,expectedKind
  d=self~parse(frame)
  /* F12 (Claude (Opus 5.5)): a peer that cannot authenticate the request answers "UNAUTHENTICATED:CODE" in plain;
     say so, with its code, instead of reporting the reply as an invalid frame. */
  if d==.nil, frame~left(16)=="UNAUTHENTICATED:" then return .QueueOperationResult~failure("REMOTE_UNAUTHENTICATED",frame~substr(17)~left(64))
  if d==.nil then return .QueueOperationResult~failure("XTP_FRAME_INVALID",frame~length "bytes:" frame~left(48)~translate(,xrange('00'x,'1F'x),'.'))
  if d["kind"]<>expectedKind then return .QueueOperationResult~failure("XTP_FRAME_KIND_INVALID",d["kind"])
  if expectedKind="REQ" then direction="C2S"; else direction="S2C"
  r=.QueueXTPCrypto~open(keyHex,direction,d["correlation"],d["source_manager"],d["destination_manager"],d["receiver_channel"],d["principal"],d["key_id"],d["nonce"],d["cipher"],d["tag"])
  if \r~ok then return r
  openedData=.Directory~new
  openedData["header"]=d; openedData["plaintext"]=r~value
  return .QueueOperationResult~success(openedData)


::class QueueXTPSocketSelectorBoundary public
::method init
  expose connector
  use strict arg connector=.nil

::method sender
  expose connector
  use strict arg xtpPeer
  addresses=.RegisteredSocketAddressProvider~new
  addresses~register("queue.xtp.peer",.SocketAddresses~xtp(xtpPeer))
  sockets=.SocketSelector~new(addresses)
  sockets~registerBinding("XTP",.RexxXtpSocketBinding~new(.XtpSocketBackend~new(connector)))
  ep=sockets~sender("queue.xtp.peer")
  if ep==.nil then raise syntax 88.900 array("SocketSelector did not resolve XTP sender")
  if ep~address~transport<>.SocketTransportKind~XTP then raise syntax 88.900 array("SocketSelector resolved non-XTP transport")
  return ep

::class QueueXTPEndpoint public
::attribute remoteManager get
::attribute xtpPeer get
::attribute routeFile get
::attribute principal get
::attribute keyId get
::attribute keyHex get
::attribute timeoutMs get
::attribute retries get
::attribute localRouteId get
::attribute remoteRouteId get
::attribute wireFilters get
::attribute selectorEndpoint get

::method init
  expose remoteManager xtpPeer routeFile principal keyId keyHex timeoutMs retries localRouteId remoteRouteId wireFilters selectorEndpoint
  use strict arg remoteManager,xtpPeer,routeFile,principal,keyId,keyHex,timeoutMs=3000,retries=6,localRouteId=0,remoteRouteId=0,wireFilters="none",selectorEndpoint=.nil
  if remoteManager="" | xtpPeer="" | routeFile="" | keyId="" then raise syntax 88.900 array("Queue XTP endpoint identity/route fields must not be empty")
  if keyHex="" | verify(keyHex~lower,"0123456789abcdef")<>0 | keyHex~length<64 | keyHex~length//2<>0 then raise syntax 88.900 array("Queue XTP key must be at least 32 bytes hexadecimal")
  if \datatype(localRouteId,"W") | localRouteId<0 | localRouteId>4095 then raise syntax 88.900 array("Queue XTP local route id must be 0..4095")
  if \datatype(remoteRouteId,"W") | remoteRouteId<0 then raise syntax 88.900 array("Queue XTP remote route id must be non-negative")
  keyHex=keyHex~lower

/* dev4 (Claude (Opus 5.5), 9 Dec 2026): the transaction runs in this process over one XTP
 * session (XTP dev38, rexx/XtpSession.cls).  dev3 ran "address system" for every transaction:
 * a shell, a qf-xtp-rpc process and three temporary files each time (ED209M OOM report,
 * 9 Dec 2026, line 156).  No command, helper process or temporary file is used here. */
::class QueueXTPSessionRpc public
::attribute service get
::attribute minimumProtection get
::attribute maxReply get
::attribute lastFrameBytes get
::method init
  expose service minimumProtection maxReply wires forwarderAddress forwarderPeer sessionFactory clock lastEvidence lastFrameBytes
  use strict arg service="queue.transport",minimumProtection="encrypt",maxReply=1048576,sessionFactory=.nil,clock=.nil
  if service~string~strip="" | service~pos("/")>0 then raise syntax 88.900 array("Queue XTP session service name required (dev4 runs no helper program)")
  service=service~string~strip
  /* .XtpSession is visible here (this package requires XtpSession.cls), not in the wire's package */
  if sessionFactory==.nil then sessionFactory=.XtpSession
  wires=.table~new; forwarderAddress=""; forwarderPeer=""; lastEvidence=""; lastFrameBytes=0

/* An MI's own MU relays to MIs on other MUs with the provisional dev18 forwarder, which
 * carries dev18 transactions, not sessions.  Name it, and transactions that would go
 * through it are refused (XTP_SESSION_FORWARDING_UNAVAILABLE) instead of reaching the MU. */
::method forwarder
  expose forwarderAddress forwarderPeer
  use strict arg address,muPeer
  forwarderAddress=address~string~strip~lower; forwarderPeer=muPeer~string~strip

::attribute lastEvidence get

::method wireFor private
  expose service minimumProtection maxReply wires sessionFactory clock
  use strict arg endpoint
  budget=endpoint~timeoutMs*max(1,endpoint~retries)
  k=endpoint~xtpPeer||"|"||budget
  w=wires[k]
  if w==.nil then do
    w=.QueueXtpSessionWire~new(sessionFactory,.nil,.QueueOperationResult,endpoint~xtpPeer,service,min(endpoint~timeoutMs,budget),budget,maxReply,minimumProtection,clock)
    wires[k]=w
  end
  return w

::method transact
  expose forwarderAddress forwarderPeer lastEvidence lastFrameBytes
  use strict arg endpoint,frame,transactionKey
  lastFrameBytes=0
  /* Explicit service profile; old service and record authentication unchanged. */
  streamProfile=self~service=="queue.transport.stream" | self~service=="queue.transport.qgraph2"
  compactProfile=streamProfile | self~service=="queue.transport.compact"
  frameLimit=.QueueXTPTransportBuild~MAX_FRAME_BYTES
  if streamProfile then frameLimit=.QueueXtpCompactFrame~STREAM_LIMIT
  if compactProfile then do
    encoded=.QueueXtpCompactFrame~pack(frame,frameLimit)
    if encoded==.nil then return .QueueOperationResult~failure("XTP_COMPACT_FRAME_REJECTED",frame~length)
    frame=encoded
  end
  if frame~length>frameLimit then return .QueueOperationResult~failure("XTP_FRAME_TOO_LARGE",frame~length)
  lastFrameBytes=frame~length
  routeFile=value("XTP_ROUTE_FILE",,"ENVIRONMENT")
  if routeFile="" then call value "XTP_ROUTE_FILE",endpoint~routeFile,"ENVIRONMENT"
  else if routeFile<>endpoint~routeFile then return .QueueOperationResult~failure("XTP_ROUTE_FILE_MISMATCH",endpoint~routeFile "process" routeFile)
  if forwarderAddress<>"" & endpoint~xtpPeer<>forwarderPeer then do
    signal on syntax name noRoute
    ev=.XtpSession~serviceEvidence(endpoint~xtpPeer,self~service)
    signal off syntax
    if ev["DESTINATION"]~string~lower==forwarderAddress then return .QueueOperationResult~failure("XTP_SESSION_FORWARDING_UNAVAILABLE",endpoint~xtpPeer "via" forwarderPeer)
  end
  r=self~wireFor(endpoint)~exchange(frame)
  if \r~ok then return r
  lastEvidence=r~value~evidence
  response=r~value~payload
  if compactProfile then do
    response=.QueueXtpCompactFrame~unpack(response,frameLimit)
    if response==.nil then return .QueueOperationResult~failure("XTP_COMPACT_REPLY_INVALID")
  end
  return .QueueOperationResult~success(response)
noRoute:
  return .QueueOperationResult~failure("XTP_NO_ROUTE",endpoint~xtpPeer)

::class QueueXTPClientTransport public
::method init
  /* dev4: the first argument is the XTP named service (was the qf-xtp-rpc helper path).
     A path is refused, so a caller not yet changed fails at once instead of at its first send. */
  expose endpoints payloadCodec nonceSource rpc adminPrincipal selectorBoundary
  use strict arg service="queue.transport",adminPrincipal="queue-admin",payloadCodec=.nil,nonceSource=.nil,minimumProtection="encrypt",maxReply=1048576,sessionFactory=.nil
  endpoints=.table~new; adminPrincipal=adminPrincipal~string
  if service=="queue.transport.qgraph2" then do
    if payloadCodec==.nil then payloadCodec=.QueueGraphBinaryCodec~new
    else if \payloadCodec~isA(.QueueGraphBinaryCodec) then raise syntax 88.900 array("QGRAPH2 transport codec required")
    ignore=payloadCodec~typeRegistry~register(.QueueTransmissionEnvelope~PERSISTENT_TYPE,.QueueTransmissionEnvelopeFactory~new)
  end
  else if payloadCodec==.nil then payloadCodec=.QueueGraphPayloadCodec~new
  if nonceSource==.nil then nonceSource=.QueueXTPNonceSource~new
  rpc=.QueueXTPSessionRpc~new(service,minimumProtection,maxReply,sessionFactory)
  selectorBoundary=.QueueXTPSocketSelectorBoundary~new

::method rpc
  expose rpc
  return rpc

::method forwarder
  expose rpc
  use strict arg address,muPeer
  rpc~forwarder(address,muPeer)

::method registerEndpoint
  expose endpoints selectorBoundary
  use strict arg remoteManager,xtpPeer,routeFile,principal,keyId,keyHex,timeoutMs=3000,retries=6,localRouteId=0,remoteRouteId=0,wireFilters="none"
  selectorEndpoint=selectorBoundary~sender(xtpPeer)
  e=.QueueXTPEndpoint~new(remoteManager,xtpPeer,routeFile,principal,keyId,keyHex,timeoutMs,retries,localRouteId,remoteRouteId,wireFilters,selectorEndpoint)
  endpoints[remoteManager~string~translate]=e
  return e

::method endpoint
  expose endpoints
  use strict arg remoteManager
  return endpoints[remoteManager~string~translate]

::method deliver
  expose payloadCodec nonceSource rpc
  use strict arg remoteManager,remoteChannel,envelope,principal
  e=self~endpoint(remoteManager)
  if e==.nil then return .QueueOperationResult~failure("REMOTE_MANAGER_UNAVAILABLE",remoteManager)
  if e~principal<>principal~string then return .QueueOperationResult~failure("TRANSPORT_PRINCIPAL_MISMATCH",principal)
  nonce=nonceSource~nextNonceHex; correlation=envelope~transferId||"-"||nonce~left(16)
  if rpc~service=="queue.transport.qgraph2" then do
    encodedEnvelope=.QueueBinaryDeliver~encodeGraph(payloadCodec,envelope)
    if encodedEnvelope==.nil then return .QueueOperationResult~failure("XTP_GRAPH_ENCODE_REJECTED","")
    command=.QueueBinaryDeliver~pack(encodedEnvelope)
    if command==.nil then return .QueueOperationResult~failure("XTP_BINARY_DELIVER_REJECTED",encodedEnvelope~length)
  end
  else do
    encodedEnvelope=payloadCodec~encode(envelope)
    command=.QueueRecordCodec~encode("DELIVER",.array~of(.QueueXTPTransportBuild~PROTOCOL,encodedEnvelope))
  end
  frame=.QueueXTPWire~request(e~keyHex,correlation,envelope~sourceManager,remoteManager~string,remoteChannel,principal,e~keyId,nonce,command)
  txn=self~transactionKey(nonce,e~localRouteId)
  rr=rpc~transact(e,frame,txn)
  if \rr~ok then return rr
  opened=.QueueXTPWire~open(e~keyHex,rr~value,"RESP")
  if \opened~ok then return opened
  d=opened~value
  h=d["header"]
  if h["correlation"]<>correlation | h["source_manager"]<>remoteManager~string | h["destination_manager"]<>envelope~sourceManager then return .QueueOperationResult~failure("XTP_RESPONSE_IDENTITY_MISMATCH")
  row=.QueueRecordCodec~decode(d["plaintext"])
  if row==.nil | row~items<>11 | row[1]<>"RESULT" | row[2]<>.QueueXTPTransportBuild~PROTOCOL then return .QueueOperationResult~failure("XTP_RESULT_INVALID")
  if row[3]="1" then do
    receipt=.QueueTransferReceipt~new(row[6],row[7],row[8],row[9],row[10],row[11]="1")
    return .QueueOperationResult~success(receipt,row[5])
  end
  return .QueueOperationResult~failure(row[4],row[5])

::method probe
  expose nonceSource rpc
  use strict arg sourceManager,remoteManager,remoteChannel,principal
  e=self~endpoint(remoteManager)
  if e==.nil then return .QueueOperationResult~failure("REMOTE_MANAGER_UNAVAILABLE",remoteManager)
  if e~principal<>principal~string then return .QueueOperationResult~failure("TRANSPORT_PRINCIPAL_MISMATCH",principal)
  nonce=nonceSource~nextNonceHex; correlation="PROBE-"||nonce~left(24)
  command=.QueueRecordCodec~encode("PROBE",.array~of(.QueueXTPTransportBuild~PROTOCOL))
  frame=.QueueXTPWire~request(e~keyHex,correlation,sourceManager,remoteManager~string,remoteChannel,principal,e~keyId,nonce,command)
  rr=rpc~transact(e,frame,self~transactionKey(nonce,e~localRouteId))
  if \rr~ok then return rr
  opened=.QueueXTPWire~open(e~keyHex,rr~value,"RESP")
  if \opened~ok then return opened
  d=opened~value; row=.QueueRecordCodec~decode(d["plaintext"])
  if row==.nil | row~items<>4 | row[1]<>"HEALTH" | row[2]<>.QueueXTPTransportBuild~PROTOCOL then return .QueueOperationResult~failure("XTP_HEALTH_INVALID")
  if row[3]<>"OK" then return .QueueOperationResult~failure("REMOTE_UNHEALTHY",row[3])
  return .QueueOperationResult~success(row[4],"xtp-peer="||e~xtpPeer)

::method call
  /* G5.3 (Claude (Opus 5.5)): one authenticated request and its reply row, for commands other than
     DELIVER and PROBE (JOB-POLL).  Returns the decoded reply row; the caller checks its tag. */
  expose nonceSource rpc
  use strict arg sourceManager,remoteManager,remoteChannel,principal,commandName,args
  e=self~endpoint(remoteManager)
  if e==.nil then return .QueueOperationResult~failure("REMOTE_MANAGER_UNAVAILABLE",remoteManager)
  if e~principal<>principal~string then return .QueueOperationResult~failure("TRANSPORT_PRINCIPAL_MISMATCH",principal)
  nonce=nonceSource~nextNonceHex; correlation=commandName||"-"||nonce~left(24)
  fields=.array~of(.QueueXTPTransportBuild~PROTOCOL)
  do a over args; fields~append(a); end
  command=.QueueRecordCodec~encode(commandName,fields)
  frame=.QueueXTPWire~request(e~keyHex,correlation,sourceManager,remoteManager~string,remoteChannel,principal,e~keyId,nonce,command)
  rr=rpc~transact(e,frame,self~transactionKey(nonce,e~localRouteId))
  if \rr~ok then return rr
  opened=.QueueXTPWire~open(e~keyHex,rr~value,"RESP")
  if \opened~ok then return opened
  d=opened~value; h=d["header"]
  if h["correlation"]<>correlation | h["source_manager"]<>remoteManager~string | h["destination_manager"]<>sourceManager then return .QueueOperationResult~failure("XTP_RESPONSE_IDENTITY_MISMATCH")
  row=.QueueRecordCodec~decode(d["plaintext"])
  if row==.nil then return .QueueOperationResult~failure("XTP_REPLY_INVALID")   /* | does not short-circuit */
  if row~items<2 then return .QueueOperationResult~failure("XTP_REPLY_INVALID")
  if row[2]<>.QueueXTPTransportBuild~PROTOCOL then return .QueueOperationResult~failure("XTP_REPLY_INVALID")
  if row[1]="RESULT", row~items>=5 then if row[3]="0" then return .QueueOperationResult~failure(row[4],row[5])
  return .QueueOperationResult~success(row)

::method transactionKey private
  use strict arg nonce,localRouteId=0
  numeric digits 20
  /* 12 route bits + 19 nonce bits: avoids cross-MI key collisions at a routed MU. */
  randomPart=x2d(nonce~left(5)) // 524288
  if localRouteId>0 then k=(localRouteId*524288)+randomPart
  else k=x2d(nonce~left(7))
  k=k // 2147483648
  if k=0 then k=1
  return k

::requires "ObjectQueueChannels.cls"
::requires "ObjectQueueCrypto.cls"
::requires "XtpSocketProvider.cls"
::requires "XtpSession.cls"
::requires "QueueXtpSessionWire.cls"

::requires "QueueXtpCompactFrame.cls"

::requires "QueueGraphBinaryCodec.cls"
::requires "QueueBinaryDeliver.cls"

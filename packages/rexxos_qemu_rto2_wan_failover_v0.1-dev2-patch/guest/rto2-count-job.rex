/* RTO2 continuous ACTIVE/SPARE qualification workload.
 * Initial: A ACTIVE mirrors 1..5 to B SPARE.
 * Failover 1: B promotes epoch 2.
 * Rejoin: restarted A joins REPLAY epoch 2, requests baseline.
 * B sends committed baseline then mirrors 6..10 to A.
 * Failover 2: A promotes epoch 3 and continues 11..15.
 */
fastCrypto=.RexxOSFastCryptoProbe~require("rto2-job")
say "RTO2 FAST crypto: READY component=job provider="||fastCrypto["provider"]||" implementation="||fastCrypto["implementation"]
parse arg nodeId role peerId peerHost peerPort pskHex root initialEpoch phase
if nodeId="" | role="" | peerId="" | peerHost="" | peerPort="" | pskHex="" then do
  say "RTO2 JOB usage error"; exit 64
end
if root="" then root="/var/rto2/qf"
if initialEpoch="" then initialEpoch=1
if phase="" then phase="INITIAL"
initialEpoch=initialEpoch+0
phase=phase~upper
managerName="RTO."||nodeId~upper
peerManager="RTO."||peerId~upper
role=role~upper
app=.RTO2CountJob~new("RUN1",nodeId,role,.nil)
/* RTO2 core dev5 (Claude (Opus 5.5)): replay images travel as sealed RTO2 envelopes.  The seal key is
   derived from the pair key for this one purpose; the spare admits an image only after identity, sequence,
   stale, epoch fence, digest and seal checks. */
sealKey=.CryptoHash~hashString("alchemy.rto2.seal/1:"||pskHex, "SHA512")~lower
sealer=.AlchemyRTOHmacSealer~new("rto2-pair", sealKey)
if role="ACTIVE" | role="LIVE" then do
  ignore=app~negotiateRole("ACTIVE",initialEpoch)
  app~replicaAvailable=.true
end
else ignore=app~negotiateRole("REPLAY",initialEpoch)

say "RTO2 job READY logical=RUN1 node="||nodeId||" role="||app~resolvedRole||" epoch="||app~activationEpoch||" phase="||phase

/* Wait for dedicated listener queue. */
do i=1 to 800
  manager=.ObjectQueueManager~new(root,.QueueGraphPayloadCodec~new,"admin")
  if manager~queue("RTO.INBOX") \== .nil then leave
  call SysSleep .025
end

/* Initial LIVE owns 1..5 only. */
if app~resolvedRole="ACTIVE" & (phase="INITIAL" | phase="WAN") then do
  if \mirrorRange(app,managerName,peerManager,peerHost,peerPort,pskHex,root,1,5) then exit 30
  say "RTO2 LIVE READY-FOR-PLUG committed="||app~committedSequence||" value="||app~committedValue
  do forever; call SysSleep 1; end
end

/* Rejoining former LIVE tells current LIVE that a replica is available. */
if app~resolvedRole="REPLAY" & phase="REJOIN" then do
  r=msg("REPLICA_READY",nodeId,0,app~activationEpoch)
  if \sendPeer(managerName,peerManager,peerHost,peerPort,pskHex,root,r) then do
    say "RTO2 REJOIN replica-ready send failed"; exit 40
  end
  say "RTO2 REJOIN READY logical=RUN1 node="||nodeId||" epoch="||app~activationEpoch
end

/* SPARE/STANDBY event loop. */
do forever
  inbound=recv(root)
  if inbound==.nil then do; call SysSleep .01; iterate; end
  t=inbound["type"]
  if t="BASELINE" then do
    seq=inbound["sequence"]+0
    if replayIn(app, inbound, .true, sealer) then do
      say "RTO2 SPARE BASELINE seq="||app~committedSequence||" value="||app~committedValue||" epoch="||app~activationEpoch
      a=msg("BASELINE_ACK",nodeId,seq,app~activationEpoch)
      ignore=sendPeer(managerName,peerManager,peerHost,peerPort,pskHex,root,a)
    end
  end
  else if t="DELTA" then do
    if replayIn(app, inbound, .false, sealer) then do
      a=msg("ACK",nodeId,inbound["sequence"],app~activationEpoch)
      ignore=sendPeer(managerName,peerManager,peerHost,peerPort,pskHex,root,a)
    end
  end
  else if t="COMMIT" then do
    if \app~acceptReplayCommitAt(inbound["sequence"], inbound["epoch"]) then say "RTO2 SPARE REFUSED COMMIT seq="||inbound["sequence"]||" epoch="||inbound["epoch"]||" (fenced or out of order)"
    say "RTO2 SPARE COMMITTED seq="||app~committedSequence||" value="||app~committedValue
  end
  else if t="PROMOTE" then do
    newEpoch=inbound["epoch"]+0
    if app~promote(newEpoch) then do
      say "RTO2 SPARE PROMOTED logical=RUN1 node="||nodeId||" epoch="||app~activationEpoch||" from="||app~committedSequence||" value="||app~committedValue
      if newEpoch=2 & phase="WAN" then do
        do while app~value < 10
          proposed=app~nextValue
          ignore=app~commitLocalValue(proposed)
          say "RUN1" proposed
        end
        say "RTO2 WAN FAILOVER PASS logical=RUN1 final="||app~value||" epoch="||app~activationEpoch
        exit 0
      end
      if newEpoch=2 then leave
      if newEpoch=3 then do
        do while app~value < 15
          proposed=app~nextValue
          ignore=app~commitLocalValue(proposed)
          say "RUN1" proposed
        end
        say "RTO2 SECOND FAILOVER PASS logical=RUN1 final="||app~value||" epoch="||app~activationEpoch
        exit 0
      end
    end
  end
end

/* First promoted spare (B) is ACTIVE-DEGRADED until A rejoins. */
say "RTO2 LIVE DEGRADED logical=RUN1 node="||nodeId||" epoch="||app~activationEpoch||" committed="||app~committedSequence

do forever
  inbound=recv(root)
  if inbound==.nil then do; call SysSleep .01; iterate; end
  if inbound["type"]="REPLICA_READY" then do
    /* Re-form pair from authoritative committed state. */
    base=msg("BASELINE",nodeId,app~committedSequence,app~activationEpoch)
    base["envelope"]=.AlchemyRTO~captureReplay(app,app~rtoExportState,app~committedSequence,app~committedSequence,sealer)~toWire
    if \sendPeer(managerName,peerManager,peerHost,peerPort,pskHex,root,base) then do; say "RTO2 LIVE baseline send failed"; exit 50; end
    if \waitType(root,"BASELINE_ACK",app~committedSequence,120) then do; say "RTO2 LIVE baseline ACK timeout"; exit 51; end
    app~replicaAvailable=.true
    say "RTO2 PAIR REFORMED logical=RUN1 live="||nodeId||" spare="||peerId||" epoch="||app~activationEpoch||" committed="||app~committedSequence
    leave
  end
end

if \mirrorRange(app,managerName,peerManager,peerHost,peerPort,pskHex,root,6,10) then exit 52
say "RTO2 LIVE READY-FOR-SECOND-PLUG committed="||app~committedSequence||" value="||app~committedValue
/* Current LIVE must remain alive until externally killed. */
do forever; call SysSleep 1; end

mirrorRange:
  use arg app,sourceManager,remoteManager,host,port,pskHex,root,first,last
  do n=first to last
    proposed=app~nextValue
    if proposed<>n then return .false
    seq=app~committedSequence+1
    state=app~stateFor(proposed)
    m=msg("DELTA",app~instanceId,seq,app~activationEpoch); m["envelope"]=.AlchemyRTO~captureReplay(app,state,seq,app~committedSequence,sealer)~toWire
    if \sendPeer(sourceManager,remoteManager,host,port,pskHex,root,m) then do; say "RTO2 LIVE send DELTA failed seq="||seq; return .false; end
    if \waitType(root,"ACK",seq,120) then do; say "RTO2 LIVE ACK timeout seq="||seq; return .false; end
    ignore=app~commitMirroredValue(proposed,seq)
    c=msg("COMMIT",app~instanceId,seq,app~activationEpoch)
    if \sendPeer(sourceManager,remoteManager,host,port,pskHex,root,c) then do; say "RTO2 LIVE send COMMIT failed seq="||seq; return .false; end
    say "RUN1" proposed
  end
  return .true

/* dev5: a replay image in, through the RTO2 checks; a refused one is reported and leaves the replica as it was */
replayIn:
  use arg app, inbound, committed, sealer
  signal on syntax name replayRefused
  env=.AlchemyRTOEnvelope~fromWire(inbound["envelope"])
  return app~applyReplayEnvelope(env, committed, sealer)
replayRefused:
  say "RTO2 SPARE REFUSED" inbound["type"] "seq="||inbound["sequence"] "epoch="||inbound["epoch"] condition("O")["ADDITIONAL"]~makeString
  return .false

recv:
  use arg root
  m=.ObjectQueueManager~new(root,.QueueGraphPayloadCodec~new,"admin")
  r=m~get("RTO.INBOX","admin")
  if \r~ok then return .nil
  p=r~value~payload
  if p~isA(.Directory) then return p
  return .json~fromJson(p~string)

waitType:
  use arg root, wantedType, wantedSequence, timeout
  started=time("E")
  do while time("E")-started < timeout
    x=recv(root)
    if x \== .nil then do
      if x["type"]=wantedType & x["sequence"]+0=wantedSequence then return .true
    end
    call SysSleep .01
  end
  return .false

sendPeer:
  use arg sourceManager,remoteManager,host,port,pskHex,root,payload
  tag=sourceManager||"."||time("S")||"."||random(1,999999)
  xmit="XMIT."||tag
  mgr=.ObjectQueueManager~new(root,.QueueGraphPayloadCodec~new,"admin")
  r=mgr~createQueue(xmit,"TEMPORARY","RTO2",8,"admin")
  if \r~ok then return .false
  tr=.QueueSocketClientTransport~new("admin")
  ignore=tr~registerEndpoint(remoteManager,host,port,"rto-peer","k1",pskHex)
  fab=.QueueChannelFabric~new(sourceManager,mgr,tr,"admin")
  ch="SEND."||tag
  r=fab~defineSenderChannel(ch,xmit,remoteManager,"RTO.PEER","admin","rto-peer",1,"TEMPORARY","admin")
  if \r~ok then return .false
  ignore=fab~startSenderChannel(ch,"admin")
  alias="REMOTE."||tag
  r=fab~defineRemoteQueue(alias,"RTO.INBOX",remoteManager,xmit,ch,"RTO2","TEMPORARY","admin","admin")
  if \r~ok then return .false
  ignore=fab~grantRemotePut(alias,"producer","admin")
  opts=.table~new; opts["persistent"]=.true; opts["securityDomain"]="RTO2"
  r=fab~put(alias,payload,opts,"producer")
  if \r~ok then return .false
  r=fab~pump(ch,1,"admin")
  return r~ok

msg:
  use arg type,source,sequence,epoch
  d=.Directory~new
  d["schema"]="alchemy.rto2.message/0.2"
  d["type"]=type; d["source"]=source; d["sequence"]=sequence; d["epoch"]=epoch
  return d

::requires "RTO2CountJob.cls"
::requires "ObjectQueueSocketTransport.cls"
::requires "RexxOSFastCryptoProbe.cls"

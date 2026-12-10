/* RexxOS Mesh Instance self-evaluation + Queue Fabric registration over XTP/L2.
 * The owning MU is a Queue Fabric endpoint on local XTP route 0.
 */
fast=.RexxOSFastCryptoProbe~require("grid-mi-agent")
parse arg gridId nodeId muId incarnation xtpPeer routeFile keyHex helperPath sourceRoot meshRouteId iterations interval
if gridId="" then gridId="REXXOS-GRID-1"
if nodeId="" | muId="" | incarnation="" | xtpPeer="" | routeFile="" | keyHex="" | helperPath="" | meshRouteId="" then do
  say "usage: grid-mn-agent.rex GRID NODE MU INCARNATION XTP_PEER ROUTE_FILE KEY QF_XTP_HELPER ROOT ROUTE_ID [ITERATIONS] [INTERVAL]"; exit 64
end
if sourceRoot="" then sourceRoot="/var/tmp/rexxos-grid-node/"||nodeId
if iterations="" then iterations=1
if interval="" then interval=30
sourceManager="GRID.MN."||nodeId~upper
remoteManager="GRID.MU."||muId~upper
/* F14 (9 Dec) renewed the manager every 100 messages.  G6 (10 Dec): Queue Fabric v0.9-dev8 (ChatGPT) bounds the
   manager's traffic history and, in MI mode, writes no traffic.log, so one manager lives as long as the agent and no
   pending work or receipt evidence is thrown away (ChatGPT, REQ-00009493). */
call openFabric
sent=0
opts=.table~new; opts["persistent"]=.true; opts["securityDomain"]="GRID"
iteration=0
fails=0
do forever
  if fails=0 then do               /* F13: after a failure the unsent message is still on the transmission queue */
  iteration+=1
  profile=.RexxOSMeshNodeProfile~new(gridId,nodeId,muId,incarnation)
  profile~setDeclared("xtp_peer",xtpPeer)
  profile~setDeclared("xtp_route_file",routeFile)
  profile~setDeclared("xtp_route_id",meshRouteId+0)
  profile~setDeclared("queue_fabric_transport","xtp")
  profile~setDeclared("xtp_api","xtp/0.1-dev38-session")
  profile~setDeclared("socket_provider_version","0.1-dev14")
  profile~setDeclared("xtp_path_health","persistent-generation-fenced")
  profile~setDeclared("xtp_multicast_capability",.true)
  profile~setDeclared("xtp_multicast_grid_control_use","NOT_COMMISSIONED")
  profile~setDeclared("memory_fabric_paging_api","memory.fabric.paging/0.1")
  profile~setDeclared("xtp_route_provider","SocketProvider")
  profile~setDeclared("xtp_wire_filter_envelope","XWF1")
  evaluator=.RexxOSMeshNodeSelfEvaluator~new
  evaluator~evaluate(profile,"READY","READY",fast["provider"])
  if iteration=1 then kind="REGISTER"; else kind="HEARTBEAT"
  msg=.RexxOSGridWire~registration(kind,profile~profile)
  r=fab~put(alias,msg,opts,"grid-node")
  if \r~ok then do; say "GRID MI enqueue failed" r~code r~detail; exit 68; end
  end
  r=fab~pump(ch,1,"admin")
  if \r~ok then do
    /* F13 (Claude (Opus 5.5), G5.3): one lost XTP exchange used to end the agent, and so the MI (its unit has
       Restart=no).  Now the channel is restarted and the same message is sent again; five failures in a row
       still end the agent. */
    fails+=1
    say "GRID MI registration transport failed" r~code r~detail "consecutive="||fails
    if fails>=5 then exit 69
    ignore=fab~startSenderChannel(ch,"admin")
    call SysSleep 3*fails
    iterate
  end
  fails=0
  sent+=1
  say "GRID MI "||kind||"-ACK grid="||gridId||" node="||nodeId||" mu="||muId||" route="||meshRouteId||" transport=queue.transport/2-over-xtp route_provider=SocketProvider"
  say "GRID MI PROFILE" profile~toJson
  if iterations>0 & iteration>=iterations then leave
  call SysSleep interval
end
exit 0

openFabric:
  /* at start only: the Queue Fabric manager, fabric, channel and remote queue.  G6 Q2: the root is never deleted;
     after a restart the manager recovers it (MI strict recovery), with any registration still pending on it
     (ChatGPT, REQ-00009493: never delete a root with pending work or receipts).  The MI's RAM file system starts
     empty at boot.  MI mode as ChatGPT specified for a dedicated sender (Queue Fabric v0.9-dev8): no traffic.log,
     64 events / 32 KiB of traffic in memory, no receipts (this manager only sends). */
  mgr=.ObjectQueueManager~new(sourceRoot,.QueueGraphPayloadCodec~new,"admin",.nil,.nil,"STRICT",.nil,.QueueMiRetentionPolicy~new("STANDALONE",64,32768,0,128))
  q="XMIT.REG"
  if mgr~queue(q)==.nil then do
    r=mgr~createQueue(q,"TEMPORARY","GRID",8,"admin")
    if \r~ok then do; say "GRID MI xmit queue failed" r~code r~detail; exit 65; end
  end
  tr=.GridXtpTransport~client   /* G6: in-process XTP sessions (helperPath is no longer used) */
  ignore=tr~registerEndpoint(remoteManager,xtpPeer,routeFile,"grid-node","k1",keyHex,3000,6,meshRouteId+0,0,"none")
  fab=.QueueChannelFabric~new(sourceManager,mgr,tr,"admin")
  ch="TO.MU"
  r=fab~defineSenderChannel(ch,q,remoteManager,"REG."||nodeId~upper,"admin","grid-node",1,"TEMPORARY","admin")
  if \r~ok & r~code<>"CHANNEL_EXISTS" then do; say "GRID MI sender channel failed" r~code r~detail; exit 66; end
  ignore=fab~startSenderChannel(ch,"admin")
  alias="MU.REG"
  r=fab~defineRemoteQueue(alias,"GRID.REG."||nodeId~upper,remoteManager,q,ch,"GRID","TEMPORARY","admin","admin")
  if \r~ok & r~code<>"REMOTE_QUEUE_EXISTS" then do; say "GRID MI remote queue failed" r~code r~detail; exit 67; end
  ignore=fab~grantRemotePut(alias,"grid-node","admin")
  return

::requires "RexxOSGridWire.cls"
::requires "RexxOSMeshNodeProfile.cls"
::requires "RexxOSMeshNodeSelfEvaluator.cls"
::requires "RexxOSFastCryptoProbe.cls"
::requires "ObjectQueueXTPTransport.cls"
::requires "GridXtpTransport.cls"

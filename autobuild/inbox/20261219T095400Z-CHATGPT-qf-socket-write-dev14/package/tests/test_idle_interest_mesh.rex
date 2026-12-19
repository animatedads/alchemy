/* Architecture Tom Dyer. Qualification ChatGPT.
 * Three permanent queue managers, all-to-all interest propagation. Real QF
 * manager, channels, topic fabric and journal; injected in-process carrier.
 * No capacity publications or jobs: isolate subscription-control churn. */
parse arg root rounds mode
if rounds='' then rounds=100
if mode='' then mode='STRICT'
transport=.QueueInProcessTransport~new
nodes=.array~of('A','B','C')
managers=.table~new; channels=.table~new; topics=.table~new; remote=.table~new
policy=.QueueMiRetentionPolicy~new('STANDALONE',64,32768,8192,256)
do id over nodes
  codec=.QueueGraphPayloadCodec~new
  ignore=.QueueDistributedTopicSupport~registerTypes(codec)
  m=.ObjectQueueManager~new(root||'/'||id,codec,'admin',.nil,.nil,'STRICT',.nil,policy)
  managers[id]=m
  do q over .array~of('CTRL','PUB','DIST','SUB')
    call ok m~createQueue(q,'PERMANENT','OPS',100,'admin'),'create'
  end
  do peer over nodes
    if peer==id then iterate
    call ok m~createQueue('XMIT.'||peer,'PERMANENT','OPS',100,'admin'),'xmit'
    call ok m~grant('CTRL','wire-'||peer,.QueueAccess~PUT,'admin'),'ctrl grant'
    call ok m~grant('PUB','wire-'||peer,.QueueAccess~PUT,'admin'),'pub grant'
  end
  c=.QueueChannelFabric~new('QM.'||id,m,transport,'admin'); channels[id]=c
  ignore=transport~registerEndpoint('QM.'||id,c)
  t=.QueueTopicFabric~new(m,'admin'); topics[id]=t
  call ok t~defineTopic('T','topic','PERMANENT','OPS','admin'),'topic'
  if id=='C' then call ok t~subscribe('C.SUB','T','#','SUB','PERMANENT','admin'),'subscription'
end
do id over nodes
  c=channels[id]
  do peer over nodes
    if peer==id then iterate
    out=id||'.TO.'||peer; inbound=peer||'.TO.'||id
    call ok c~defineSenderChannel(out,'XMIT.'||peer,'QM.'||peer,out,'admin','wire-'||id,0,'PERMANENT','admin'),'sender'
    call ok c~startSenderChannel(out,'admin'),'start sender'
    call ok c~defineReceiverChannel(inbound,'QM.'||peer,'wire-'||peer,'PERMANENT','admin'),'receiver'
    call ok c~startReceiverChannel(inbound,'admin'),'start receiver'
    call ok c~defineRemoteQueue(peer||'.CTRL','CTRL','QM.'||peer,'XMIT.'||peer,out,'OPS','PERMANENT','admin','admin'),'control alias'
    call ok c~defineRemoteQueue(peer||'.PUB','PUB','QM.'||peer,'XMIT.'||peer,out,'OPS','PERMANENT','admin','admin'),'pub alias'
  end
  d=.QueueDistributedTopicFabric~new('QM.'||id,managers[id],topics[id],c,'CTRL','PUB','DIST','admin'); remote[id]=d
  do peer over nodes
    if peer==id then iterate
    call ok d~definePeer('QM.'||peer,'T','T',peer||'.CTRL',peer||'.PUB','PERMANENT',.false,'admin'),'peer'
  end
end
sent=0; late=0; lastActive=0
do i=1 to rounds
  activity=0
  do id over nodes
    s=remote[id]~syncDirtyInterests('admin'); call ok s,'sync dirty'; activity+=s~value
  end
  do id over nodes
    do peer over nodes
      if id==peer then iterate
      call ok channels[id]~pump(id||'.TO.'||peer,100,'admin'),'pump sender'
    end
  end
  do id over nodes
    call ok remote[id]~pumpControlIngress(100,'admin'),'pump controls'
  end
  sent+=activity
  if activity>0 then lastActive=i
  if i>20 then late+=activity
  if i==20 then baseBytes=journalBytes(root,nodes)
end
finalBytes=journalBytes(root,nodes)
say 'MESH rounds='rounds 'sent='sent 'lastActive='lastActive 'lateSent='late 'bytesAt20='baseBytes 'bytesFinal='finalBytes 'growth='||(finalBytes-baseBytes)
if mode=='MEASURE' then exit 0
if late<>0 | finalBytes<>baseBytes then do; say 'FAIL idle mesh not quiescent'; exit 1; end
/* Explicit resync must still publish even if the subscription set is unchanged. */
forced=remote['A']~syncPeer('QM.B','T','admin'); call ok forced,'forced resync'
if forced~value==.nil then exit 1
call ok channels['A']~pump('A.TO.B',100,'admin'),'forced resync send'
call ok remote['B']~pumpControlIngress(100,'admin'),'forced resync apply'
/* Withdrawal must propagate. After convergence A has no route to C's sub. */
call ok topics['C']~unsubscribe('C.SUB','admin'),'withdraw'
do i=1 to 30
  activity=0
  do id over nodes
    s=remote[id]~syncDirtyInterests('admin'); call ok s,'withdraw sync'; activity+=s~value
  end
  do id over nodes
    do peer over nodes
      if id==peer then iterate
      call ok channels[id]~pump(id||'.TO.'||peer,100,'admin'),'withdraw send'
    end
  end
  do id over nodes
    call ok remote[id]~pumpControlIngress(100,'admin'),'withdraw apply'
  end
end
if activity<>0 then do; say 'FAIL withdrawal did not quiesce'; exit 1; end
opts=.table~new; opts['securityDomain']='OPS'; opts['persistent']=.true
pub=topics['A']~publish('T','no-route-after-withdrawal',opts,'admin'); call ok pub,'publish'
if pub~value~remoteManagerCount<>0 then do; say 'FAIL stale interest after withdrawal'; exit 1; end
say 'PASS mesh converged, forced resync retained, withdrawal converged'
exit 0
ok: procedure
  use strict arg verdict,label
  if \verdict~ok then do
    say 'FAIL' label verdict~code verdict~detail
    exit 1
  end
  return
journalBytes: procedure
  use strict arg root,nodes
  numeric digits 20
  bytes=0
  do id over nodes
    bytes+=.stream~new(root||'/'||id||'/queue.journal')~query('size')
  end
  return bytes
::requires 'ObjectQueueDistributedTopics.cls'

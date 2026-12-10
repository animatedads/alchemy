/* MI diagnostics through the actual local/distributed topic implementations.
 * The in-process transport is configuration only, no network activity. */
parse arg root n
if n='' then n=3000
policy=.QueueMiRetentionPolicy~new('STANDALONE',64,32768,2,128)
manager=.ObjectQueueManager~new(root,.nil,'admin',.nil,.nil,'STRICT',.nil,policy)
do q over .array~of('XMIT','CTRL','PUB','DIST','OUT')
  call ok manager~createQueue(q,'TEMPORARY','TOPIC',10,'admin'),'create queue'
end
transport=.QueueInProcessTransport~new
channels=.QueueChannelFabric~new('QM.B',manager,transport,'admin')
call ok channels~defineSenderChannel('LINK','XMIT','QM.A','LINK','admin','admin',3,'TEMPORARY','admin'),'channel'
call ok channels~defineRemoteQueue('A.CTRL','CTRL','QM.A','XMIT','LINK','TOPIC','TEMPORARY','admin','admin'),'control alias'
call ok channels~defineRemoteQueue('A.PUB','PUB','QM.A','XMIT','LINK','TOPIC','TEMPORARY','admin','admin'),'publication alias'
topics=.QueueTopicFabric~new(manager,'admin')
call ok topics~defineTopic('T','topic','TEMPORARY','TOPIC','admin'),'topic'
call ok topics~subscribe('SUB','T','#','OUT','TEMPORARY','admin'),'subscription'
remote=.QueueDistributedTopicFabric~new('QM.B',manager,topics,channels,'CTRL','PUB','DIST','admin')
call ok remote~definePeer('QM.A','T','T','A.CTRL','A.PUB','TEMPORARY',.false,'admin'),'peer'
opts=.table~new
opts['subtopic']='heartbeat'
opts['persistent']=.false
opts['securityDomain']='TOPIC'
do i=1 to n
  call ok topics~publish('T','heartbeat',opts,'admin'),'publish'
  call ok manager~get('OUT','admin'),'consume'
  ignore=remote~recordTraffic('DT_FIXTURE','T','event-'||i,'admin','diagnostic','QM.A','QM.B',.true)
end
call check manager~depth('OUT','admin')~value['total']=0,'drained'
do fabric over .array~of(manager,topics,remote)
  stats=fabric~trafficStatistics
  call check stats['RETAINED']<=64 & stats['RETAINED_BYTES']<=32768,'history bounded'
  call check stats['OBSERVED']=stats['RETAINED']+stats['EVICTED']+stats['OMITTED'],'history accounting'
end
call check .stream~new(root||'/traffic.log')~query('exists')='','no traffic file'
event=.QueueTrafficEvent~new('test','TEST','Q','','admin','','','',.true)
call check \manager~durableStore~appendTraffic(event),'store refuses direct traffic append'
call check .stream~new(root||'/traffic.log')~query('exists')='','direct store cannot create log'
/* Accept two distinct remote publications. Duplicates remain admissible at
 * capacity. A third unique publication remains READY, with no refanout. */
do i=1 to 2
  call ok manager~put('PUB',publication('pub-'||i),.nil,'admin'),'ingress'
  call ok remote~pumpPublicationIngress(1,'admin'),'remote accept'
  call ok manager~get('OUT','admin'),'consume remote'
end
call check remote~receipts~items=2,'receipt cap reached'
call ok manager~put('PUB',publication('pub-1'),.nil,'admin'),'duplicate ingress'
call ok remote~pumpPublicationIngress(1,'admin'),'duplicate accepted at cap'
call check manager~depth('OUT','admin')~value['total']=0,'duplicate did not fanout'
call ok manager~put('PUB',publication('pub-3'),.nil,'admin'),'new ingress'
denied=remote~pumpPublicationIngress(1,'admin')
call check \denied~ok & denied~code='DISTRIBUTED_RECEIPT_CAPACITY_OR_IDENTITY_LIMIT','new publication refused'
call check manager~depth('PUB','admin')~value['ready']=1,'refused input released READY'
call check manager~browse('PUB','admin')~value~backoutCount=0,'no application backout'
call check manager~depth('OUT','admin')~value['total']=0,'no new fanout'
call check remote~receipts~items=2,'no dedup eviction'
call check .stream~new(root||'/traffic.log')~query('exists')='','no log after remote ingress'
say 'PASS topic retention messages='n 'manager_events='manager~trafficStatistics['OBSERVED'] 'topic_events='topics~trafficStatistics['OBSERVED'] 'dt_events='remote~trafficStatistics['OBSERVED']
exit 0
publication: procedure
  use arg id
  return .QueueRemoteTopicPublication~new('QM.A',id,'QM.A','QM.B','T','T','heartbeat','payload',.table~new,0,.false,'TOPIC','','',0,.false,.array~of('QM.A'))
ok: procedure
  use arg result,label
  if \result~ok then do
    say 'FAIL' label result~code result~detail
    exit 1
  end
  return
check: procedure
  use arg yes,label
  if \yes then do
    say 'FAIL' label
    exit 1
  end
  return
::requires 'ObjectQueueDistributedTopics.cls'

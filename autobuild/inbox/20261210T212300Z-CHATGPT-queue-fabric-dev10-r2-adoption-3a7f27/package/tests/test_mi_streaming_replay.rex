/* Architecture Tom Dyer. Actual manager/channel/topic/distributed recovery.
 * BUILD appends repeated valid retained-state records from the real journal
 * to a disposable store: synthetic historical churn, not a throughput test.
 * REPLAY is a fresh process and must preserve the durable state exactly. */
parse arg mode root n
if n='' then n=3000
policy=.QueueMiRetentionPolicy~new('STANDALONE',64,32768,16,256)
codec=.QueueGraphPayloadCodec~new
ignore=.QueueDistributedTopicSupport~registerTypes(codec)
manager=.ObjectQueueManager~new(root,codec,'admin',.nil,.nil,'STRICT',.nil,policy)
transport=.QueueInProcessTransport~new
payload=xrange('00'x,'FF'x)~copies(2)
if mode=='BUILD' then do
  do q over .array~of('XMIT','CTRL','PUB','DIST','WORK')
    call ok manager~createQueue(q,'PERMANENT','OPS',100,'admin'),'queue'
  end
  opts=.table~new; opts['persistent']=.true; opts['sourceManager']='QM.A'
  call ok manager~put('WORK','pending-job',opts,'admin'),'pending'
  accepted=manager~acceptTransfer('transfer-1','CTRL','consumed-input',opts,'admin'); call ok accepted,'receipt'
  call ok manager~get('CTRL','admin'),'consume'
end
channels=.QueueChannelFabric~new('QM.B',manager,transport,'admin')
if mode=='BUILD' then do
  call ok channels~defineSenderChannel('B.TO.A','XMIT','QM.A','B.TO.A','admin','wire',0,'PERMANENT','admin'),'sender'
  call ok channels~startSenderChannel('B.TO.A','admin'),'start sender'
  call ok channels~defineRemoteQueue('A.CTRL','CTRL','QM.A','XMIT','B.TO.A','OPS','PERMANENT','admin','admin'),'alias ctrl'
  call ok channels~defineRemoteQueue('A.PUB','PUB','QM.A','XMIT','B.TO.A','OPS','PERMANENT','admin','admin'),'alias pub'
end
topics=.QueueTopicFabric~new(manager,'admin')
if mode=='BUILD' then do
  call ok topics~defineTopic('T','topic','PERMANENT','OPS','admin'),'topic'
  opts=.table~new; opts['persistent']=.true; opts['retain']=.true; opts['subtopic']='capacity'; opts['securityDomain']='OPS'
  call ok topics~publish('T',payload,opts,'admin'),'retain'
end
remote=.QueueDistributedTopicFabric~new('QM.B',manager,topics,channels,'CTRL','PUB','DIST','admin')
if mode=='BUILD' then do
  call ok remote~definePeer('QM.A','T','T','A.CTRL','A.PUB','PERMANENT',.false,'admin'),'peer'
  /* Obtain an actual encoded retained UOW. Repeat it as fixed-state history. */
  rowLine=''
  do row over manager~durableStore~readJournal
    if row[1]<>'UOWCOMMIT' then iterate
    do operation over codec~decode(row[2])
      if operation[1]=='TOPICRETAIN' then rowLine=.QueueRecordCodec~encode('UOWCOMMIT',.array~of(row[2]))
    end
  end
  if rowLine=='' then exit 1
  stream=.stream~new(root||'/queue.journal')
  if stream~open('write append')<>'READY:' then exit 2
  do i=1 to n
    if stream~lineOut(rowLine)<>0 then exit 2
  end
  ignore=stream~close
  say 'BUILT history='n 'bytes=' || .stream~new(root||'/queue.journal')~query('size')
  exit 0
end
if mode<>'REPLAY' then exit 2
call check manager~depth('WORK','admin')~value['ready']=1,'pending work'
call check manager~browse('WORK','admin')~value~payload=='pending-job','pending payload'
call check manager~depth('CTRL','admin')~value['total']=0,'consumed transfer stays consumed'
call check manager~transferReceiptCount=1,'durable receipt count'
opts=.table~new; opts['persistent']=.true; opts['sourceManager']='QM.A'
duplicate=manager~acceptTransfer('transfer-1','CTRL','consumed-input',opts,'admin')
call check duplicate~ok & duplicate~value~duplicate,'receipt duplicate'
call check channels~senderChannel('B.TO.A')\==.nil & channels~remoteQueue('A.PUB')\==.nil,'channel and alias recovered'
call check topics~retainedPublications~items=1,'one retained value'
call check topics~retainedPublications[1]~payload==payload,'retained payload'
call check remote~peers~items=1,'peer recovered'
say 'PASS all four recovery consumers journal_bytes=' || .stream~new(root||'/queue.journal')~query('size')
exit 0
ok: procedure
  use arg verdict,label
  if \verdict~ok then do; say 'FAIL' label verdict~code verdict~detail; exit 1; end
  return
check: procedure
  use arg yes,label
  if \yes then do; say 'FAIL' label; exit 1; end
  return
::requires 'ObjectQueueDistributedTopics.cls'

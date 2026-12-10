/* Architecture Tom Dyer; qualification ChatGPT. Actual manager and topic replay. */
parse arg root
if root = '' then exit 2
checks = 0
clock = .TestClock~new
policy = .QueueMiRetentionPolicy~new('STANDALONE',64,32768,256,512)
codec = .QueueGraphPayloadCodec~new
m = .ObjectQueueManager~new(root,codec,'admin',.nil,.nil,'STRICT',clock,policy)
do q over .array~of('IN','BACKOUT','WORK')
  call ok m~createQueue(q,'PERMANENT','OPS',100,'admin'),'create 'q
end
call ok m~configureBackout('IN',1,'BACKOUT','admin'),'backout policy'
opts = .table~new
opts['persistent'] = .true
opts['sourceManager'] = 'MI.A'
do i=1 to 100
  call ok m~acceptTransfer('done-'i,'IN','consumed-'i,opts,'admin'),'accept'
  call ok m~get('IN','admin'),'consume'
end
call ok m~acceptTransfer('pending','IN','move-me',opts,'admin'),'pending transfer'
claimed=m~claim('IN','admin'); call ok claimed,'claim pending'
call ok m~nack('IN',claimed~value~packageId,claimed~value~claimToken,'admin'),'move to backout'
call ok m~put('WORK','left-inflight',opts,'admin'),'work'
claim=m~claim('WORK','admin'); call ok claim,'inflight'
last=m~put('IN','last-completed',opts,'admin'); call ok last,'last completed'
watermark=last~value~sequence
call ok m~get('IN','admin'),'consume last'
t=.QueueTopicFabric~new(m,'admin')
call ok t~defineTopic('T','topic','PERMANENT','OPS','admin'),'topic'
retain=.table~new; retain['retain']=.true; retain['persistent']=.true; retain['securityDomain']='OPS'
call ok t~publish('T','old',retain,'admin'),'old retained'
retain['expirySeconds']=1
call ok t~publish('T','new',retain,'admin'),'new retained'
clock~tick = 2000000
candidate=root||'/queue.journal.compact-candidate'
report=.QueueJournalCompactor~new(codec)~stage(m~durableStore,candidate)
call check report['status']=='STAGED_NOT_ACTIVATED','staged'
call check report['sequence']=watermark,'sequence watermark'
call check report['candidateBytes']<report['sourceBytes'],'smaller checkpoint'
copyRoot=root||'-copy'
ignore=.QueueDurableStore~new(copyRoot,.nil,'STRICT',.false)
call check SysFileCopy(candidate,copyRoot||'/queue.journal')=0,'copy candidate test only'
m2=.ObjectQueueManager~new(copyRoot,.QueueGraphPayloadCodec~new,'admin',.nil,.nil,'STRICT',clock,policy)
t2=.QueueTopicFabric~new(m2,'admin')
call check t2~retainedPublications~items=0,'expired newest never resurrects old retained'
call check m2~transferReceiptCount=101,'all receipts'
call check m2~depth('IN','admin')~value['total']=0,'consumed not resurrected'
call check m2~depth('BACKOUT','admin')~value['ready']=1,'move survived'
back=m2~browse('BACKOUT','admin')~value
call check back~payload=='move-me' & back~backoutCount=1,'backout state'
call check m2~depth('WORK','admin')~value['ready']=1,'inflight recovered ready'
call check m2~browse('WORK','admin')~value~payload=='left-inflight','inflight payload'
repeatReceipt=m2~acceptTransfer('done-1','IN','consumed-1',opts,'admin')
call ok repeatReceipt,'duplicate accepted as duplicate'
call check repeatReceipt~value~duplicate,'duplicate flag'
call check m2~depth('IN','admin')~value['total']=0,'duplicate no new package'
next=m2~put('IN','next-sequence',opts,'admin');call ok next,'new work'
call check next~value~sequence>watermark,'watermark not reused'
/* Recompaction must work on checkpoint records plus new journal traffic. */
second=.QueueJournalCompactor~new(m2~payloadCodec)~stage(m2~durableStore,copyRoot||'/queue.journal.compact-candidate')
call check second['sequence']=next~value~sequence,'second compaction highwater'
call check second['candidateBytes']<=second['sourceBytes'],'recompact nonexpanding'
/* Unknown operation is rejected before candidate creation. */
badRoot=root||'-bad'
bad=.QueueDurableStore~new(badRoot,.nil,'STRICT',.false)
ignore=bad~appendJournal('UNKNOWN_FUTURE_RECORD',.array~of('x'))
call check expectFailure(bad,badRoot||'/queue.journal.compact-candidate',codec),'unknown rejected'
call check .stream~new(badRoot||'/queue.journal.compact-candidate')~query('exists')=='','no bad candidate'
call check expectFailure(m~durableStore,candidate,codec),'existing candidate refused'
say 'PASS edge assertions='checks 'source='report['sourceBytes'] 'candidate='report['candidateBytes']
exit 0
ok: procedure expose checks
  use strict arg op,label
  if \op~ok then do; say 'FAIL' label op~code op~detail; exit 1; end
  checks+=1
  return
check: procedure expose checks
  use strict arg yes,label
  if \yes then do; say 'FAIL' label; exit 1; end
  checks+=1
  return
expectFailure: procedure
  use strict arg store,path,codec
  signal on syntax name refused
  ignore=.QueueJournalCompactor~new(codec)~stage(store,path)
  signal off syntax
  return .false
refused:
  signal off syntax
  return .true
::requires 'ObjectQueueTopics.cls'
::requires 'QueueJournalCompactor.cls'
::class TestClock subclass QueueTimeSource
::attribute tick
::method init
  self~tick=100
::method nowTick
  return self~tick
::method isExpired
  use strict arg expiry
  numeric digits 30
  return expiry<>0 & self~tick>=expiry

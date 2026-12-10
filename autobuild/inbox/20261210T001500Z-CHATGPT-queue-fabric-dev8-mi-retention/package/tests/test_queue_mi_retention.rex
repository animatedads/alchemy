/* Test-only MI retention integration against actual ObjectQueueManager.
 * Run in a fresh private work directory; no live service roots. */
parse arg root n
if n = "" then n = 3000
policy = .QueueMiRetentionPolicy~new('STANDALONE',64,32768,2,128)
manager = .ObjectQueueManager~new(root||'/sender',.nil,'admin',.nil,.nil,'STRICT',.nil,policy)
call ok manager~createQueue('WORK','TEMPORARY','OPS',2,'admin'),'create'
do i = 1 to n
  call ok manager~put('WORK','heartbeat',.nil,'admin'),'put'
  claimed=manager~claim('WORK','admin')
  call ok claimed,'claim'
  pkg=claimed~value
  call ok manager~ack('WORK',pkg~packageId,pkg~claimToken,'admin'),'ack'
end
stats=manager~trafficStatistics
call check stats['OBSERVED']=3*n+1,'observed events'
call check stats['RETAINED']<=64 & stats['RETAINED_BYTES']<=32768,'retention limits'
call check stats['OBSERVED']=stats['RETAINED']+stats['EVICTED']+stats['OMITTED'],'accounting'
call check stats['MEMORY_MODE']='STANDALONE' & \stats['LOCAL_TRAFFIC_FILE'],'MI mode'
call check manager~depth('WORK','admin')~value['total']=0,'no queued work left'
history=manager~traffic
call check history~items=stats['RETAINED'],'snapshot count'
call check history[history~items]~eventType='ACK','latest event'
call check manager~authorisedTraffic('stranger')~items=0,'ACL still filters history'
call check .stream~new(root||'/sender/traffic.log')~query('exists')='','no local traffic file'

/* Permanent queue: preserve durable dedup across ACK and restart. */
receiver=.ObjectQueueManager~new(root||'/receiver',.nil,'admin',.nil,.nil,'STRICT',.nil,policy)
call ok receiver~createQueue('INBOX','PERMANENT','OPS',2,'admin'),'receiver create'
opts=.table~new
opts['persistent']=.true
opts['sourceManager']='source'
do i=1 to 2
  accepted=receiver~acceptTransfer('id-'||i,'INBOX','payload',opts,'admin')
  call ok accepted,'accept'
  claimed=receiver~claim('INBOX','admin')
  call ok claimed,'claim accepted'
  pkg=claimed~value
  call ok receiver~ack('INBOX',pkg~packageId,pkg~claimToken,'admin'),'ack accepted'
end
before=bytes(root||'/receiver/queue.journal')
denied=receiver~acceptTransfer('id-3','INBOX','payload',opts,'admin')
call check \denied~ok & denied~code='RECEIPT_CAPACITY_OR_IDENTITY_LIMIT','cap'
call check bytes(root||'/receiver/queue.journal')=before,'no journal mutation'
duplicate=receiver~acceptTransfer('id-1','INBOX','payload',opts,'admin')
call check duplicate~ok & duplicate~value~duplicate,'duplicate survives cap'
call check receiver~depth('INBOX','admin')~value['total']=0,'no duplicate payload'
call check receiver~transferReceiptCount=2,'dedup count'
receiver=.nil
receiver2=.ObjectQueueManager~new(root||'/receiver',.nil,'admin',.nil,.nil,'STRICT',.nil,policy)
call check receiver2~transferReceiptCount=2,'durable receipt restart'
duplicate=receiver2~acceptTransfer('id-1','INBOX','payload',opts,'admin')
call check duplicate~ok & duplicate~value~duplicate,'duplicate survives restart'
call check receiver2~depth('INBOX','admin')~value['total']=0,'no recovered duplicate'
denied=receiver2~acceptTransfer('id-3','INBOX','payload',opts,'admin')
call check \denied~ok & denied~code='RECEIPT_CAPACITY_OR_IDENTITY_LIMIT','restart cap'
small=.QueueMiRetentionPolicy~new('STANDALONE',64,32768,1,128)
call check refused(root||'/receiver',small,.nil,'MI recovery refused'),'too-small recovery fails closed'
call check .stream~new(root||'/receiver/traffic.log')~query('exists')='','receiver no traffic file'
legacy=.ObjectQueueManager~new(root||'/legacy',.nil,'admin')
call ok legacy~createQueue('Q','TEMPORARY','OPS',1,'admin'),'legacy create'
call check bytes(root||'/legacy/traffic.log')>0,'legacy audit preserved'
call check refused(root||'/legacy',policy,.nil,'verified legacy traffic archive'),'legacy migration not silent'
call check refused(root||'/protected',policy,.object~new,'protected audit migration'),'protected mode refused'
oversized=.ObjectQueueManager~new('',.nil,'admin',.nil,.nil,'STRICT',.nil,policy)
call ok oversized~createQueue('Q','TEMPORARY','OPS',1,'admin'),'oversized create'
denied=oversized~acceptTransfer(copies('x',129),'Q','payload',.nil,'admin')
call check \denied~ok & oversized~transferReceiptCount=0,'oversized id refused'
say 'PASS manager MI retention messages='n 'observed='stats['OBSERVED'] 'retained='stats['RETAINED'] 'bytes='stats['RETAINED_BYTES']
exit 0
ok: procedure
  use arg verdict,label
  if \verdict~ok then do
    say 'FAIL' label verdict~code verdict~detail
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
bytes: procedure
  use arg path
  s=.stream~new(path)
  if s~open('read')\='READY:' then return 0
  count=s~chars
  ignore=s~close
  return count
refused: procedure
  use arg root,policy,protector,expected
  signal on syntax name denied
  instance=.ObjectQueueManager~new(root,.nil,'admin',.nil,protector,'STRICT',.nil,policy)
  signal off syntax
  return .false
denied:
  description=condition('O')['MESSAGE']
  signal off syntax
  return description~pos(expected)>0
::requires 'ObjectQueueFabric.cls'

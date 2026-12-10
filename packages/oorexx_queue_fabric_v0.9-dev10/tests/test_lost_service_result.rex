/* Architecture Tom Dyer. Qualification ChatGPT.
 * Actual QF dev7 channels + MI retention review c737e257.
 * In-process fault injection, NOT native XTP/authentication evidence.
 * Service names at the application seam; no ports or shell calls.
 */
parse arg root
if root = '' then exit 2
.local~checks=0
installed=.CryptoForeignRuntimeInstaller~install
digest=.CryptoHash~hashString("abc","SHA256")
e=installed["broker"]~lastEvidence
call check digest~lower=="ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" & e~outcomeCode=="COMPLETED" & e~providerId=="foreign.openssl.crypto","native crypto startup"
policyA=.QueueMiRetentionPolicy~new('STANDALONE',64,32768,0,1024)
policyB=.QueueMiRetentionPolicy~new('STANDALONE',64,32768,2,1024)
carrier=.LostResultTransport~new
ma=.ObjectQueueManager~new(root||'/A',.QueueGraphPayloadCodec~new,'admin',.nil,.nil,'STRICT',.nil,policyA)
mb=.ObjectQueueManager~new(root||'/B',.QueueGraphPayloadCodec~new,'admin',.nil,.nil,'STRICT',.nil,policyB)
call ok ma~createQueue('XMIT.B','PERMANENT','WIRE',4,'admin'),'sender queue'
call ok mb~createQueue('INBOX','PERMANENT','WIRE',4,'admin'),'receiver queue'
call ok mb~grant('INBOX','wire-b',.QueueAccess~PUT,'admin'),'receiver ACL'
fa=.QueueChannelFabric~new('QM.A',ma,carrier,'admin')
fb=.QueueChannelFabric~new('QM.B',mb,carrier,'admin')
ignore=carrier~registerEndpoint('QM.B',fb)
call ok fa~defineSenderChannel('A.TO.B','XMIT.B','QM.B','queue.channel.b','admin','wire-b',0,'PERMANENT','admin'),'sender service'
call ok fb~defineReceiverChannel('queue.channel.b','QM.A','wire-b','PERMANENT','admin'),'receiver service'
call ok fa~startSenderChannel('A.TO.B','admin'),'sender start'
call ok fb~startReceiverChannel('queue.channel.b','admin'),'receiver start'
call ok fa~defineRemoteQueue('B.INBOX','INBOX','QM.B','XMIT.B','A.TO.B','WIRE','PERMANENT','admin','admin'),'remote alias'
opts=.table~new
opts['persistent']=.true
opts['securityDomain']='WIRE'
payload=xrange('00'x,'ff'x)~copies(32)
queued=fa~put('B.INBOX',payload,opts,'admin')
call ok queued,'enqueue'
id=queued~value~transferId
carrier~mode='DROP'
first=fa~pump('A.TO.B',1,'admin')
call check \first~ok & first~code='CHANNEL_DELIVERY_FAILED','lost result refused'
call check carrier~lastService=='queue.channel.b','logical service selected'
call check carrier~lastTransfer==id,'same transfer delivered'
call check carrier~lastReceipt~transferId==id & \carrier~lastReceipt~duplicate,'receiver accepted first'
receiptId=carrier~lastReceipt~packageId
call check ma~depth('XMIT.B','admin')~value['ready']=1,'sender READY'
held=ma~browse('XMIT.B','admin')~value
call check held~payload~transferId==id & held~backoutCount=0,'same transfer no backout'
call check mb~depth('INBOX','admin')~value['ready']=1 & mb~transferReceiptCount=1,'one committed receiver item'
received=mb~get('INBOX','admin')
call ok received,'consume first'
call check received~value~payload==payload,'exact 8192-byte binary payload'
call check mb~depth('INBOX','admin')~value['total']=0,'receiver consumed'
/* Drop all runtime references before reopening the stores. */
ignore=carrier~unregisterEndpoint('QM.B')
fa=.nil; fb=.nil; ma=.nil; mb=.nil; held=.nil; received=.nil
ma=.ObjectQueueManager~new(root||'/A',.QueueGraphPayloadCodec~new,'admin',.nil,.nil,'STRICT',.nil,policyA)
mb=.ObjectQueueManager~new(root||'/B',.QueueGraphPayloadCodec~new,'admin',.nil,.nil,'STRICT',.nil,policyB)
fa=.QueueChannelFabric~new('QM.A',ma,carrier,'admin')
fb=.QueueChannelFabric~new('QM.B',mb,carrier,'admin')
ignore=carrier~registerEndpoint('QM.B',fb)
call check mb~transferReceiptCount=1 & mb~depth('INBOX','admin')~value['total']=0,'receiver receipt survives reopen after consumption'
call check ma~browse('XMIT.B','admin')~value~payload~transferId==id,'sender transfer survives reopen'
carrier~mode='TRANSPORT_ACK'
second=fa~pump('A.TO.B',1,'admin')
call check \second~ok & pos('TRANSFER_RECEIPT_REQUIRED',second~detail)>0,'transport ACK is not receipt'
call check ma~depth('XMIT.B','admin')~value['ready']=1,'transport ACK leaves READY'
carrier~mode='WRONG_RECEIPT'
third=fa~pump('A.TO.B',1,'admin')
call check \third~ok & pos('TRANSFER_RECEIPT_MISMATCH',third~detail)>0,'wrong receipt refused'
call check ma~depth('XMIT.B','admin')~value['ready']=1,'wrong receipt leaves READY'
held=ma~browse('XMIT.B','admin')~value
call check held~backoutCount=0 & held~payload~transferId==id,'failures never change identity or backout'
carrier~mode='VALID'
fourth=fa~pump('A.TO.B',1,'admin')
call ok fourth,'retry matching receipt'
call check carrier~lastReceipt~duplicate & carrier~lastReceipt~transferId==id & carrier~lastReceipt~packageId==receiptId,'same committed receipt returned duplicate'
call check ma~depth('XMIT.B','admin')~value['total']=0,'only matching receipt removes XMIT'
call check mb~depth('INBOX','admin')~value['total']=0 & mb~transferReceiptCount=1,'no duplicate resurrection'
call check fa~senderChannel('A.TO.B')~duplicateCount=1,'one acknowledged duplicate'
call check .stream~new(root||'/A/traffic.log')~query('exists')='' & .stream~new(root||'/B/traffic.log')~query('exists')='','no MI traffic files'
say 'PASS lost-service-result checks=' .local~checks 'service='carrier~lastService 'receiver_commits=1 sender_pending=0'
exit 0
ok: procedure
  use strict arg verdict,label
  if \verdict~ok then do
    say 'FAIL' label verdict~code verdict~detail
    exit 1
  end
  call check .true,label
  return
check: procedure
  use strict arg yes,label
  if \yes then do
    say 'FAIL' label
    exit 1
  end
  .local~checks=.local~checks+1
  say 'PASS' label
  return
::class LostResultTransport subclass QueueInProcessTransport
::attribute mode
::attribute lastService get
::attribute lastTransfer get
::attribute lastReceipt get
::method init
  expose mode lastService lastTransfer lastReceipt
  self~init:super
  mode='DROP'
::method deliver
  expose mode lastService lastTransfer lastReceipt
  use strict arg remoteManager, remoteChannel, envelope, principal
  lastService=remoteChannel
  lastTransfer=envelope~transferId
  if mode='TRANSPORT_ACK' then return .QueueOperationResult~success(.nil,'transport only')
  delivered=self~deliver:super(remoteManager,remoteChannel,envelope,principal)
  if \delivered~ok then return delivered
  lastReceipt=delivered~value
  if mode='DROP' then return .QueueOperationResult~failure('XTP_RESPONSE_UNCERTAIN','test drops result after receiver accepts')
  if mode='WRONG_RECEIPT' then return .QueueOperationResult~success(.QueueTransferReceipt~new('wrong-id',lastReceipt~packageId,lastReceipt~queueName,lastReceipt~acceptedAt,lastReceipt~sourceManager,.true))
  return delivered
::requires 'ObjectQueueChannels.cls'
::requires 'CryptoForeignRuntimeProvider.cls'

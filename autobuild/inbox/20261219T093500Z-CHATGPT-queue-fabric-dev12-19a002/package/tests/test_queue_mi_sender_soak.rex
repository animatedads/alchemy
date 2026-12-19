/* Exact queue/channel code; synthetic matching durable receipt transport only.
 * No network or live service. One manager is retained throughout the run. */
parse arg root n mode
if n='' then n=3000
if mode='' then mode='MI'
if mode='MI' then do
  policy=.QueueMiRetentionPolicy~new('STANDALONE',64,32768,0,128)
  manager=.ObjectQueueManager~new(root,.nil,'admin',.nil,.nil,'STRICT',.nil,policy)
end
else manager=.ObjectQueueManager~new(root,.nil,'admin')
call ok manager~createQueue('XMIT','TEMPORARY','OPS',1,'admin'),'create XMIT'
transport=.MatchingReceiptTransport~new
fabric=.QueueChannelFabric~new('MI',manager,transport,'admin')
call ok fabric~defineSenderChannel('LINK','XMIT','MU','LINK','admin','admin',3,'TEMPORARY','admin'),'define channel'
call ok fabric~startSenderChannel('LINK','admin'),'start channel'
call ok fabric~defineRemoteQueue('MU.REG','REGISTER','MU','XMIT','LINK','OPS','TEMPORARY','admin','admin'),'define remote'
do i=1 to n
  call ok fabric~put('MU.REG','heartbeat',.nil,'admin'),'put'
  call ok fabric~pump('LINK',1,'admin'),'pump'
end
if manager~depth('XMIT','admin')~value['total']\=0 then exit 3
if fabric~senderChannel('LINK')~sentCount\=n then exit 4
say 'PASS sent='n 'history='manager~traffic~items 'transport='transport~count
if mode='MI' then do
  stats=manager~trafficStatistics
  if stats['OBSERVED']\=3*n+1 then exit 5
  if stats['RETAINED']>64 | stats['RETAINED_BYTES']>32768 then exit 6
  if .stream~new(root||'/traffic.log')~query('exists')\='' then exit 7
  say 'observed='stats['OBSERVED'] 'retained='stats['RETAINED'] 'retained_bytes='stats['RETAINED_BYTES']
end
exit 0
ok: procedure
  use arg result,label
  if \result~ok then do
    say 'FAIL' label result~code result~detail
    exit 1
  end
  return
::class MatchingReceiptTransport
::attribute count get
::method init
  expose count
  count=0
::method deliver
  expose count
  use strict arg remoteManager,remoteChannel,envelope,principal
  count+=1
  receipt=.QueueTransferReceipt~new(envelope~transferId,'fixture-'||count,envelope~destinationQueue,.QueueClock~timestamp,envelope~sourceManager,.false)
  return .QueueOperationResult~success(receipt)
::requires 'ObjectQueueChannels.cls'

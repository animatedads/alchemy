/* restart_probe.rex WORK N : N deliveries to a receiver, then a second receiver (new handler, same root) as after a
 * restart: does it bring back the receipts, and how long does its first delivery take?  Claude (Opus 5.5), 10 Dec 2026. */
parse arg work n .
fast = .RexxOSFastCryptoProbe~require('restart-probe')
.ObjectQueueManager~define('DIAGSIZES', 'expose transferReceipts; return transferReceipts~items')
keyHex = copies('ab', 32)
call SysMkDir work'/mu'
manifest = work'/mu.manifest'; call lineout manifest, 'GRID.MN.T1|grid-node|k1|'keyHex'|l2|02:00:00:00:00:02|REG.T1|GRID.REG.T1|GRID'; call lineout manifest
scodec = .QueueGraphPayloadCodec~new; smgr = .ObjectQueueManager~new(.nil, scodec, 'admin'); ns = .QueueXTPNonceSource~new
p = .Directory~new; p['schema'] = 'other.schema/1'; p['pad'] = copies('x', 600)
h = .QueueXtpRequestHandler~new('GRID.MU.TEST', work'/mu', manifest, 'admin')
do i = 1 to n; call deliver h, i; end
say 'FIRST receiver receipts='h~manager~diagSizes
drop h
t0 = time('E')
h2 = .QueueXtpRequestHandler~new('GRID.MU.TEST', work'/mu', manifest, 'admin')
call deliver h2, n + 1
say 'RESTARTED receiver first delivery' format(time('E') - t0, , 3) 's, receipts='h2~manager~diagSizes
call deliver h2, 1
say 'RESTARTED receiver resend of transfer 1 (from before the restart): duplicate='dupOf
exit 0
deliver:
  use arg hh, k
  env = .QueueTransmissionEnvelope~new('xfer-'k, 'GRID.MN.T1', 'XMIT.REG', 'pkg-'k, 'GRID.MU.TEST', 'GRID.REG.T1', p, .nil, 0, .true, 'GRID')
  nonce = ns~nextNonceHex
  command = .QueueRecordCodec~encode('DELIVER', .array~of(.QueueXTPTransportBuild~PROTOCOL, scodec~encode(env)))
  frame = .QueueXTPWire~request(keyHex, 'xfer-'k'-'nonce~left(16), 'GRID.MN.T1', 'GRID.MU.TEST', 'REG.T1', 'grid-node', 'k1', nonce, command)
  reply = hh~handle(frame, 'l2', '02:00:00:00:00:02')
  o = .QueueXTPWire~open(keyHex, reply, 'RESP')
  dupOf = '?'
  if o~ok then do
    row = .QueueRecordCodec~decode(o~value['plaintext'])
    dupOf = row[11]
    if k = 1 | k > n then say 'REPLY' k 'ok='row[3] 'transfer='row[6] 'duplicate='row[11]
  end
  else say 'REPLY' k 'open failed' o~code
  return
::requires 'RexxOSFastCryptoProbe.cls'
::requires 'ObjectQueueXTPTransport.cls'
::requires 'QueueXtpRequestHandler.cls'

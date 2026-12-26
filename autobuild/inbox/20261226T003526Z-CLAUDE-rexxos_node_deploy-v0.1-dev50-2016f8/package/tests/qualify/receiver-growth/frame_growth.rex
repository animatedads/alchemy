/* frame_growth.rex WORK N MODE : the MU receiver alone.  Real DELIVER frames, built as QueueXTPClientTransport
 * builds them, go straight to QueueXtpRequestHandler~handle; no sender manager, no session.
 * MODE handler: the handler as in G6 Q3.  MODE openonly: only QueueXTPWire~open of each frame (crypto layer).
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 10 Dec 2026. */
parse arg work n mode .
fast = .RexxOSFastCryptoProbe~require('frame-growth')
.ObjectQueueManager~define('DIAGRETIRE', 'expose transferReceipts; transferReceipts~empty; return 0')
.ObjectQueueManager~define('DIAGSIZES', 'expose transferReceipts; return "receipts="transferReceipts~items')
keyHex = copies('ab', 32)
call SysMkDir work'/mu'
manifest = work'/mu.manifest'; call lineout manifest, 'GRID.MN.T1|grid-node|k1|'keyHex'|l2|02:00:00:00:00:02|REG.T1|GRID.REG.T1|GRID'; call lineout manifest
handler = .QueueXtpRequestHandler~new('GRID.MU.TEST', work'/mu', manifest, 'admin')
scodec = .QueueGraphPayloadCodec~new
smgr = .ObjectQueueManager~new(.nil, scodec, 'admin')   /* registers the envelope type with scodec */
ns = .QueueXTPNonceSource~new
p = .Directory~new; p['schema'] = 'other.schema/1'; p['pad'] = copies('x', 600)
base = 0; bad = 0
do i = 1 to n
  env = .QueueTransmissionEnvelope~new('xfer-'i, 'GRID.MN.T1', 'XMIT.REG', 'pkg-'i, 'GRID.MU.TEST', 'GRID.REG.T1', p, .nil, 0, .true, 'GRID')
  nonce = ns~nextNonceHex; correlation = 'xfer-'i'-'nonce~left(16)
  command = .QueueRecordCodec~encode('DELIVER', .array~of(.QueueXTPTransportBuild~PROTOCOL, scodec~encode(env)))
  frame = .QueueXTPWire~request(keyHex, correlation, 'GRID.MN.T1', 'GRID.MU.TEST', 'REG.T1', 'grid-node', 'k1', nonce, command)
  if mode = 'openonly' then do  /* crypto layer only */
    o = .QueueXTPWire~open(keyHex, frame, 'REQ'); if \o~ok then bad += 1
  end
  else do
    reply = handler~handle(frame, 'l2', '02:00:00:00:00:02')
    if i = 1 then say 'REPLY' reply~length
    if mode = 'retire' then ignore = handler~manager~diagRetire
  end
  if i = 1000 then base = rss()
  if i // 1000 = 0 then do; m = handler~manager; d = '-'; if m <> .nil then d = m~diagSizes; call SysFileTree '/proc/self/fd/*', 'fd.', 'F'; say 'FRAME i='i 'rss_kb='rss() d 'bad='bad 'fds='fd.0; end
end
say 'GROWTH' mode format((rss() - base) / max(1, n - 1000), , 2) 'kB per frame'
exit 0
rss: procedure
  s = .stream~new('/proc/self/status'); s~open('read'); v = 0
  do 60; l = s~linein; if l~left(6) = 'VmRSS:' then do; v = l~word(2); leave; end; end
  s~close; return v
::requires 'RexxOSFastCryptoProbe.cls'
::requires 'ObjectQueueXTPTransport.cls'
::requires 'QueueXtpRequestHandler.cls'

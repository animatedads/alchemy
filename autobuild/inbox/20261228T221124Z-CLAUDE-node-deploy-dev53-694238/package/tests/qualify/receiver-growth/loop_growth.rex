/* loop_growth.rex WORK N SCHEMA : the grid's real client and receiver stack in one process, with a loopback
 * session in place of XTP.  QueueXTPClientTransport -> QueueXtpSessionWire -> LoopbackSession ->
 * QueueXtpRequestHandler~handle (the MU receiver).  Every 1000 deliveries: RSS and the receiver manager's sizes.
 * SCHEMA: the payload schema; 'rexxos.grid.mesh-node-profile/0.1' also runs updateGridRegistration.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 10 Dec 2026. */
parse arg work n schema .
.ObjectQueueManager~define('DIAGSIZES', 'expose packageIndex transferReceipts traffic; return "pkgIndex="packageIndex~items "receipts="transferReceipts~items')
fast = .RexxOSFastCryptoProbe~require('loop-growth')
keyHex = copies('ab', 32)
call SysMkDir work'/mu'; call SysMkDir work'/mi'
routes = work'/mi.routes'; call lineout routes, 'GRID.MU.TEST' || '09'x || '2' || '09'x || 'l2' || '09'x || '02:00:00:00:00:01' || '09'x || 'eth0' || '09'x || '5' || '09'x || '1'; call lineout routes
call value 'XTP_ROUTE_FILE', routes, 'ENVIRONMENT'
manifest = work'/mu.manifest'; call lineout manifest, 'GRID.MN.T1|grid-node|k1|'keyHex'|l2|02:00:00:00:00:02|REG.T1|GRID.REG.T1|GRID'; call lineout manifest
handler = .QueueXtpRequestHandler~new('GRID.MU.TEST', work'/mu', manifest, 'admin')
factory = .LoopbackFactory~new(handler)
tr = .QueueXTPClientTransport~new('queue.transport', 'admin', .nil, .nil, 'none', 1048576, factory)
ignore = tr~registerEndpoint('GRID.MU.TEST', 'GRID.MU.TEST', routes, 'grid-node', 'k1', keyHex, 3000, 6, 1, 0, 'none')
policy = .QueueMiRetentionPolicy~new('STANDALONE', 64, 32768, 0, 128)
mgr = .ObjectQueueManager~new(work'/mi', .QueueGraphPayloadCodec~new, 'admin', .nil, .nil, 'STRICT', .nil, policy)
r = mgr~createQueue('XMIT.REG', 'TEMPORARY', 'GRID', 8, 'admin')
fab = .QueueChannelFabric~new('GRID.MN.T1', mgr, tr, 'admin')
r = fab~defineSenderChannel('TO.MU', 'XMIT.REG', 'GRID.MU.TEST', 'REG.T1', 'admin', 'grid-node', 1, 'TEMPORARY', 'admin')
r = fab~startSenderChannel('TO.MU', 'admin')
r = fab~defineRemoteQueue('MU.REG', 'GRID.REG.T1', 'GRID.MU.TEST', 'XMIT.REG', 'TO.MU', 'GRID', 'TEMPORARY', 'admin', 'admin')
r = fab~grantRemotePut('MU.REG', 'grid-node', 'admin')
opts = .table~new; opts['persistent'] = .true; opts['securityDomain'] = 'GRID'
base = 0
do i = 1 to n
  p = .Directory~new; p['schema'] = schema; p['node_id'] = 'MN1-T'; p['grid_id'] = 'G'; p['mu_id'] = 'MU'; p['i'] = i; p['pad'] = copies('x', 600)
  r = fab~put('MU.REG', p, opts, 'grid-node'); if \r~ok then do; say 'put' i r~code r~detail; leave; end
  r = fab~pump('TO.MU', 1, 'admin'); if \r~ok then do; say 'pump' i r~code r~detail; leave; end
  if i = 1000 then base = rss()
  if i // 1000 = 0 then do
    m = handler~manager; d = '-'; if m <> .nil then d = m~diagSizes
    say 'LOOP i='i 'rss_kb='rss() d
  end
end
say 'GROWTH' (rss() - base) 'kB from 1000 to' n '=' format((rss() - base) / max(1, n - 1000), , 2) 'kB per delivery'
exit 0
rss: procedure
  s = .stream~new('/proc/self/status'); s~open('read'); v = 0
  do 60; l = s~linein; if l~left(6) = 'VmRSS:' then do; v = l~word(2); leave; end; end
  s~close; return v

::class LoopbackFactory public
::method init
  expose handler
  use strict arg handler
::method open
  expose handler
  use strict arg peer, service, timeoutMs, protection
  return .LoopbackSession~new(handler, peer, service)
::class LoopbackSession public
::method init
  expose handler peer service reply flag
  use strict arg handler, peer, service
  reply = .nil; flag = ''
::method info
  expose peer service
  d = .directory~new; d['PEER'] = peer~lower; d['SERVICE'] = service; d['PROTECTION'] = 'none'; d['KEYID'] = '-'
  return d
::method write
  expose handler reply
  use strict arg bytes, eom = .false, timeoutMs = (-1)
  reply = handler~handle(bytes, 'l2', '02:00:00:00:00:02')
  return bytes~length
::method read
  expose reply flag
  use strict arg max, timeoutMs = (-1)
  part = reply; reply = ''; flag = 'EOM'
  return part
::method lastFlag
  expose flag
  return flag
::method close
  return 0
::method abort
  return 0

::requires 'RexxOSFastCryptoProbe.cls'
::requires 'ObjectQueueXTPTransport.cls'
::requires 'QueueXtpRequestHandler.cls'

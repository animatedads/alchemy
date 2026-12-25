/* rx_growth.rex ROOT N [GET=1] : what a long-lived Queue Fabric receiver keeps per delivery.
 * In-process: an MI-mode sender manager and a legacy (durable root) receiver manager, as the MU's
 * QueueXtpRequestHandler keeps since G6 Q3.  Every 1000 deliveries: RSS and the size of each of the receiver
 * manager's collections (read through a diagnostic method defined in the manager's own class scope).
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 10 Dec 2026.  Queue Fabric v0.9-dev8: ChatGPT. */
parse arg root n getEach mimic .
if getEach = '' then getEach = 1
if mimic = '' then mimic = 0
.ObjectQueueManager~define('DIAGSIZES', 'expose packageIndex transferReceipts queues unitsOfWork queueOrder routes triggers traffic queueReferenceGuards recoveryWarnings;' -
  'out = "pkgIndex="sz(packageIndex) "receipts="sz(transferReceipts) "queues="sz(queues) "uow="sz(unitsOfWork) "order="sz(queueOrder)' -
  '"routes="sz(routes) "triggers="sz(triggers) "guards="sz(queueReferenceGuards) "warnings="sz(recoveryWarnings) "traffic="tr(traffic); return out;' -
  'sz: procedure; use arg c; if c == .nil then return "nil"; if c~hasMethod("ITEMS") then return c~items; return c~class~id;' -
  'tr: procedure; use arg t; if t == .nil then return "nil"; if t~hasMethod("ITEMS") then return t~items; if t~hasMethod("STATISTICS") then return t~statistics["RETAINED"]; return t~class~id')
codec = .QueueGraphPayloadCodec~new
policy = .QueueMiRetentionPolicy~new('STANDALONE', 64, 32768, 0, 128)
smgr = .ObjectQueueManager~new(root'/s', .QueueGraphPayloadCodec~new, 'admin', .nil, .nil, 'STRICT', .nil, policy)
rcodec = .QueueGraphPayloadCodec~new
rmgr = .ObjectQueueManager~new(root'/r', rcodec, 'admin')
tr = .CodecTransport~new(rcodec)
sfab = .QueueChannelFabric~new('GRID.MN.T1', smgr, tr, 'admin')
rfab = .QueueChannelFabric~new('GRID.MU.TEST', rmgr, tr, 'admin')
ignore = tr~registerEndpoint('GRID.MU.TEST', rfab)
call ok rmgr~createQueue('GRID.REG.T1', 'TEMPORARY', 'GRID', 64, 'admin'), 'dest queue'
call ok rmgr~grant('GRID.REG.T1', 'grid-node', .QueueAccess~PUT, 'admin'), 'grant'
call ok rfab~defineReceiverChannel('REG.T1', 'GRID.MN.T1', 'grid-node', 'TEMPORARY', 'admin'), 'receiver'
call ok rfab~startReceiverChannel('REG.T1', 'admin'), 'start receiver'
call ok smgr~createQueue('XMIT.REG', 'TEMPORARY', 'GRID', 8, 'admin'), 'xmit'
call ok sfab~defineSenderChannel('TO.MU', 'XMIT.REG', 'GRID.MU.TEST', 'REG.T1', 'admin', 'grid-node', 1, 'TEMPORARY', 'admin'), 'sender'
call ok sfab~startSenderChannel('TO.MU', 'admin'), 'start sender'
call ok sfab~defineRemoteQueue('MU.REG', 'GRID.REG.T1', 'GRID.MU.TEST', 'XMIT.REG', 'TO.MU', 'GRID', 'TEMPORARY', 'admin', 'admin'), 'remote q'
call ok sfab~grantRemotePut('MU.REG', 'grid-node', 'admin'), 'grant remote'
opts = .table~new; opts['persistent'] = .true; opts['securityDomain'] = 'GRID'
base = 0
do i = 1 to n
  p = .Directory~new; p['schema'] = 'rexxos.grid.mesh-node-profile/0.1'; p['i'] = i; p['pad'] = copies('x', 600)
  r = sfab~put('MU.REG', p, opts, 'grid-node'); if \r~ok then do; say 'put' i r~code r~detail; leave; end
  if mimic then do   /* what QueueXtpRequestHandler does on every delivery */
    rr = rfab~defineReceiverChannel('REG.T1', 'GRID.MN.T1', 'grid-node', 'TEMPORARY', 'admin')
    ignore = rfab~startReceiverChannel('REG.T1', 'admin')
  end
  r = sfab~pump('TO.MU', 1, 'admin'); if \r~ok then do; say 'pump' i r~code r~detail; leave; end
  if getEach then do; g = rmgr~get('GRID.REG.T1', 'admin'); if \g~ok then do; say 'get' i g~code g~detail; leave; end; end
  if i = 1000 then base = rss()
  if i // 1000 = 0 then say 'GROW i='i 'rss_kb='rss() rmgr~diagSizes 'tlog_kb='kb(root'/r/traffic.log')
end
say 'GROWTH' (rss() - base) 'kB from 1000 to' n '=' format((rss() - base) / max(1, n - 1000), , 2) 'kB per delivery'
exit 0
ok: if \arg(1)~ok then say 'SETUP' arg(2) arg(1)~code arg(1)~detail; return
kb: procedure; s = .stream~new(arg(1))~query('size'); if s = '' then return 0; return s % 1024
rss: procedure
  s = .stream~new('/proc/self/status'); s~open('read'); v = 0
  do 60; l = s~linein; if l~left(6) = 'VmRSS:' then do; v = l~word(2); leave; end; end
  s~close; return v
::class CodecTransport public subclass QueueInProcessTransport
::method init
  expose rc sc
  use strict arg rc
  sc = .QueueGraphPayloadCodec~new
  ignore = .ObjectQueueManager~new(.nil, sc, 'admin')
  self~init:super
::method deliver
  expose rc sc
  use arg remoteManager, remoteChannel, envelope, principal
  decoded = rc~decode(sc~encode(envelope))
  return self~deliver:super(remoteManager, remoteChannel, decoded, principal)
::requires 'ObjectQueueChannels.cls'

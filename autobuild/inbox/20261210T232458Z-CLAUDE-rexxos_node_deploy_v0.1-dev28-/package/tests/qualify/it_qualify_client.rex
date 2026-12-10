/* it_qualify_client.rex ROUTES MU_PEER SOURCE_MANAGER KEY_HEX N WORK
 * Qualification asked by ChatGPT (REQ-00009493): N real native XTP named-service sends (queue.transport over
 * in-process L2 sessions) from ONE Queue Fabric manager in MI mode, never recreated, as grid-mn-agent sends.
 * Every 1000 sends it prints RSS, the work directory's size, the manager's traffic window and the transmission
 * queue's depth.  The receiver drops some RESULTs after it has accepted the transfer (it_qualify_server.rex):
 * the sender must send again, the receiver must answer with the duplicate receipt, and nothing may be left
 * pending at the end.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 10 Dec 2026. */
parse arg routes muPeer source keyHex n work .
fails = 0; checks = 0
fast = .RexxOSFastCryptoProbe~require('it-qualify')
tr = .QueueXTPClientTransport~new('queue.transport', 'admin', .nil, .nil, 'none')
ignore = tr~registerEndpoint(muPeer, muPeer, routes, 'grid-node', 'k1', keyHex, 3000, 6, 1, 0, 'none')
policy = .QueueMiRetentionPolicy~new('STANDALONE', 64, 32768, 0, 128)
mgr = .ObjectQueueManager~new(work, .QueueGraphPayloadCodec~new, 'admin', .nil, .nil, 'STRICT', .nil, policy)
r = mgr~createQueue('XMIT.REG', 'TEMPORARY', 'GRID', 8, 'admin')
fab = .QueueChannelFabric~new(source, mgr, tr, 'admin')
r = fab~defineSenderChannel('TO.MU', 'XMIT.REG', muPeer, 'REG.T1', 'admin', 'grid-node', 1, 'TEMPORARY', 'admin')
call check r~ok, 'sender channel defined ('r~code')'
r = fab~startSenderChannel('TO.MU', 'admin')
r = fab~defineRemoteQueue('MU.REG', 'GRID.REG.'source~substr(9), muPeer, 'XMIT.REG', 'TO.MU', 'GRID', 'TEMPORARY', 'admin', 'admin')
call check r~ok, 'remote queue defined ('r~code')'
r = fab~grantRemotePut('MU.REG', 'grid-node', 'admin')
opts = .table~new; opts['persistent'] = .true; opts['securityDomain'] = 'GRID'
acked = 0; retries = 0; failCodes = .bag~new; base = 0; peak = 0; t0 = time('E')
do i = 1 to n
  p = .Directory~new; p['schema'] = 'rexxos.grid.mesh-node-profile/0.1'; p['i'] = i; p['pad'] = copies('x', 600)
  r = fab~put('MU.REG', p, opts, 'grid-node')
  if \r~ok then do; say 'put failed' i r~code r~detail; leave; end
  /* as grid-mn-agent: pump until the message is acknowledged; a lost RESULT leaves it on the transmission queue */
  do try = 1 to 5
    r = fab~pump('TO.MU', 1, 'admin')
    if r~ok then leave
    retries += 1; failCodes~put(r~code)
    if retries <= 5 then say 'INFO pump failed at send' i 'try' try':' r~code r~detail~left(160)
    ignore = fab~startSenderChannel('TO.MU', 'admin')   /* as grid-mn-agent (F13): restart the channel, send again */
  end
  if r~ok then acked += 1
  else do; say 'not acknowledged after 5 pumps' i r~code r~detail; leave; end
  if i = min(1000, n) then base = rss()
  if i // 1000 = 0 then do
    v = rss(); peak = max(peak, v)
    st = mgr~trafficStatistics
    say 'QUAL i='i 'rss_kb='v 'work_kb='duKb(work) 'traffic_observed='st['OBSERVED'] 'retained='st['RETAINED'] 'retained_bytes='st['RETAINED_BYTES'] 'receipts='st['TRANSFER_RECEIPTS'] -
        'xmit_depth='xmitDepth(mgr) 'retries='retries 's='format(time('E') - t0, , 0)
  end
end
grow = rss() - base
say 'INFO' acked 'of' n 'acknowledged,' retries 'resends after a failed pump; failure codes:' codes(failCodes)
say 'INFO RSS grew' grow 'kB from send' min(1000, n) 'to' n '(peak' peak 'kB); work' duKb(work) 'kB; wall' format(time('E') - t0, , 0) 's'
call check acked = n, n 'sends acknowledged by the receiver with one manager, never recreated ('acked')'
call check xmitDepth(mgr) = 0, 'nothing pending on the transmission queue at the end (depth' xmitDepth(mgr)')'
call check retries > 0, 'the lost RESULTs were seen and sent again ('retries')'
call check grow < 4096, 'RSS bounded over' n 'sends (grew' grow 'kB)'
call check .stream~new(work'/traffic.log')~query('exists') == '', 'no traffic.log in MI mode'
say 'CLIENT' checks - fails 'of' checks 'passed'
if fails > 0 then exit 1
exit 0

check:
  checks += 1
  if arg(1) then say 'PASS' arg(2)
  else do; say 'FAIL' arg(2); fails += 1; end
  return

xmitDepth: procedure
  use arg mgr
  r = mgr~depth('XMIT.REG', 'admin')
  if \r~ok then return r~code
  return r~value['total']

codes: procedure
  use arg b
  out = ''
  s = .set~new; do c over b; s~put(c); end
  do c over s; out = out c || '=' || b~items(c); end
  if out = '' then return 'none'
  return out~strip

duKb: procedure
  use arg dir
  call SysFileTree dir'/*', 'f.', 'FSO'
  total = 0
  do i = 1 to f.0; total += .stream~new(f.i)~query('size'); end
  return (total + 1023) % 1024

rss: procedure
  s = .stream~new('/proc/self/status'); s~open('read')
  v = 0
  do 60
    l = s~linein
    if l~left(6) = 'VmRSS:' then do; v = l~word(2); leave; end
  end
  s~close
  return v

::requires 'RexxOSFastCryptoProbe.cls'
::requires 'ObjectQueueXTPTransport.cls'
::requires 'XtpSession.cls'

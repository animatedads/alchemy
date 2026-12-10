/* it_qualify_server.rex LISTEN_PEERS MANAGER ROOT MANIFEST MAX_REQUESTS CARRIERS LOSE_EVERY
 * The receiving end for it_qualify.sh: the grid's own request handler and session service, in one process.
 * Every LOSE_EVERY-th request is handled (the transfer is accepted and journaled) and then its RESULT is
 * lost: the session is aborted instead of answered, as when the reply frame never reaches the sender.
 * Every 1000 requests it prints its RSS and the root's size.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 10 Dec 2026. */
parse arg listen manager root manifest maxReq carriers loseEvery .
carriers = carriers~changestr(',', ' ')
fast = .RexxOSFastCryptoProbe~require('it-qualify-server')
handler = .LosingHandler~new(manager, root, manifest, 'admin')
handler~loseEvery = loseEvery
service = .QueueXtpSessionService~new(listen, 'queue.transport', handler, 10000, 5000, , 'none', , carriers)
say 'READY'; call lineout , ''
served = service~run(maxReq)
say 'SERVER served='served 'refused='service~refused 'lost_results='handler~lost
exit 0

::class LosingHandler subclass QueueXtpRequestHandler
::attribute loseEvery
::attribute lost
::attribute seen
::method init
  expose lost seen
  forward class (super) continue
  lost = 0; seen = 0
::method handle
  expose loseEvery lost seen
  use strict arg frame, carrier, source
  reply = self~handle:super(frame, carrier, source)
  seen += 1
  if seen // 1000 = 0 then do
    m = .nil; rc = '-'; obs = '-'; if self~hasMethod('MANAGER') then m = self~manager
    if m <> .nil then do; st = m~trafficStatistics; rc = st['TRANSFER_RECEIPTS']; obs = st['RETAINED']; end
    call lineout 'STDERR', 'QUALSRV n='seen 'rss_kb='rss() 'lost='lost 'receipts='rc 'traffic_retained='obs
  end
  if loseEvery > 0 & seen // loseEvery = 0 then do
    lost += 1
    raise syntax 88.900 array('it_qualify: RESULT lost after the transfer was accepted')
  end
  return reply

::routine rss
  s = .stream~new('/proc/self/status'); s~open('read')
  v = 0
  do 60
    l = s~linein
    if l~left(6) = 'VmRSS:' then do; v = l~word(2); leave; end
  end
  s~close
  return v

::requires 'RexxOSFastCryptoProbe.cls'
::requires 'QueueXtpRequestHandler.cls'
::requires 'QueueXtpSessionService.cls'

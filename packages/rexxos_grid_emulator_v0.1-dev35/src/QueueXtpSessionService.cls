/* QueueXtpSessionService.cls: the receiving end of queue.transport/2 over XTP sessions, in one process.
 *
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 9 Dec 2026.  G7.2 (13 Dec 2026): stop, served and refused
 * unguarded; found and proved by Claude (Opus 5.5), node-deploy chat (REQ-00011423, branch review/qf-xtp-probes-20261213).
 *
 * Replaces "qf-xtp-rpc server", which forked a handler program for every request.  Here one ooRexx
 * process listens for XTP sessions to a named service (XTP dev38, XtpSessionListener), reads one
 * request message per session under one absolute deadline and a size bound, asks the handler for the
 * reply, writes it as one message and closes the session.  No shell, helper process or file.
 *
 *   handler = an object with handle(frame, carrier, source) -> reply bytes (QueueXtpRequestHandler)
 *   service = .QueueXtpSessionService~new('GRID.MU.MU-ED209M', 'queue.transport', handler)
 *   service~run                 -- until stop, or maxRequests served
 *
 * Requests are served one at a time, as qf-xtp-rpc served them.  A slow or silent peer holds the
 * service for at most requestMs; libxtp keeps accepting new sessions meanwhile (backlog 64).
 * Progress lines go to STDERR in the grid's "QF XTP ..." form, which the unit journal keeps.
 */
::class QueueXtpSessionService public
::attribute served get unguarded       /* G7.2: read while run serves (REQ-00011423) */
::attribute refused get unguarded
::attribute carrier get
::method init
  expose listeners carrierOf service handler requestMs replyMs maxRequest stopFlag served refused clock carrier minimumProtection
  use strict arg listenPeers, service, handler, requestMs = 10000, replyMs = 5000, maxRequest = (.QueueXTPTransportBuild~MAX_FRAME_BYTES), minimumProtection = 'none', clock = .nil, carriersAllowed = 'l2 raw36'
  if \handler~hasMethod('HANDLE') then raise syntax 88.900 array('Queue XTP session service: handler has no HANDLE method')
  if service~string~strip = '' then raise syntax 88.900 array('Queue XTP session service: service name required')
  minimumProtection = minimumProtection~lower
  if wordpos(minimumProtection, 'none authenticate encrypt') = 0 then raise syntax 88.900 array('Minimum protection must be none, authenticate or encrypt')
  if clock == .nil then clock = .QueueXtpClock~new
  listeners = .array~new; carrierOf = .array~new; served = 0; refused = 0; stopFlag = .false
  carrier = ''
  require = minimumProtection <> 'none'
  do peer over listenPeers~makeArray(',')
    peer = peer~strip
    if peer = '' then iterate
    ev = .XtpSession~serviceEvidence(peer, service)
    c = ev['CARRIER']~lower
    if wordpos(c, carriersAllowed) = 0 then raise syntax 88.900 array('Queue XTP session service: carrier' c 'of route' peer 'is outside policy ('carriersAllowed')')
    listeners~append(.XtpSessionListener~new(peer, service, require))
    carrierOf~append(c)
    carrier = (carrier c)~strip
  end
  if listeners~items = 0 then raise syntax 88.900 array('Queue XTP session service: no listen route')

::method stop unguarded               /* G7.2: run is guarded and loops; a guarded stop waited for ever */
  expose stopFlag
  stopFlag = .true

/* Accept and serve until stop, or until maxRequests sessions have been served (0 = no limit). */
::method run
  expose listeners carrierOf stopFlag served
  use strict arg maxRequests = 0, acceptMs = 250
  call lineout 'STDERR', 'QF XTP SESSION SERVICE READY carriers='||self~carrier 'listeners='||listeners~items
  do while \stopFlag
    do i = 1 to listeners~items
      s = listeners[i]~accept(acceptMs)
      if s == .nil then iterate
      ignore = self~serveGuarded(s, carrierOf[i])
      if maxRequests > 0 & served >= maxRequests then leave
    end
    if maxRequests > 0 & served >= maxRequests then leave
  end
  do l over listeners; ignore = l~close; end
  call lineout 'STDERR', 'QF XTP SESSION SERVICE STOPPED served='||served 'refused='||self~refused
  return served

/* An error that escapes serve must not end the service: log it, release the session, go on. */
::method serveGuarded private
  use strict arg session, carrier
  signal on syntax name escaped
  return self~serve(session, carrier)
escaped:
  co = condition('O'); why = ''
  if co \== .nil then why = co['CODE'] co['MESSAGE']
  call lineout 'STDERR', 'QF XTP SESSION SERVICE ERROR' why
  signal on syntax name gone
  ignore = session~abort
gone:
  return 0

/* One session: one request, one reply.  The session is always released. */
::method serve
  expose service handler requestMs replyMs maxRequest served refused clock minimumProtection
  use strict arg session, carrier
  started = clock~nowMs
  deadline = started + requestMs
  signal on syntax name failed
  info = session~info
  source = info['PEER']~string~lower
  if info['SERVICE'] \== service then return self~drop(session, 'SERVICE' info['SERVICE'], source)
  if wordpos(info['PROTECTION']~lower, 'none authenticate encrypt') < wordpos(minimumProtection, 'none authenticate encrypt') then
    return self~drop(session, 'PROTECTION' info['PROTECTION'], source)
  request = ''
  do forever
    left = deadline - clock~nowMs
    if left < 1 then return self~drop(session, 'DEADLINE' request~length 'bytes after' requestMs 'ms', source)
    part = session~read(min(65536, maxRequest - request~length + 1), left)
    flag = session~lastFlag
    if part == .nil then return self~drop(session, 'READ', source)
    request = request || part
    if request~length > maxRequest then return self~drop(session, 'TOO_LARGE' request~length, source)
    if flag = 'EOM' then leave
    if flag = 'TIMEOUT' then return self~drop(session, 'DEADLINE' request~length 'bytes after' requestMs 'ms', source)
    if flag = 'END' then return self~drop(session, 'END before a whole request', source)
    if part~length = 0 then return self~drop(session, 'NO_PROGRESS', source)
  end
  reply = handler~handle(request, carrier, source)
  if reply~length = 0 then reply = 'UNAUTHENTICATED:EMPTY_REPLY'
  written = session~write(reply, .true, replyMs)
  if written \= reply~length then return self~drop(session, 'WRITE' written, source)
  ignore = session~close(1000)
  served += 1
  call lineout 'STDERR', 'QF XTP SESSION SERVED carrier='||carrier 'source='||source 'request_bytes='||request~length 'reply_bytes='||reply~length 'ms='||(clock~nowMs - started)
  return 1
failed:
  co = condition('O'); why = ''
  if co \== .nil then why = co['MESSAGE']
  return self~drop(session, 'ERROR' why, '')

::method drop private
  expose refused
  use strict arg session, why, source
  refused += 1
  signal on syntax name gone
  ignore = session~abort
gone:
  call lineout 'STDERR', 'QF XTP SESSION DROPPED source='||source 'reason='||why
  return 0

::requires 'XtpSession.cls'
::requires 'QueueXtpSessionWire.cls'
::requires 'ObjectQueueXTPTransport.cls'

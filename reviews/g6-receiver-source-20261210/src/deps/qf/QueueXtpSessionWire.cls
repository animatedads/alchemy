/* QueueXtpSessionWire.cls: one bounded request/reply exchange over one XTP session.
 *
 * Architecture: Tom Dyer.
 * Coding: ChatGPT (candidate1, 29 Oct 2026; monotonic clock, 10 Dec 2026); Claude (Opus 5.5) (dev2, 9-10 Dec 2026).
 *
 * The session gives a wire exchange, NOT a durable Queue Fabric acknowledgement:
 * QueueXtpReceiptGate (or the queue.transport/2 frame check of the caller) owns that.
 *
 * dev2 changes (Claude (Opus 5.5)):
 *  D1  One absolute deadline for the whole exchange (open, write, every read, close).
 *      candidate1 applied ioTimeout to each read on its own, so a peer that trickled
 *      one byte per read kept the exchange alive until the reply bound was reached.
 *  D2  The peer check compares the session's PEER with the route's DESTINATION.
 *      XtpSession~info answers PEER as an address (a MAC on L2, ip:port on UDP), never
 *      the route name; candidate1 compared it with the route name, so every real
 *      session failed with XTP_SESSION_IDENTITY_MISMATCH.  Its mock tests could not see it.
 *  D3  The minimum protection is a constructor argument (default 'encrypt', as
 *      candidate1).  A weaker answer than the minimum is refused, never accepted.
 *  D4  exchange(requestBytes) is the transport-neutral call; deliver() is kept and
 *      runs through it.
 *  D5  The reply carries the session's protection evidence line (dev36) for receipts.
 *  D6  (10 Dec) Deadlines run on ChatGPT's monotonic clock (QueueXtpMonotonicClock), not the wall clock.
 *
 * Collaborators are injected: a session factory with OPEN (and, optionally,
 * SERVICEEVIDENCE), a clock with NOWMS, and the Queue Fabric result class.
 * The real factory is the .XtpSession class (XTP dev38 rexx/XtpSession.cls); this
 * package does not require it, so test doubles run without libxtp.
 */
::class QueueXtpSessionArtifact public
::attribute payload get
::attribute service get
::attribute peer get
::attribute protection get
::attribute keyId get
::attribute evidence get
::attribute elapsedMs get
::method init
  expose payload service peer protection keyId evidence elapsedMs
  use strict arg payload, service, peer, protection, keyId, evidence = '', elapsedMs = 0

/* Milliseconds since this class was loaded, from the monotonic clock: ChatGPT's QueueXtpMonotonicClock
 * (clock_gettime CLOCK_MONOTONIC through the Foreign Runtime; queue-fabric review c3b00b7, 10 Dec 2026).  A step of
 * the wall clock cannot move a deadline.  No wall-clock fallback: without the Foreign Runtime this raises.
 * Class methods are guarded, so threads share the one native timespec safely. */
::class QueueXtpClock public
/* The native clock is bound on the first reading, not when this package is loaded: a program that only
   builds or opens frames never loads the Foreign Runtime binding (G6 D6b, 10 Dec 2026, after a segfault while
   loading the transport classes on the Autobuild host).  A binding that fails raises at the first deadline. */
::method init class
  expose source origin
  source = .nil; origin = 0
::method elapsedMs class
  expose source origin
  numeric digits 30
  if source == .nil then do
    here = filespec('location', .context~package~name)
    source = .QueueXtpMonotonicClock~new(here || 'monotonic-linux-x86_64.bridge.json')
    origin = source~monotonicNanos
  end
  return (source~monotonicNanos - origin) % 1000000
::method nowMs
  return .QueueXtpClock~elapsedMs

::class QueueXtpSessionWire public
::constant MAX_REPLY_LIMIT 8388608
::attribute routePeer get
::attribute serviceName get
::attribute minimumProtection get
::attribute transactionMs get

::method init
  expose sessionFactory requestCodec resultClass routePeer serviceName openTimeout transactionMs maxResponse minimumProtection clock routeDestination
  use strict arg factory, codec, resultType, peer, service, openMs = 3000, transactionMs = 18000, maxReply = 1048576, minimum = 'encrypt', clockSource = .nil
  if factory == .nil then raise syntax 88.900 array('XTP session factory required (the .XtpSession class)')
  if \factory~hasMethod('OPEN') then raise syntax 88.900 array('XTP session factory missing OPEN')
  if codec \== .nil then if \codec~hasMethod('ENCODEDELIVERY') then raise syntax 88.900 array('Queue codec missing ENCODEDELIVERY')
  if resultType == .nil then raise syntax 88.900 array('Queue result class required')
  if \resultType~hasMethod('SUCCESS') | \resultType~hasMethod('FAILURE') then raise syntax 88.900 array('Queue result class required')
  if peer~string~strip = '' | service~string~strip = '' then raise syntax 88.900 array('Service peer and name required')
  if \datatype(openMs, 'W') | \datatype(transactionMs, 'W') then raise syntax 88.900 array('Bounded timeouts required')
  if openMs < 1 | transactionMs < 1 then raise syntax 88.900 array('Bounded timeouts required')
  if \datatype(maxReply, 'W') then raise syntax 88.900 array('Invalid response bound')
  if maxReply < 1 | maxReply > self~MAX_REPLY_LIMIT then raise syntax 88.900 array('Invalid response bound')
  minimum = minimum~string~lower
  if wordpos(minimum, 'none authenticate encrypt') = 0 then raise syntax 88.900 array('Minimum protection must be none, authenticate or encrypt')
  if clockSource == .nil then clockSource = .QueueXtpClock~new
  sessionFactory = factory; requestCodec = codec; resultClass = resultType
  routePeer = peer~string~strip; serviceName = service~string~strip
  openTimeout = openMs; maxResponse = maxReply; minimumProtection = minimum; clock = clockSource
  routeDestination = .nil

/* The route's destination address, from libxtp's route table (dev36 route evidence).
 * Read once; a factory without SERVICEEVIDENCE (a test double) must answer PEER = route name. */
::method destination private
  expose sessionFactory routePeer serviceName routeDestination
  if routeDestination \== .nil then return routeDestination
  if \sessionFactory~hasMethod('SERVICEEVIDENCE') then do
    routeDestination = routePeer~lower
    return routeDestination
  end
  ev = sessionFactory~serviceEvidence(routePeer, serviceName)
  d = ev['DESTINATION']
  if d == .nil then raise syntax 88.900 array('XTP route evidence has no destination for' routePeer)
  routeDestination = d~string~lower
  return routeDestination

::method rank private
  use strict arg p
  return wordpos(p~string~lower, 'none authenticate encrypt')

/* One exchange: requestBytes out as one message, one message back, all inside one
 * absolute deadline.  Success value: a QueueXtpSessionArtifact (unverified bytes). */
::method exchange
  expose sessionFactory resultClass routePeer serviceName openTimeout transactionMs maxResponse minimumProtection clock
  use strict arg requestBytes
  request = requestBytes~string
  if request~length = 0 | request~length > self~MAX_REPLY_LIMIT then return resultClass~failure('INVALID_QUEUE_REQUEST_SIZE', request~length)
  started = clock~nowMs
  deadline = started + transactionMs
  session = .nil
  signal on syntax name failed
  expected = self~destination
  left = deadline - clock~nowMs
  if left < 1 then return resultClass~failure('XTP_DEADLINE_EXCEEDED', 'before open')
  session = sessionFactory~open(routePeer, serviceName, min(openTimeout, left), minimumProtection)
  if session == .nil then return resultClass~failure('XTP_SESSION_UNAVAILABLE')
  meta = session~info
  if meta == .nil then return self~abandon(session, 'XTP_SESSION_UNVERIFIED', 'metadata absent')
  protect = meta['PROTECTION']; actualService = meta['SERVICE']; actualPeer = meta['PEER']; keyId = meta['KEYID']
  if protect == .nil | actualService == .nil | actualPeer == .nil | keyId == .nil then return self~abandon(session, 'XTP_SESSION_UNVERIFIED', 'incomplete metadata')
  if actualService~string \== serviceName then return self~abandon(session, 'XTP_SESSION_IDENTITY_MISMATCH', 'service' actualService)
  if actualPeer~string~lower \== expected then return self~abandon(session, 'XTP_SESSION_IDENTITY_MISMATCH', 'peer' actualPeer 'route' expected)
  if self~rank(protect) < self~rank(minimumProtection) then return self~abandon(session, 'XTP_SESSION_PROTECTION_TOO_WEAK', protect)
  if minimumProtection \== 'none' then if keyId~string~strip = '' | keyId = '-' then return self~abandon(session, 'XTP_SESSION_UNVERIFIED', 'no key id')
  evidenceLine = ''
  if session~hasMethod('EVIDENCE') then evidenceLine = session~evidence['LINE']
  left = deadline - clock~nowMs
  if left < 1 then return self~abandon(session, 'XTP_DEADLINE_EXCEEDED', 'before write')
  written = session~write(request, .true, left)
  if \datatype(written, 'W') then return self~abandon(session, 'XTP_WRITE_UNCERTAIN')
  if written \= request~length then return self~abandon(session, 'XTP_WRITE_UNCERTAIN')
  reply = ''
  do forever
    left = deadline - clock~nowMs
    if left < 1 then return self~abandon(session, 'XTP_DEADLINE_EXCEEDED', 'reply' reply~length 'bytes after' transactionMs 'ms')
    requested = min(65536, maxResponse - reply~length + 1)
    part = session~read(requested, left)
    if part == .nil then return self~abandon(session, 'XTP_RESPONSE_UNCERTAIN', 'missing part')
    marker = session~lastFlag
    reply = reply || part~string
    if reply~length > maxResponse then return self~abandon(session, 'XTP_RESPONSE_TOO_LARGE', reply~length)
    if marker = 'EOM' then leave
    if marker = 'TIMEOUT' then do
      if clock~nowMs >= deadline then return self~abandon(session, 'XTP_DEADLINE_EXCEEDED', 'reply' reply~length 'bytes after' transactionMs 'ms')
      return self~abandon(session, 'XTP_RESPONSE_UNCERTAIN', 'TIMEOUT')
    end
    if marker = 'END' then return self~abandon(session, 'XTP_RESPONSE_UNCERTAIN', 'END')
    if marker \= '' | part~length = 0 then return self~abandon(session, 'XTP_RESPONSE_UNCERTAIN', 'no progress')
  end
  /* the reply is complete; closing is courtesy, bounded by what is left (at least 1 ms) */
  left = max(1, min(1000, deadline - clock~nowMs))
  ignore = session~close(left)
  if reply~length = 0 then return resultClass~failure('XTP_RESPONSE_UNCERTAIN', 'empty reply')
  artifact = .QueueXtpSessionArtifact~new(reply, serviceName, routePeer, protect, keyId, evidenceLine, clock~nowMs - started)
  return resultClass~success(artifact, 'application reply not yet verified')
failed:
  signal off syntax
  detail = 'session or codec exception'
  co = condition('O')
  if co \== .nil then if co~hasIndex('MESSAGE') then detail = co['MESSAGE']
  if session \== .nil then return self~abandon(session, 'XTP_RESPONSE_UNCERTAIN', detail)
  return resultClass~failure('XTP_SESSION_UNAVAILABLE', detail)

/* Abort the session (never reuse it after a failure) and answer the failure. */
::method abandon private
  expose resultClass
  use strict arg session, code, detail = ''
  signal on syntax name abortFailed
  ignore = session~abort
  return resultClass~failure(code, detail)
abortFailed:
  return resultClass~failure(code, detail '(abort failed)')

/* candidate1's Queue Fabric entry point, kept: encode, then exchange. */
::method deliver
  expose requestCodec resultClass
  use strict arg remoteManager, remoteChannel, envelope, principal
  if requestCodec == .nil then return resultClass~failure('INVALID_QUEUE_REQUEST', 'no codec')
  if envelope == .nil then return resultClass~failure('INVALID_TRANSMISSION_ENVELOPE')
  if remoteManager~string~strip = '' | remoteChannel~string~strip = '' | principal~string~strip = '' then return resultClass~failure('INVALID_CHANNEL_IDENTITY')
  signal on syntax name encodeFailed
  encoded = requestCodec~encodeDelivery(remoteManager, remoteChannel, envelope, principal)
  signal off syntax
  if encoded == .nil then return resultClass~failure('INVALID_QUEUE_REQUEST')
  return self~exchange(encoded~string)
encodeFailed:
  return resultClass~failure('INVALID_QUEUE_REQUEST', 'codec exception')

::requires 'QueueXtpMonotonicClock.cls'

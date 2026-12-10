/* Queue Fabric XTP session wire candidate v0.1.
 * Deadline review: ioMs is one total exchange budget (including open);
 * openMs remains a stricter opening cap. Host MUST inject a monotonic clock.
 * XtpSession~open(peer, service, timeout, 'encrypt') and session~info,
 * session~write(data, .true, timeout), session~read(maxBytes, timeout),
 * session~lastFlag, session~close/abort.
 *
 * The packet transport reports an OPAQUE response artifact; no transport
 * ack, closed session, or AEAD receipt can become Queue Fabric delivery
 * success without QueueXtpReceiptGate's independent durable-result verifier.
 * The caller must supply a trusted Service Descriptor resolved routePeer and
 * servicePoint, an authenticated queue.transport/2 request codec, and the
 * exact QueueOperationResult class. XTP keys are provisioned by LDAP/Secret
 * Broker outside this component. Never use a clear fallback.
 */
::class QueueXtpSessionArtifact public
::attribute payload get
::attribute service get
::attribute peer get
::attribute protection get
::attribute keyId get
::method init
  expose payload service peer protection keyId
  use strict arg responseBytes, serviceName, routePeer, protectionName, keyIdentity
  payload = responseBytes
  service = serviceName
  peer = routePeer
  protection = protectionName
  keyId = keyIdentity

::class QueueXtpSessionWire public
::method init
  expose sessionFactory requestCodec resultClass routePeer serviceName openTimeout ioTimeout maxResponse clock
  use strict arg sessionClass, deliveryCodec, operationResultClass, peer, service, openMs = 3000, ioMs = 5000, maxReplyBytes = 8388608, clock = .nil
  if sessionClass == .nil | \sessionClass~hasMethod('OPEN') then raise syntax 88.900 array('XTP session factory must implement OPEN')
  if deliveryCodec == .nil | \deliveryCodec~hasMethod('ENCODEDELIVERY') then raise syntax 88.900 array('Queue application codec must implement ENCODEDELIVERY')
  if operationResultClass == .nil | \operationResultClass~hasMethod('SUCCESS') | \operationResultClass~hasMethod('FAILURE') then raise syntax 88.900 array('QueueOperationResult class must be injected')
  if peer~string~strip = '' | service~string~strip = '' then raise syntax 88.900 array('Named service peer and service are required')
  if \datatype(openMs, 'W') | openMs < 1 | \datatype(ioMs, 'W') | ioMs < 1 then raise syntax 88.900 array('Positive bounded timeouts required')
  if \datatype(maxReplyBytes, 'W') | maxReplyBytes < 1 | maxReplyBytes > 8388608 then raise syntax 88.900 array('Response size must be 1..8388608')
  if clock == .nil then raise syntax 88.900 array('Trusted monotonic clock required')
  if \clock~hasMethod('MONOTONICNANOS') then raise syntax 88.900 array('Monotonic clock interface required')
  if openMs > 600000 | ioMs > 600000 then raise syntax 88.900 array('Timeout exceeds 600000 ms')
  sessionFactory = sessionClass
  requestCodec = deliveryCodec
  resultClass = operationResultClass
  routePeer = peer~string~strip
  serviceName = service~string~strip
  openTimeout = openMs
  ioTimeout = ioMs
  maxResponse = maxReplyBytes

::method deliver
  expose sessionFactory requestCodec resultClass routePeer serviceName openTimeout ioTimeout maxResponse clock
  use strict arg remoteManager, remoteChannel, envelope, principal
  if envelope == .nil then return resultClass~failure('INVALID_TRANSMISSION_ENVELOPE')
  if remoteManager~string~strip = '' | remoteChannel~string~strip = '' | principal~string~strip = '' then return resultClass~failure('INVALID_CHANNEL_IDENTITY')
  /* A real requestCodec must preserve Queue Fabric exact source/destination
   * identities, queue.transport/2 authentication, graph codec and transferId.
   * Never encode those with ad hoc string concatenation. */
  numeric digits 30
  session = .nil
  signal on syntax name failed
  tick = clock~monotonicNanos
  if \datatype(tick, 'W') | tick < 0 then raise syntax 88.900 array('Invalid monotonic tick')
  budget = .directory~new
  budget['LAST'] = tick
  budget['DEADLINE'] = tick + ioTimeout * 1000000
  encoded = requestCodec~encodeDelivery(remoteManager, remoteChannel, envelope, principal)
  if encoded == .nil then return resultClass~failure('INVALID_QUEUE_REQUEST')
  encoded = encoded~string
  if encoded~length = 0 | encoded~length > 8388608 then return resultClass~failure('INVALID_QUEUE_REQUEST_SIZE')
  waitMs = self~remainingMillis(budget)
  if waitMs <= 0 then signal expired
  session = sessionFactory~open(routePeer, serviceName, min(openTimeout, waitMs), 'encrypt')
  if session == .nil then return resultClass~failure('XTP_SESSION_UNAVAILABLE')
  if self~remainingMillis(budget) <= 0 then signal expired
  meta = session~info
  if meta == .nil then do
    ignore = session~abort
    return resultClass~failure('XTP_SESSION_UNVERIFIED', 'missing session identity')
  end
  protect = meta['PROTECTION']
  openedService = meta['SERVICE']
  openedPeer = meta['PEER']
  keyId = meta['KEYID']
  if protect == .nil | openedService == .nil | openedPeer == .nil | keyId == .nil then do
    ignore = session~abort
    return resultClass~failure('XTP_SESSION_UNVERIFIED', 'missing protected identity')
  end
  if protect~string~lower <> 'encrypt' | openedService~string <> serviceName | openedPeer~string <> routePeer | keyId~string~strip = '' then do
    ignore = session~abort
    return resultClass~failure('XTP_SESSION_IDENTITY_MISMATCH', 'protection, service, peer or key')
  end
  waitMs = self~remainingMillis(budget)
  if waitMs <= 0 then signal expired
  written = session~write(encoded, .true, waitMs)
  if self~remainingMillis(budget) <= 0 then signal expired
  if \datatype(written, 'W') | written <> encoded~length then do
    ignore = session~abort
    return resultClass~failure('XTP_WRITE_UNCERTAIN', 'short or failed write')
  end
  reply = ''
  do forever
    remaining = maxResponse - reply~length
    if remaining < 0 then do
      ignore = session~abort
      return resultClass~failure('XTP_RESPONSE_TOO_LARGE')
    end
    requested = 65536
    if remaining < requested then requested = remaining + 1
    waitMs = self~remainingMillis(budget)
    if waitMs <= 0 then signal expired
    chunk = session~read(requested, waitMs)
    if self~remainingMillis(budget) <= 0 then signal expired
    if chunk == .nil then do
      ignore = session~abort
      return resultClass~failure('XTP_RESPONSE_UNCERTAIN', 'empty read')
    end
    reply = reply || chunk~string
    flag = session~lastFlag
    if reply~length > maxResponse then do
      ignore = session~abort
      return resultClass~failure('XTP_RESPONSE_TOO_LARGE')
    end
    if flag = 'END' | flag = 'TIMEOUT' then do
      ignore = session~abort
      return resultClass~failure('XTP_RESPONSE_UNCERTAIN', flag)
    end
    if flag = 'EOM' then leave
    if flag <> '' | chunk~length = 0 then do
      ignore = session~abort
      return resultClass~failure('XTP_RESPONSE_UNCERTAIN', 'no bounded progress')
    end
  end
  waitMs = self~remainingMillis(budget)
  if waitMs <= 0 then signal expired
  closed = session~close(min(1000, waitMs))
  session = .nil
  if self~remainingMillis(budget) <= 0 then signal expired
  if closed \== .true then return resultClass~failure('XTP_RESPONSE_UNCERTAIN', 'session close not confirmed')
  if reply~length = 0 then return resultClass~failure('XTP_RESPONSE_UNCERTAIN', 'empty application response')
  artifact = .QueueXtpSessionArtifact~new(reply, serviceName, routePeer, protect, keyId)
  return resultClass~success(artifact, 'XTP application reply is unverified')
expired:
  signal off syntax
  if session \== .nil then do
    signal on syntax name aborted
    ignore = session~abort
    signal off syntax
  end
  return resultClass~failure('XTP_RESPONSE_UNCERTAIN', 'exchange deadline expired')
failed:
  signal off syntax
  if session \== .nil then do
    signal on syntax name aborted
    ignore = session~abort
    signal off syntax
  end
  return resultClass~failure('XTP_RESPONSE_UNCERTAIN', 'session or codec exception')
aborted:
  signal off syntax
  return resultClass~failure('XTP_RESPONSE_UNCERTAIN', 'session exception with abort failure')

/* Never extend a deadline. Millisecond floor prevents passing a rounded-up
 * wait to native XTP. A failed/regressed clock cannot grant a fresh budget. */
::method remainingMillis private
  expose clock
  use strict arg budget
  numeric digits 30
  tick = clock~monotonicNanos
  if \datatype(tick, 'W') | tick < budget['LAST'] then raise syntax 88.900 array('Monotonic clock invalid or regressed')
  budget['LAST'] = tick
  leftNanos = budget['DEADLINE'] - tick
  if leftNanos < 1000000 then return 0
  return leftNanos % 1000000

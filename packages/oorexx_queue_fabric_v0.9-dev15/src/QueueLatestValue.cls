/* Architecture: Tom Dyer. Implementation: ChatGPT.
 * Bounded renewable observation state. No durable queue operations.
 * Internal primitive: caller must authenticate/authorise publisher and zone,
 * supply a monotonic microsecond clock and a transport-fenced incarnation.
 * Payload is an immutable String; one precommissioned slot per publisher.
 */
::class QueueLatestValue public
::method init
  expose slots clock maxSlots maxBytes maxTtl
  use strict arg clock, maxSlots, maxBytes, maxTtl
  if \maxSlots~datatype('W') | \maxBytes~datatype('W') | \maxTtl~datatype('W') then raise syntax 93.900 array('Invalid limits')
  if maxSlots < 1 | maxBytes < 1 | maxTtl < 1 then raise syntax 93.900 array('Invalid limits')
  slots = .table~new

::method commission
  expose slots maxSlots
  use strict arg publisher, incarnation
  if \publisher~isA(.String) | \incarnation~isA(.String) then return 'INVALID'
  if publisher~length = 0 | publisher~length > 256 | incarnation~length = 0 | incarnation~length > 256 then return 'INVALID'
  if slots~hasIndex(publisher) then return 'EXISTS'
  if slots~items >= maxSlots then return 'CAPACITY'
  slots[publisher] = .QueueLatestValueSlot~new(incarnation)
  return 'OK'

::method replaceIncarnation
  expose slots
  use strict arg publisher, previous, incarnation
  if \slots~hasIndex(publisher) then return 'UNKNOWN'
  if \incarnation~isA(.String) then return 'INVALID'
  if incarnation~length = 0 | incarnation~length > 256 then return 'INVALID'
  if slots[publisher]~incarnation \== previous | incarnation == previous then return 'FENCE'
  /* Only a trusted commissioning authority may call this method. */
  slots[publisher] = .QueueLatestValueSlot~new(incarnation)
  return 'OK'

::method observe
  expose slots clock maxBytes maxTtl
  use strict arg publisher, incarnation, sequence, ttl, payload
  numeric digits 30
  if \slots~hasIndex(publisher) then return 'UNKNOWN'
  if \payload~isA(.String) then return 'INVALID'
  if payload~length > maxBytes then return 'CAPACITY'
  if \sequence~datatype('W') | \ttl~datatype('W') then return 'INVALID'
  if sequence < 0 | sequence > 999999999999999999 | ttl < 1 | ttl > maxTtl then return 'INVALID'
  return slots[publisher]~observe(incarnation, sequence, clock~nowTick + ttl, payload)

::method read
  expose slots clock
  use strict arg publisher
  if \slots~hasIndex(publisher) then return .nil
  return slots[publisher]~read(clock~nowTick)

::method count
  expose slots
  return slots~items

::class QueueLatestValueSlot
::attribute incarnation get
::method init
  expose incarnation sequence expiry payload
  use strict arg incarnation
  sequence = -1
  expiry = 0
  payload = .nil

::method observe
  expose incarnation sequence expiry payload
  use strict arg incoming, revision, deadline, value
  numeric digits 30
  if incoming \== incarnation then return 'FENCE'
  if revision <= sequence then return 'STALE'
  sequence = revision
  expiry = deadline
  payload = value
  return 'OK'

::method read
  expose expiry payload
  use strict arg now
  numeric digits 30
  if now >= expiry then payload = .nil
  return payload

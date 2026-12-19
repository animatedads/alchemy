/* Transport-neutral bounded DNS-over-TCP framing. The adapter MUST use a
   monotonic clock and enforce absolute deadlines on BOTH read and write.
   The caller owns admission and closing the accepted connection. */
::class DnsBoundedTcpSession public
::method init
  expose frameMs lifeMs maxQueries
  use strict arg frameMs=1000, lifeMs=10000, maxQueries=128
  do v over .array~of(frameMs,lifeMs,maxQueries)
    if \datatype(v,"W") then raise syntax 88.900 array("TCP limit must be an integer")
    if v < 1 | v > 600000 then raise syntax 88.900 array("TCP limit out of range")
  end

::method serve
  expose frameMs lifeMs maxQueries
  use strict arg peer,answerSource
  numeric digits 20
  expires = peer~nowMs + lifeMs
  completed = 0
  do while completed < maxQueries
    now = peer~nowMs
    if now >= expires then return .array~of("LIFETIME",completed)
    deadline = min(expires,now+frameMs)
    prefix = self~readExact(peer,2,deadline)
    if prefix == .nil then return .array~of("READ-END",completed)
    n = c2d(prefix)
    if n < 12 then return .array~of("INVALID",completed)
    packet = self~readExact(peer,n,deadline)
    if packet == .nil then return .array~of("READ-END",completed)
    /* ActiveView pins the current immutable snapshot for each individual
       answer. A persistent connection must not pin an old generation. */
    response = answerSource~answer(packet,.true)
    if response == .nil then return .array~of("NO-ANSWER",completed)
    if length(response) > 65535 then return .array~of("INVALID",completed)
    if peer~nowMs >= deadline then return .array~of("DEADLINE",completed)
    if \peer~writeBefore(d2c(length(response),2)||response,deadline) then return .array~of("WRITE-END",completed)
    if peer~nowMs >= deadline then return .array~of("DEADLINE",completed)
    completed += 1
  end
  return .array~of("QUERY-LIMIT",completed)

::method readExact private
  use strict arg peer,n,deadline
  numeric digits 20
  result = ""
  do while length(result) < n
    if peer~nowMs >= deadline then return .nil
    remaining = n-length(result)
    chunk = peer~readBefore(remaining,deadline)
    if chunk == .nil then return .nil
    if length(chunk) < 1 | length(chunk) > remaining then return .nil
    if peer~nowMs >= deadline then return .nil
    result ||= chunk
  end
  return result

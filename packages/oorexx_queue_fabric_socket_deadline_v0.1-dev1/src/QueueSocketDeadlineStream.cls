/* Architecture Tom Dyer. Implementation ChatGPT.
 * Socket message adapter with one injected monotonic session deadline.
 * Connected socket ownership transfers only after successful construction.
 * No wall-clock fallback. This adapter is not an authentication boundary. */
::class QueueSocketDeadlineStream public
::attribute description get
::method init
  expose sock clock deadline description closed lastNow
  use strict arg sock, clock, budgetMs
  numeric digits 30
  if \datatype(budgetMs,'W') | budgetMs < 1 then raise syntax 88.900 array('Invalid socket session budget')
  if \sock~isA(.Socket) then raise syntax 88.900 array('Connected Socket required')
  if \clock~hasMethod('MONOTONICNANOS') then raise syntax 88.900 array('Monotonic clock required')
  now = clock~monotonicNanos
  if \datatype(now,'W') | now < 0 then raise syntax 88.900 array('Invalid monotonic time')
  lastNow = now
  deadline = now + budgetMs * 1000000
  if sock~ioctl('FIONBIO',1) == .nil then raise syntax 88.900 array('Nonblocking socket unavailable')
  description = 'READY:'
  closed = .false
::method remaining private
  expose clock deadline description closed lastNow
  numeric digits 30
  if closed | description \== 'READY:' then return 0
  signal on syntax name badClock
  now = clock~monotonicNanos
  if \datatype(now,'W') then signal badClock
  if now < lastNow then signal badClock
  lastNow = now
  return max(0,deadline-now)/1000000000
badClock:
  description = 'MONOTONIC_CLOCK_FAILED'
  return 0
::method ready private
  expose sock description closed
  use strict arg reading
  numeric digits 30
  if closed | description \== 'READY:' then return .false
  do forever
    left = self~remaining
    if left <= 0 then do
      if description \== 'MONOTONIC_CLOCK_FAILED' then description = 'SESSION_DEADLINE'
      return .false
    end
    reads = .array~new; writes = .array~new; excepts = .array~of(sock)
    if reading then reads~append(sock)
    else writes~append(sock)
    selected = sock~select(reads,writes,excepts,left)
    if selected == .nil then do
      if sock~errno == 'EINTR' then iterate
      description = 'SOCKET_SELECT_FAILED:' || sock~errno
      return .false
    end
    if selected = 0 then iterate
    if excepts~items > 0 then do
      description = 'SOCKET_EXCEPTION'
      return .false
    end
    /* Readiness is not a reservation. Recheck the absolute budget. */
    if self~remaining <= 0 then iterate
    if reading & reads~items > 0 then return .true
    if \reading & writes~items > 0 then return .true
  end
::method charIn
  expose sock description
  use strict arg start = 0, count = 1
  if \datatype(count,'W') | count < 0 then raise syntax 88.900 array('Invalid read count')
  out = .mutablebuffer~new
  do while out~length < count
    if \self~ready(.true) then raise notready array('Socket') return (out~string)
    chunk = sock~recv(min(65536,count-out~length))
    if chunk == .nil then do
      if wordpos(sock~errno,'EAGAIN EWOULDBLOCK EINTR') > 0 then iterate
      description = 'SOCKET_READ_FAILED:' || sock~errno
      raise notready array('Socket') return (out~string)
    end
    if chunk == '' then do
      description = 'SOCKET_EOF'
      raise notready array('Socket') return (out~string)
    end
    out~append(chunk)
  end
  if self~remaining <= 0 then do
    if description \== 'MONOTONIC_CLOCK_FAILED' then description = 'SESSION_DEADLINE'
    raise notready array('Socket') return (out~string)
  end
  return out~string
::method charOut
  expose sock description
  use strict arg bytes = '', start = 0
  offset = 1
  do while offset <= bytes~length
    if \self~ready(.false) then raise notready array('Socket') return (bytes~length-offset+1)
    wrote = sock~send(bytes~substr(offset,min(65536,bytes~length-offset+1)))
    if wrote = -1 then do
      if wordpos(sock~errno,'EAGAIN EWOULDBLOCK EINTR') > 0 then iterate
      description = 'SOCKET_WRITE_FAILED:' || sock~errno
      raise notready array('Socket') return (bytes~length-offset+1)
    end
    if wrote = 0 then do
      description = 'SOCKET_WRITE_NO_PROGRESS'
      raise notready array('Socket') return (bytes~length-offset+1)
    end
    offset += wrote
  end
  if self~remaining <= 0 then do
    if description \== 'MONOTONIC_CLOCK_FAILED' then description = 'SESSION_DEADLINE'
    raise notready array('Socket') return 0
  end
  return 0
::method close
  expose sock closed
  if closed then return .true
  closed = .true
  description = 'CLOSED'
  return sock~close = 0
::requires 'socket.cls'

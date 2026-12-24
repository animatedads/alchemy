/* Architecture Tom Dyer. Native binding: ChatGPT.
 * Thin, ABI-qualified Foreign Runtime binding of the existing POSIX clock.
 * Linux x86-64 only; other profiles must be qualified explicitly.
 * No wall clock, fallback, shell or process. Host supplies bridge path. */
::class QueueXtpMonotonicClock public
::method init
  expose library clockId stamp
  use strict arg bridgePath
  library = .foreign~load(bridgePath)
  clockId = library~constant('CLOCK_MONOTONIC')~value
  stamp = library~struct('timespec')
::method monotonicNanos
  expose library clockId stamp
  numeric digits 30
  if stamp == .nil then raise syntax 88.900 array('Clock closed')
  if library~clock_gettime(clockId, stamp) <> 0 then raise syntax 88.900 array('Monotonic clock unavailable')
  seconds = stamp~get('tv_sec')
  nanos = stamp~get('tv_nsec')
  if seconds < 0 | nanos < 0 | nanos >= 1000000000 then raise syntax 88.900 array('Invalid native monotonic clock')
  return seconds * 1000000000 + nanos
::method close
  expose stamp
  if stamp \== .nil then do
    stamp~close
    stamp = .nil
  end
  return .true
::requires 'foreign.cls'

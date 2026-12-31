/* OcClock.cls -- the real clock, for a host that wants a program to have it. The interpreter has none:
 *  it is given one before the run,  e~clock = .OcHostClock~new , or it makes the time up.
 *  Any object will do that has now (seconds since 1970, UTC) and wait(seconds).
 *  Architecture: Tom Dyer (the host asks for the clock before the run).  Code: Claude (Opus 5.6), 2026-12-29. */
::options digits 30
::class OcHostClock public
::constant module_version "0.33"
::constant module_lastChanged "2026-12-29"
::method now unguarded
  return (.DateTime~new~toUTCTime~fullDate - .DateTime~new(1970, 1, 1)~fullDate) / 1000000
::method wait unguarded
  use strict arg seconds
  till = self~now + seconds; sem = .EventSemaphore~new      /* a semaphore may come back a little early */
  do forever; left = till - self~now; if left <= 0 then return; sem~wait(max(0.001, min(left, 3600))); end

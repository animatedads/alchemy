/* Clock.cls -- times one kind of call many times and says the mean and the slowest, in milliseconds. The clock is .DateTime: time("E") counts
 *  for one routine only, so it cannot span two methods. A call that is not answered with 200 raises an error, so that the program ends with a
 *  status other than 0 ("exit" inside a method only leaves the method).
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31; the stop on a failed call and Calls: Claude (Sonnet 5.6), 2026-12-31. */
::class Clock public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-31"
::method init
  expose t0 sum worst n label bytes
  use strict arg label
  sum = 0; worst = 0; n = 0; bytes = 0
::method start
  expose t0
  t0 = .DateTime~new
::method stop
  expose t0 sum worst n bytes label
  use strict arg ok, size = 0
  d = (.DateTime~new - t0)~totalSeconds; n = n + 1
  if \ok then do
    say "FAIL a call was not answered with 200:" label
    raise syntax 93.900 array("a call was not answered with 200")
  end
  if n <= 3 then return                                   /* the first three warm up */
  sum = sum + d; worst = max(worst, d); bytes = max(bytes, size)
::method worst
  expose worst
  return worst
::method say
  expose sum worst n label bytes
  say "TIME" label~left(34) "mean" format(sum * 1000 / (n - 3), 5, 2) "ms  slowest" format(worst * 1000, 5, 2) "ms  calls" (n - 3)~right(4) " answer" bytes "bytes"

::class Calls public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-31"
/* how many calls are measured: TIMING_CALLS when it is a whole number above 0, else the program's own figure */
::method of class
  use strict arg usual
  v = value("TIMING_CALLS", , "ENVIRONMENT")
  if v \== "" then if v~datatype("W") then if v > 0 then return v
  return usual

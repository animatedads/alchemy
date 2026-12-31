/* Clock.cls -- (the clock is .DateTime: time("E") counts for one routine only, so it cannot span two methods)
   times one kind of call many times and says the mean and the slowest, in milliseconds.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. */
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
  expose t0 sum worst n bytes
  use strict arg ok, size = 0
  d = (.DateTime~new - t0)~totalSeconds; n = n + 1; if n <= 3 then return   /* the first three warm up */
  sum = sum + d; worst = max(worst, d); bytes = max(bytes, size)
  if \ok then do; say "FAIL a call was not answered with 200"; exit 1; end
::method say
  expose sum worst n label bytes
  say "TIME" label~left(34) "mean" format(sum * 1000 / (n - 3), 5, 2) "ms  slowest" format(worst * 1000, 5, 2) "ms  calls" (n - 3)~right(4) " answer" bytes "bytes"

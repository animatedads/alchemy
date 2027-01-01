/* Tally.cls -- counts checks; every check prints a line, so a run is never a black box. Code: Claude (Opus 5.6), 1 January 2027. */
::class Tally public
::method init; expose good bad; good = 0; bad = 0
::method ok
  expose good bad
  use strict arg name, yes, saw = ""
  if yes then do; good = good + 1; say "PASS" good + bad name; end
  else do; bad = bad + 1; say "FAIL" good + bad name "-- saw:" saw; end
::method is; use strict arg name, got, want; self~ok(name, got == want, got)
::method done
  expose good bad
  say good "PASS," bad "FAIL"
  return (bad > 0)

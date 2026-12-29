/* AdTest.cls - counts and prints checks.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
::class AdTest public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-28"
::method init
  expose title good bad
  use strict arg title
  good = 0; bad = 0
::method is
  expose good bad
  use strict arg got, want, what
  if got == want then do; good = good + 1; return; end
  bad = bad + 1
  say "FAIL" what || "0a"x || "     got  ["got"]" || "0a"x || "     want ["want"]"
::method has
  use strict arg text, part, what
  if text~caselessPos(part) > 0 then self~is(1, 1, what)
  else self~is(text, "..." part "...", what)
::method finish
  expose title good bad
  if bad = 0 then say "PASS" title || ":" good "checks"
  else say "FAIL" title || ":" bad "of" good + bad "checks"
  return bad > 0

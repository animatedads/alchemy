/* check.cls -- counts what passed.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0. */
::class Checks public
::attribute passed get
::attribute failed get
::method init
  expose passed failed title
  use strict arg title
  passed = 0; failed = 0
::method is
  expose passed failed
  use strict arg what, got, wanted
  if got == wanted then passed = passed + 1
  else do
    failed = failed + 1
    say "FAIL" what": got <"got"> wanted <"wanted">"
  end
::method true
  use strict arg what, flag
  self~is(what, flag, .true)
::method end
  expose passed failed title
  say title passed "passed," failed "failed"
  return failed

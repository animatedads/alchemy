/* check.cls -- counts what passed.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0. */
::class Check public
::method init
  expose title passed failed
  use strict arg title
  passed = 0; failed = 0
::method is
  expose passed failed
  use strict arg got, wanted, what
  if got == wanted then passed = passed + 1
  else do
    failed = failed + 1
    say "FAIL" what || ": got <"got"> wanted <"wanted">"
  end
::method that
  use strict arg flag, what
  self~is(flag, .true, what)
::method fails                           -- the message has to raise a SYNTAX condition
  use strict arg object, message, arguments, what
  self~that(raises(object, message, arguments), what)
::method end
  expose title passed failed
  say title || ":" passed "passed," failed "failed"
  return failed
::routine raises
  use strict arg object, message, arguments
  signal on syntax
  object~sendWith(message, arguments)
  return .false
syntax:
  return .true

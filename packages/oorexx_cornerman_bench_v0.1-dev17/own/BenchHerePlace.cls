/* BenchHerePlace.cls - a place in the bench's own process.  For your own programs on your own computer, and for tests.  A customer's program never runs there.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026. */
::requires "BenchQueue.cls"

::class BenchHerePlace public subclass BenchPlace    /* the same guest text, run in this process: for tests */
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-24"
::method init
  expose loaded
  use strict arg name="here",zone="TEST"
  self~init:super(name,zone,.false)
  loaded=.directory~new
::method carry
  expose loaded
  use strict arg engine,request,seconds
  signal on syntax name failed
  if loaded[engine~id]==.nil then loaded[engine~id]=.Package~new("bench-"engine~id,engine~guestText~makearray("0a"x))
  return .array~of("OK",loaded[engine~id]~findRoutine(engine~entry)~call(request,"here",1))
  failed:
  co=condition("O")
  return .array~of("FAILED",co~code co~message)

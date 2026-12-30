/* GridLpar.cls -- the grid emulator as a resident service (rexxos_grid_emulator v0.1-dev14).
   Architecture: Tom Dyer ("lpar on an ldar", 11 Dec 2026).  Written by Claude (Opus 5.5), grid chat.

   A request is "STEP n command": run the inner grid n more turns, apply the command there, answer with the turn,
   the inner log digest and the command's answer.  The service's whole state is the journal of inputs it has
   applied ("INPUT <turn> lpar <command>" lines; a STEP with no command is journalled as HOLD, because the turn the
   inner grid is held at is state too).  Nothing here knows about failover: the platform journals the
   state to the backup; a backup that becomes live finds no inner grid running, starts one from the journal, and
   the inner grid is back at the same turn with the same digest.  effects NONE: the inner grid is this service's
   own state, not the outside world.  The inner grid's process is platform work, granted: GridLparHost.cls. */
::class GridLpar public
::method init
  expose journal host
  journal=""; host=.nil
::attribute state get
  expose journal
  return journal
::attribute state set
  expose journal host
  use strict arg journal
  host=.nil                          /* a restored state is rebuilt by the next request, never patched into a live grid */
::method effects
  use strict arg request
  return "NONE"
::method handle
  expose journal host
  use strict arg request, world
  if request~word(1)~upper\=="STEP" then return "ERR a request is STEP n command"
  if host==.nil then do; host=.GridLparHost~new("lpar_inner.scn", 7); host~start(journal); end
  a=host~step(request)
  parse var a "dispatch=" k .
  cmd=request~subword(3); if cmd=="" then cmd="HOLD"     /* the turn it holds at is state too */
  if a~left(9)=="dispatch=" & datatype(k, "W") then journal=journal"INPUT" k "lpar" cmd"0a"x
  return a
::requires "GridLparHost.cls"

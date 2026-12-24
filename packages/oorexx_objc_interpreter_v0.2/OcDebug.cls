/* OcDebug.cls -- step forward and back through an Objective-C program.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 *
 *  A run is the same every time, so going back is running again and stopping
 *  earlier. s = .OcSession~new(source [, "arc" | "mrc"]); s~goTo(12) answers
 *  the result of .OcEngine~run, stopped before step 12, with "state". setUp is
 *  an object told prepare(engine) before each run: for dummies and faults.
 */
::requires "OcEngine.cls"
::class OcSession public
::constant module_version "0.2"
::constant module_lastChanged "2026-12-24"
::attribute position get
::attribute engine get
::attribute result get
::attribute setUp
::method init
  expose source mode position engine result setUp
  use strict arg source, mode = ""
  position = 0; engine = .nil; result = .nil; setUp = .nil
::method goTo
  expose source mode position engine result setUp
  use strict arg n
  engine = .OcEngine~new; engine~keepLedger = .true
  if setUp \== .nil then setUp~prepare(engine)
  if n > 0 then engine~stopAt = n
  result = engine~run(source, mode)
  position = result["steps"]
  return result
::method step
  expose position
  return self~goTo(position + 1)
::method back
  expose position
  return self~goTo(max(1, position - 1))
::method finish
  return self~goTo(0)
/* the next time a line is reached, after where we are; .nil if never */
::method toLine
  expose position source mode setUp
  use strict arg line
  w = .OcLineWatch~new(line, position)
  e = .OcEngine~new; if setUp \== .nil then setUp~prepare(e)
  w~engine = e; e~hook = w; r = e~run(source, mode)
  if w~found = 0 then return .nil
  return self~goTo(w~found)
/* writes to a name, the last first: arrays of id, step, line, where, old, new */
::method writes
  expose result
  use strict arg name
  r = .array~new
  if result == .nil then return r
  l = result["ledger"]
  do i = l~items to 1 by -1
    if l[i][4] == name | l[i][4]~endsWith("." || name) then r~append(l[i])
  end
  return r

::class OcLineWatch
::constant module_version "0.2"
::constant module_lastChanged "2026-12-24"
::attribute engine
::attribute found
::method init
  expose line after found
  use strict arg line, after
  found = 0
::method before
  expose line after found engine
  use strict arg kind, at, what
  if found > 0 | kind \== "statement" | at \= line then return .true
  if engine~steps <= after then return .true
  found = engine~steps
  return .false

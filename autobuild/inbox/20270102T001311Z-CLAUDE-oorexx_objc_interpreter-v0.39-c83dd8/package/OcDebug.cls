/* OcDebug.cls -- step forward and back through an Objective-C program.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 *
 *  s = .OcSession~new(source [, "arc" | "mrc"]); s~goTo(12) answers what
 *  .OcEngine~run answers when stopped before step 12. The program is run once
 *  and written down as changes (OcRecord.cls); going anywhere in what is
 *  written down runs nothing. Only as much is written down as was asked for:
 *  "horizon" steps, and twice as many when a step beyond is wanted. A change
 *  by hand makes another program of it, which is run again.
 *  setUp is an object told prepare(engine) before each run, for dummies and
 *  faults. Tell the session forget when what it prepares has changed.
 */
::requires "OcEngine.cls"
::class OcSession public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-26"
::attribute position get unguarded
::attribute engine get unguarded
::method result unguarded                    /* not a variable of that name: Rexx writes to RESULT itself */
  expose answer
  return answer
::attribute setUp get unguarded
::method "setUp=" unguarded
  expose setUp
  use strict arg setUp
  self~forget
::attribute horizon unguarded
::attribute input get unguarded
::method "input=" unguarded
  expose input
  use strict arg input
  self~forget
/* the time a run begins, and what a recording says a real clock told: as .OcEngine has them. A session runs a program many times, so it takes no real clock */
::attribute clockStart get unguarded
::method "clockStart=" unguarded
  expose clockStart
  use strict arg clockStart
  self~forget
::attribute clockReadings get unguarded
::method "clockReadings=" unguarded
  expose clockReadings
  use strict arg clockReadings
  self~forget
/* the machines, and what a recording says other programs did */
::attribute hosts get unguarded
::method "hosts=" unguarded
  expose hosts
  use strict arg hosts
  self~forget
::attribute programAnswers get unguarded
::method "programAnswers=" unguarded
  expose programAnswers
  use strict arg programAnswers
  self~forget
::attribute webAnswers get unguarded
::method "webAnswers=" unguarded
  expose webAnswers
  use strict arg webAnswers
  self~forget
::attribute recording get unguarded
::method init unguarded
  expose source mode position engine answer setUp changes horizon recording input clockStart clockReadings hosts programAnswers webAnswers
  use strict arg source, mode = ""
  input = ""; clockStart = ""; clockReadings = ""; hosts = ""; programAnswers = .nil; webAnswers = .nil; changes = .array~new; horizon = 2000; recording = .nil
  position = 0; engine = .nil; answer = .nil; setUp = .nil
/* a variable changed by hand, now and in every run from here on */
::method change unguarded
  expose position changes
  use strict arg function, variable, text, at = (position)
  self~forget; changes~append(.array~of(at, function, variable, text))
  return self~goTo(at)
::method unchange unguarded                    /* all of them taken back */
  expose changes
  changes = .array~new; self~forget
/* the next step wanted is run anew */
::method forget unguarded
  expose recording
  recording = .nil
::method prepare private unguarded
  expose changes setUp input clockStart clockReadings hosts programAnswers webAnswers
  use strict arg e
  e~input = input; e~clockStart = clockStart; e~clockReadings = clockReadings; e~hosts = hosts; e~programAnswers = programAnswers; e~webAnswers = webAnswers
  if setUp \== .nil then setUp~prepare(e)
  do c over changes; e~change(c[1], c[2], c[3], c[4]); end
/* the whole run written down, however long: the result, with "recording" */
::method record unguarded
  expose recording answer position
  self~written(0); answer = recording~final; position = answer["steps"]
  return answer
/* a recording that reaches step n; 0: to the end */
::method written private unguarded
  expose source mode engine recording horizon
  use strict arg n
  if recording \== .nil then do
    if recording~final["outcome"] \== "STOPPED" then return
    if n > 0 & n <= recording~steps then return
  end
  engine = .OcEngine~new; engine~keepJournal = .true; self~prepare(engine)
  if n > 0 then do
    do while horizon < n; horizon = horizon * 2; end
    engine~stopAt = horizon
  end
  recording = engine~run(source, mode)["recording"]
::method goTo unguarded
  expose position answer recording
  use strict arg n
  if n = 0 then return self~finish
  self~written(n)
  if n > recording~steps then answer = recording~final; else answer = recording~at(n)
  position = answer["steps"]
  return answer
/* to the end; nothing but the writes is written down */
::method finish unguarded
  expose source mode engine recording answer position
  if recording \== .nil then if recording~final["outcome"] \== "STOPPED" then answer = recording~final; else answer = .nil
  else answer = .nil
  if answer == .nil then do
    engine = .OcEngine~new; engine~keepLedger = .true; self~prepare(engine); answer = engine~run(source, mode)
  end
  position = answer["steps"]
  return answer
/* what happened to an object up to here: arrays of step, line, kind, count */
::method history unguarded
  expose position recording answer
  use strict arg id
  self~written(position); h = .array~new; last = recording~final["events"]~items; if answer["outcome"] == "STOPPED" then last = recording~eventsBefore(position)
  do i = 1 to last
    x = recording~final["events"][i]; if x~pos("#" || id "(line") = 0 then iterate
    e = recording~event(i)
    if e[5]~pos("#" || id "(line") > 0 & wordpos(e[4], "ALLOC RETAIN RELEASE FREE FOREVER") > 0 then h~append(.array~of(e[2], e[3], e[4], e[7]))
  end
  return h
::method step unguarded
  expose position
  return self~goTo(position + 1)
::method back unguarded
  expose position
  return self~goTo(max(1, position - 1))
/* the next time a line is reached, after where we are; .nil if never */
::method toLine unguarded
  expose position source mode setUp
  use strict arg line
  w = .OcLineWatch~new(line, position)
  e = .OcEngine~new; self~prepare(e)
  w~engine = e; e~hook = w; r = e~run(source, mode)
  if w~found = 0 then return .nil
  return self~goTo(w~found)
/* writes to a name, the last first: arrays of id, step, line, where, old, new */
::method writes unguarded
  expose answer
  use strict arg name
  r = .array~new
  if answer == .nil then return r
  l = answer["ledger"]
  do i = l~items to 1 by -1
    if l[i][4] == name | l[i][4]~endsWith("." || name) then r~append(l[i])
  end
  return r

::class OcLineWatch
::constant module_version "0.39"
::constant module_lastChanged "2026-12-26"
::attribute engine unguarded
::attribute found unguarded
::method init unguarded
  expose line after found
  use strict arg line, after
  found = 0
::method before unguarded
  expose line after found engine
  use strict arg kind, at, what
  if found > 0 | kind \== "statement" | at \= line then return .true
  if engine~steps <= after then return .true
  found = engine~steps
  return .false

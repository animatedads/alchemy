/* DeskStore.cls -- Cornerman desktop: conversations kept on this computer (CD09).
 * One text file for each conversation, in a folder only its owner can read. Written whole to a new file, then
 * put in place, so a crash leaves the old one. Not encrypted in this draft: README says so.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
::class DeskEntry public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-29"
::attribute kind          -- YOU  STEP  ANSWER  NOTE  TROUBLE  CHECK  CHANGE  RULE  BROKEN  OPINION  WAITS  TASKS  BRANCHES  SEARCHES  GIVEN (not shown)
::attribute text
::attribute at
::attribute who           -- the agent or tool that wrote it
::attribute said          -- CHANGE: what just happened to it, shown on its card; not kept on disk
::attribute data          -- CHECK: what was found; not kept on disk beyond its words
::method init
  expose kind text at who data
  use strict arg kind, text, who = "", at = (.DateTime~new~isoDate~left(19))
  data = .nil; self~said = ""
/* CHANGE: who holds what became of it: WAITING, LEFT, APPLIED key, UNDONE */
::method fate unguarded
  expose who
  select case who~word(1)
    when "APPLIED" then return "The person applied it."
    when "UNDONE" then return "The person applied it and then undid it."
    when "LEFT" then return "The person left it: it was not applied."
    otherwise return "The person has not decided: it is not applied."
  end

::class DeskConversation public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-29"
::attribute id get
::attribute title
::attribute folder
::attribute agent
::attribute model         -- the model that the person chose, or "": the agent program's own default
::attribute lessons       -- may its agent look at the lessons?
::attribute decisions     -- and ask for decisions? Not unless the person says so
::attribute branches      -- and note its ways in thought branches? Not unless the person says so
::attribute cage          -- and build and work in networks of Steel Cage? Not unless the person says so
::attribute ready         -- and ask the questions about VAT and effects? Not unless the person says so
::attribute browser       -- and open web pages through Cornerman? Not unless the person says so
::attribute tasks         -- and work on testable jobs? Not unless the person says so
::attribute hold          -- and test its answers with Sleeper Hold? Not unless the person says so
::attribute entries get
::attribute changed       -- when it was last added to
::method init
  expose id title folder agent entries changed
  use strict arg folder = "", agent = "claude-code", id = ""
  if id == "" then id = date("S") || time("L")~changeStr(":", "")~changeStr(".", "") || random(100, 999)
  self~lessons = .true; self~decisions = .false; self~model = ""; self~hold = .false; self~branches = .false; self~browser = .false; self~tasks = .false; self~ready = .false; self~cage = .false
  title = ""; entries = .array~new; changed = .DateTime~new~isoDate~left(19)
::method add unguarded
  expose entries title changed
  use strict arg entry
  entries~append(entry)
  changed = entry~at
  if title == "" & entry~kind == "YOU" then title = self~titleOf(entry~text)
  return entry
::method titleOf private unguarded
  use strict arg t
  t = t~translate(" ", "0a0d09"x)~space
  if t~length <= 60 then return t
  cut = t~left(60)
  if cut~lastPos(" ") > 30 then cut = cut~left(cut~lastPos(" ") - 1)
  return cut || "..."
::method shownTitle unguarded
  expose title
  if title == "" then return "New conversation"
  return title
/* what the person said until now, and the figures that the agent had been given by a page or a file (SG05). Not what the agent said. */
::method said unguarded
  expose entries
  o = .array~new; do e over entries; if e~kind == "YOU" | e~kind == "GIVEN" then o~append(e~text); end
  return o
/* the talk so far, for an agent that keeps none: the last turns that fit */
::method history unguarded
  expose entries
  use strict arg limit = 12000
  out = ""
  do i = entries~items to 1 by -1
    e = entries[i]
    if e~kind == "YOU" then part = "The person:" || "0a"x || e~text
    else if e~kind == "ANSWER" then part = "You:" || "0a"x || e~text
    else if e~kind == "CHANGE" then part = "You suggested a change to" e~text~makeArray("0a"x)[1]~subWord(2)~strip("B", "`") || "." e~fate
    else if e~kind == "RULE" then do
      part = "You suggested a rule or a decision for Cornerman:" || "0a"x || e~text || "0a"x; if e~who~word(1) == "IN" then part = part || "The person put it in."; else if e~who == "LEFT" then part = part || "The person left it."; else part = part || "It is not put in yet."
    end
    else iterate
    if out~length + part~length > limit then leave
    out = part || "0a0a"x || out
  end
  return out~strip("T", "0a"x)

::class DeskStore public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-29"
::attribute home get
::attribute problems get              -- files that could not be read, by name
::method init
  expose home problems
  use strict arg home
  problems = .array~new
  if \SysIsFileDirectory(home) then do; call SysMkDir home; call ownerOnly home; end
  if \SysIsFileDirectory(home"/conversations") then do; call SysMkDir home"/conversations"; call ownerOnly home"/conversations"; end
::method path private unguarded
  expose home
  use strict arg id
  if verify(id, "0123456789") > 0 | id == "" then raise syntax 93.900 array("not a conversation id:" id)
  return home"/conversations/"id".txt"
::method save unguarded
  use strict arg c
  t = "09"x; nl = "0a"x
  s = "CORNERMAN-CONVERSATION 1" || nl || "title" || t || fold(c~title) || nl || "folder" || t || fold(c~folder) || nl ||,
      "agent" || t || fold(c~agent) || nl || "model" || t || fold(c~model) || nl || "changed" || t || c~changed || nl ||,
      "uses" || t || c~lessons c~decisions c~hold c~branches c~browser c~tasks c~ready c~cage || nl
  do e over c~entries
    s = s || "entry" || t || e~kind || t || e~at || t || fold(e~who) || t || fold(e~text) || nl
  end
  s = s || "end" || t || c~entries~items || nl
  file = self~path(c~id)
  st = .stream~new(file".new")
  if st~open("write replace") \== "READY:" then return .false
  call ownerOnly file".new"
  left = st~charOut(s)
  st~close
  if stream(file".new", "C", "QUERY SIZE") \== s~length then return .false     -- a full disk does not say so by itself
  if SysIsFile(file) then do             -- SysFileMove will not replace a file: the old one steps aside until the new one is in
    call SysFileDelete file".old"
    if SysFileMove(file, file".old") \= 0 then return .false
  end
  if SysFileMove(file".new", file) \= 0 then return .false
  call SysFileDelete file".old"
  return .true
::method load unguarded
  use strict arg id
  file = self~path(id)
  if \SysIsFile(file) & SysIsFile(file".old") then call SysFileMove file".old", file       -- stopped between the two moves
  st = .stream~new(file)
  if st~open("read") \== "READY:" then return .nil
  s = st~charIn(1, st~chars); st~close
  lines = s~makeArray("0a"x)
  if lines~items < 2 then return .nil
  if lines[1] \== "CORNERMAN-CONVERSATION 1" then return .nil
  c = .DeskConversation~new(, , id)
  whole = .false
  do i = 2 to lines~items
    parse value lines[i] with key "09"x rest
    select
      when key == "title" then c~title = unfold(rest)
      when key == "folder" then c~folder = unfold(rest)
      when key == "agent" then c~agent = unfold(rest)
      when key == "model" then if verify(rest, xrange("ALNUM") || ".-_:/") = 0 then c~model = rest
      when key == "changed" then changed = rest
      when key == "uses" then do; c~lessons = rest~word(1) == 1; c~decisions = rest~word(2) == 1; c~hold = rest~word(3) == 1; c~branches = rest~word(4) == 1; c~browser = rest~word(5) == 1; c~tasks = rest~word(6) == 1; c~ready = rest~word(7) == 1; c~cage = rest~word(8) == 1; end
      when key == "entry" then do
        parse var rest kind "09"x at "09"x who "09"x text
        c~entries~append(.DeskEntry~new(kind, unfold(text), unfold(who), at))
      end
      when key == "end" then whole = rest == c~entries~items
      otherwise nop
    end
  end
  if \whole then return .nil
  c~changed = changed
  return c
::method all unguarded                                    -- newest first
  expose home problems
  problems = .array~new
  out = .array~new
  call SysFileTree home"/conversations/*.txt.old", "f.", "FO"
  do i = 1 to f.0
    if \SysIsFile(f.i~left(f.i~length - 4)) then call SysFileMove f.i, f.i~left(f.i~length - 4)
  end
  call SysFileTree home"/conversations/*.txt", "f.", "FO"
  do i = 1 to f.0
    name = filespec("name", f.i)
    c = .nil
    if verify(name~left(name~length - 4), "0123456789") = 0 then c = self~load(name~left(name~length - 4))
    if c == .nil then problems~append(name)
    else out~append(c)
  end
  return out~stableSortWith(.DeskNewest~new)
::method remove unguarded
  use strict arg id
  return SysFileDelete(self~path(id)) = 0

::class DeskNewest subclass Comparator
::method compare
  use strict arg a, b
  return b~changed~compareTo(a~changed)

::routine fold public
  use strict arg t
  return t~string~changeStr("\", "\\")~changeStr("0d"x, "")~changeStr("0a"x, "\n")~changeStr("09"x, "\t")
::routine unfold public
  use strict arg t
  out = ""
  do forever
    p = t~pos("\")
    if p = 0 then return out || t
    out = out || t~left(p - 1)
    select case t~substr(p + 1, 1)
      when "n" then out = out || "0a"x
      when "t" then out = out || "09"x
      otherwise out = out || t~substr(p + 1, 1)
    end
    t = t~substr(p + 2)
  end
/* on Linux and macOS: read and written by the owner alone. Windows keeps a profile folder private by itself. */
::routine ownerOnly public
  use strict arg path
  if .RexxInfo~platform~caselessPos("WINDOWS") > 0 then return
  signal on syntax name cannot
  if \.context~package~loadLibrary("rxunixsys") then return
  mode = "rw-------"
  if SysIsFileDirectory(path) then mode = "rwx------"
  call SysChmod path, mode
cannot:
  .DeskFault~announce("DeskStore~ownerOnly", rc, sigl, condition("O"), condition("D"))
  return
::requires "DeskFault.cls"

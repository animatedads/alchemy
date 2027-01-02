/* PlEvent.cls - EVENT variables of PL/I (F): the EVENT option of record statements and DISPLAY, */
/* WAIT, COMPLETION and STATUS.                                                                  */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.6).                                              */
/*                                                                                               */
/* The rules are from IBM C28-8201-1, PL/I Reference Manual for (F), statements READ, WRITE,     */
/* REWRITE and WAIT. The statement starts the transmission and the program goes on; the          */
/* conditions of the transmission are raised by the WAIT that names the event. Here the          */
/* operation is carried out at once, since nothing runs beside the program, and its conditions   */
/* are kept for the WAIT. So a variable that the real machine may still be filling has its new   */
/* value before the WAIT here, which a program must not count on.                                */
::options digits 80 novalue error
::requires "PlRuntime.cls"

/* the value of an EVENT variable */
::class PlEventData public
::attribute done        -- COMPLETION: '1'B
::attribute status      -- STATUS: 0, or 1 after conditions, or what the program put in
::attribute late        -- the conditions of the operation, as raiseCond wants them; .nil when the event is inactive
::attribute name        -- as the statement wrote it
::method init
  expose done status late name
  done = .false
  status = 0
  late = .nil
  name = ""
::method makeString
  return "an event"

::class PlEvent public mixinclass Object
::attribute eventsOpen unguarded     -- the events that no WAIT has ended yet
::attribute eventNow unguarded       -- the event whose operation is under way; .nil at other times

::method eventsBegin
  self~eventsOpen = .array~new
  self~eventNow = .nil

::method module_version
  return "0.115"
::method module_lastChanged
  return "2027-01-02"

/* the EVENT variable that a reference means; a name that is not declared is one by standing here */
::method eventOf
  use arg ref, f
  name = ref~parts[1]~name
  if ref~ptr == .nil & ref~parts~items = 1 & ref~parts[1]~args == .nil then if self~lookup(f, name) == .nil then do
    g = f
    do while g~parent \== .nil
      if g~parent~parent == .nil then leave
      g = g~parent
    end
    if \g~block~declMap~hasIndex(name) then g~vars[name] = .PlVar~new(.PlType~other("EVENT"), name)
  end
  return self~resolveRef(ref, f)

::method eventData
  use arg st
  if \st~isA(.PlVar) then self~refuse("TYPE", "an EVENT variable is needed, and" st~name "is none")
  if st~t~kind \== "EVENT" then self~refuse("TYPE", st~name "is" st~t~text "and no EVENT variable")
  if st~freed = 1 then self~refuse("USE_AFTER_FREE", st~name "lies in storage that has been freed")
  if st~v == .nil then st~v = .PlEventData~new
  return st~v

/* READ ... EVENT(E): the operation is done, and its conditions wait for the WAIT */
::method startEvent
  use arg s, f
  ev = self~eventData(self~eventOf(s~event, f))
  name = s~event~parts[1]~name
  if ev~late \== .nil then self~refuse("UNDEFINED", "the event" name "belongs to an operation that no WAIT has ended yet: it cannot stand for another one (C28-8201, EVENT option)")
  what = s~copy
  what~remove("EVENT")
  if s~kind \== "DISPLAY" then do
    fl = self~getFile(s~file, f)
    mode = "UPDATE"
    if s~kind == "READ" then mode = "INPUT"
    if s~kind == "WRITE" then mode = "OUTPUT"
    /* UNDEFINEDFILE is raised at once, and the event stays as it was */
    if fl~isOpen \= 1 then self~openFile(fl, mode, "RECORD")
    self~mustBeOpen(s, fl)
    if fl~attrs~wordPos("DIRECT") = 0 & fl~attrs~wordPos("UNBUFFERED") = 0 & fl~attrs~wordPos("UNBUF") = 0 then,
      self~refuse("FILE", s~kind "with EVENT on file" fl~name", which is SEQUENTIAL BUFFERED: EVENT is for DIRECT or UNBUFFERED files (C28-8201, EVENT option)")
  end
  ev~done = .false
  ev~status = 0
  ev~name = name
  ev~late = .array~new
  self~eventsOpen~append(ev)
  before = self~eventNow
  self~eventNow = ev
  signal on syntax name left
  select case s~kind
    when "READ" then self~xREAD(what, f)
    when "WRITE" then self~xWRITE(what, f)
    when "REWRITE" then self~xREWRITE(what, f)
    when "DELETE" then self~xDELETE(what, f)
    otherwise self~xDISPLAY(what, f)
  end
  self~eventNow = before
  return .nil
left:
  self~eventNow = before
  raise propagate

/* raiseCond asks: does this condition belong to an operation with EVENT? Then it is kept */
::method eventKeeps
  use arg key, oncode, what, extra
  parse var key base ":" .
  if "ENDFILE KEY RECORD TRANSMIT"~wordPos(base) = 0 then return .false
  self~eventNow~late~append(.array~of(key, oncode, what, extra))
  return .true

/* the end of the program */
::method eventsEnd
  do ev over self~eventsOpen
    if ev~late~items = 0 then self~note("EVENT_NOT_WAITED", "the program ends, and no WAIT named the event" ev~name": had the operation failed, nobody would know")
    else self~note("EVENT_NOT_WAITED", "the program ends, and no WAIT named the event" ev~name". Its operation raised" ev~late[1][1] "("ev~late[1][3]"), and the program never heard of it")
  end

::method xWAIT
  use arg s, f
  list = .array~new
  do ref over s~events
    st = self~eventOf(ref, f)
    if st~isA(.PlArray) then do c over st~cells
      list~append(self~eventData(c))
    end
    else list~append(self~eventData(st))
  end
  need = list~items
  if s~count \== .nil then need = min(need, self~intOf(self~scalar(self~ev(s~count, f))))
  do ev over list
    if ev~done then need = need - 1
  end
  do ev over list while need > 0
    if ev~done | ev~late == .nil then iterate
    self~endEvent(ev)
    need = need - 1
  end
  if need > 0 then self~refuse("WAIT", "WAIT asks for" need "more event(s) than belong to any operation here: nothing would ever complete them, and the real program waits for ever")
  return .nil

/* the conditions of the operation, in the order they came; a GO TO out of an ON-unit ends the event too */
::method endEvent
  use arg ev
  late = ev~late
  at = self~eventsOpen~index(ev)
  if at \== .nil then self~eventsOpen~delete(at)
  if late~items > 0 then ev~status = 1
  signal on syntax name left
  do c over late
    self~raiseCond(c[1], c[2], c[3], c[4])
  end
  ev~done = .true
  ev~late = .nil
  return
left:
  ev~done = .true
  ev~late = .nil
  raise propagate

/* COMPLETION(E) and STATUS(E), as functions and on the left of = */
::method eventFunction
  use arg name, argNodes, f
  ev = self~eventArgument(name, argNodes, f)
  if name == "COMPLETION" then return .PlVal~new(ev~done~?("1", "0"), .PlType~bit(1))
  return .PlVal~new(ev~status, .PlType~fixed("BIN", 15, 0))

::method eventPseudo
  use arg name, argNodes, val, f
  ev = self~eventArgument(name, argNodes, f)
  if name == "STATUS" then do
    ev~status = self~convert(val, .PlType~fixed("BIN", 15, 0))
    return
  end
  if ev~late \== .nil then self~refuse("UNDEFINED", "COMPLETION of" argNodes[1]~parts[1]~name "is set while the event belongs to an operation: WAIT alone ends that (C28-8201, chapter 15)")
  ev~done = (self~toBit(val)~left(1, "0") == "1")

::method eventArgument
  use arg name, argNodes, f
  if argNodes~items \= 1 then self~refuse("ARGUMENTS", name "takes one EVENT variable")
  if argNodes[1]~kind \== "REF" then self~refuse("ARGUMENTS", name "takes an EVENT variable")
  st = self~eventOf(argNodes[1], f)
  return self~eventData(st)

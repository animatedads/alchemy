/* As400History.cls - the history log QHST: what happened to the system, in a file beside it, over every power down.  The message queue QSYS/QHST writes
 * to it, DSPLOG and QSYS2.HISTORY_LOG_INFO read it.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), January 2027.
 * One line of the file is one message: when, type, identifier, job and text, with a tab between them.  A last line that a loss of power cut off is passed over. */
::requires "As400Core.cls"
::requires "As400Objects.cls"

::class As400HistoryLog public
::constant MOST 10000                      /* messages that are kept; the file is made shorter when a tenth more stand in it */
::attribute entries get                    /* .Array of As400HistoryEntry, the oldest first */
::method init
  expose file entries
  use strict arg folder
  file = folder"/QHST.log"; entries = .array~new; if \SysIsFile(file) then return; s = .stream~new(file); tab = "09"x
  do line over s~arrayIn; if line~countStr(tab) < 4 then iterate; parse var line at (tab) type (tab) id (tab) from (tab) text; if at~length \= 19 then iterate; entries~append(.As400HistoryEntry~new(at, type, id, from, text)); end
  s~close
::method add
  expose file entries
  use strict arg type, id, from, text
  clean = xrange("00"x, "1F"x); e = .As400HistoryEntry~new(date("I") time("N"), type, id, from~string~translate(copies(" ", 32), clean)~strip, text~string~translate(copies(" ", 32), clean)); entries~append(e)
  if entries~items > self~MOST * 1.1 then do; entries = entries~section(entries~items - self~MOST + 1); s = .stream~new(file".new"); s~open("write replace"); do x over entries; s~lineOut(x~line); end; s~close; if SysFileMove(file".new", file) \= 0 then do; call SysFileDelete file; call SysFileMove file".new", file; end; return; end
  s = .stream~new(file); if s~open("write append") == "READY:" then s~lineOut(e~line); s~close
::class As400HistoryEntry public
::attribute at get                         /* 2027-01-01 14:05:09 */
::attribute type get
::attribute id get
::attribute from get                       /* NUMBER/USER/JOB, or the part of the system */
::attribute text get
::method init
  expose at type id from text
  use strict arg at, type, id, from, text
::method line
  expose at type id from text
  return at"09"x || type"09"x || id"09"x || from"09"x || text
::method concerns                          /* JOB(NUMBER/USER/NAME), *ALL and NAME* in each place */
  expose from
  use strict arg job
  parse upper var job a "/" b "/" c; if c == "" then do; if b == "" then do; c = a; a = "*ALL"; b = "*ALL"; end; else do; c = b; b = a; a = "*ALL"; end; end
  parse var from x "/" y "/" z; if z == "" then do; z = from; y = ""; x = ""; end
  return like(a, x) & like(b, y) & like(c, z)
::method hasId                             /* CPF1124, CPF1100 (all CPF11nn) or CPF0000 (all CPF) */
  expose id
  use strict arg wanted
  w = wanted~upper; if w~length \= 7 then return .false; if w~right(4) == "0000" then return id~abbrev(w~left(3)); if w~right(2) == "00" then return id~abbrev(w~left(5)); return id == w
::routine like
  use strict arg pattern, what
  if pattern == "*ALL" then return .true; if pattern~right(1) == "*" then return what~abbrev(pattern~strip("T", "*")); return pattern == what

/* QSYS/QHST: what is sent to it stands in the log, and there alone */
::class As400HistoryQueue public subclass As400MessageQueue
::attribute log
::method send
  use strict arg message
  self~log~add(message~type, message~id, message~from, message~text)
::method clear
  call as400Escape "CPF2427", "The history log cannot be cleared like a message queue."

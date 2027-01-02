/* PlCics.cls - EXEC CICS in a PL/I program, and a small CICS region in        */
/* memory: the screens a user fills in, files, queues and programs.            */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.6).                            */
/*                                                                             */
/* PlCicsReader reads a command (for PlParser), PlCics carries it out (for     */
/* PlEngine), PlCicsRegion is the region. A host sets e~cicsHost to a region   */
/* and calls region~converse(e, source), which runs task after task as the     */
/* user presses the keys: RETURN TRANSID(...) COMMAREA(...) ends a task, the   */
/* next input begins the next one.                                             */
/*                                                                             */
/* From the CICS documentation: the fields of the EIB and their types, the     */
/* codes of EIBFN, HANDLE and IGNORE CONDITION, RESP and NOHANDLE. From what I */
/* know of CICS and have not read up: the numbers of EIBRESP, the abend codes, */
/* the order of the fields in the EIB, the layout of BMS maps, DFHAID.         */
::options digits 80 novalue error
::requires "PlRuntime.cls"
::requires "PlBms.cls"

/* ------------------------------------------------ reading: for PlParser */
::class PlCicsReader public mixinclass Object
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"

/* one command, from the text between EXEC CICS and the semicolon */
::method cicsStmt
  use arg text
  n = self~node("EXEC")
  n~lang = "CICS"
  sub = self~class~new("0A"x~copies(n~line - 1) || text, .nil, self~dialect)
  got = sub~cicsOptions
  if got~isA(.String) then self~fail("EXEC CICS:" got)
  n~opts = got[1]
  n~names = got[2]
  if n~names~items = 0 then self~fail("EXEC CICS with no command")
  verb = n~names[1]
  two = ""
  if n~names~items > 1 then two = n~names[2]
  select
    when "HANDLE IGNORE PUSH POP"~wordPos(verb) > 0 then verb = verb two
    when verb == "SEND" | verb == "RECEIVE" then do w over .array~of("MAP", "TEXT", "CONTROL", "PAGE")
      if n~opts~hasIndex(w) then do
        verb = verb w
        leave
      end
    end
    when "WRITEQ READQ DELETEQ"~wordPos(verb) > 0 then do
      if n~opts~hasIndex("TD") then verb = verb "TD"
      else verb = verb "TS"
      n~opts~remove("TD")
      n~opts~remove("TS")
    end
    when verb == "WRITE" & two == "OPERATOR" then verb = "WRITE OPERATOR"
    otherwise nop
  end
  do w over verb~makeArray(" ")
    if w \== "MAP" then n~opts~remove(w)
  end
  n~verb = verb
  known = self~cicsKnown(verb)
  if known == .nil then self~fail("EXEC CICS" verb "is not supported")
  if known \== "*" then do w over n~opts~allIndexes~sort
    if known~wordPos(w) = 0 & "RESP RESP2 NOHANDLE"~wordPos(w) = 0 then self~fail("EXEC CICS" verb": the option" w "is not supported")
  end
  if verb == "SEND MAP" | verb == "RECEIVE MAP" then do
    m = n~opts["MAP"]
    n~area = .nil
    if m~isA(.Directory) then if m~kind == "STR" then n~areaIn = self~sqlRef(m~val~strip~upper || "I")
    if m~isA(.Directory) then if m~kind == "STR" then n~area = self~sqlRef(m~val~strip~upper || (verb == "SEND MAP")~?("O", "I"))
  end
  return n

/* (options, their names in order), or a text that says what is wrong; the command is the whole source of this parser */
::method cicsOptions
  opts = .directory~new
  names = .array~new
  do while \self~atEof
    nm = self~word
    if nm == "" then return "'" || self~found || "' stands where a command or an option is expected"
    if opts~hasIndex(nm) then return "the option" nm "is given twice"
    opts[nm] = .true
    names~append(nm)
    if self~isOp("(") then do
      self~needOp("(")
      if self~isOp(")") then opts[nm] = .true
      else opts[nm] = self~expression
      self~needOp(")")
    end
  end
  return .array~of(opts, names)

/* the options of each command that are carried out; * for a command whose options are names of conditions or keys */
::method cicsKnown
  use arg verb
  file = "FILE DATASET"
  select case verb
    when "HANDLE CONDITION", "IGNORE CONDITION", "HANDLE AID" then return "*"
    when "HANDLE ABEND" then return "LABEL CANCEL RESET"
    when "PUSH HANDLE", "POP HANDLE", "$EIB", "SEND PAGE" then return ""
    when "READ" then return file "INTO SET LENGTH RIDFLD KEYLENGTH GENERIC GTEQ EQUAL UPDATE"
    when "WRITE" then return file "FROM LENGTH RIDFLD KEYLENGTH"
    when "REWRITE" then return file "FROM LENGTH"
    when "DELETE" then return file "RIDFLD KEYLENGTH GENERIC NUMREC"
    when "UNLOCK" then return file
    when "ENDBR" then return file "REQID"
    when "STARTBR", "RESETBR" then return file "RIDFLD KEYLENGTH GENERIC GTEQ EQUAL REQID"
    when "READNEXT", "READPREV" then return file "INTO SET LENGTH RIDFLD KEYLENGTH REQID"
    when "SEND MAP" then return "MAP MAPSET FROM LENGTH DATAONLY MAPONLY ERASE ERASEAUP CURSOR FREEKB ALARM FRSET"
    when "SEND TEXT", "SEND" then return "FROM LENGTH ERASE CURSOR FREEKB ALARM"
    when "SEND CONTROL" then return "ERASE ERASEAUP CURSOR FREEKB ALARM FRSET"
    when "RECEIVE MAP" then return "MAP MAPSET INTO"
    when "RECEIVE" then return "INTO LENGTH"
    when "LINK" then return "PROGRAM COMMAREA LENGTH"
    when "XCTL" then return "PROGRAM COMMAREA LENGTH"
    when "RETURN" then return "TRANSID COMMAREA LENGTH"
    when "WRITEQ TS" then return "QUEUE QNAME FROM LENGTH ITEM NUMITEMS REWRITE MAIN AUXILIARY"
    when "READQ TS" then return "QUEUE QNAME INTO SET LENGTH ITEM NUMITEMS NEXT"
    when "DELETEQ TS", "DELETEQ TD" then return "QUEUE QNAME"
    when "WRITEQ TD" then return "QUEUE FROM LENGTH"
    when "READQ TD" then return "QUEUE INTO SET LENGTH"
    when "ASKTIME" then return "ABSTIME"
    when "FORMATTIME" then return "ABSTIME DATESEP TIMESEP TIME YYYYMMDD YYMMDD DDMMYYYY DDMMYY MMDDYYYY MMDDYY YYYYDDD YYDDD DAYOFWEEK DAYOFMONTH MONTHOFYEAR YEAR"
    when "ABEND" then return "ABCODE CANCEL NODUMP"
    when "SYNCPOINT" then return "ROLLBACK"
    when "ASSIGN" then return "APPLID USERID SYSID PROGRAM OPID ABCODE NETNAME"
    when "ADDRESS" then return "EIB COMMAREA"
    when "GETMAIN" then return "SET LENGTH FLENGTH INITIMG NOSUSPEND SHARED"
    when "FREEMAIN" then return "DATA DATAPOINTER"
    when "ENQ", "DEQ" then return "RESOURCE LENGTH NOSUSPEND"
    when "DELAY" then return "INTERVAL TIME FOR HOURS MINUTES SECONDS"
    when "START" then return "TRANSID INTERVAL TIME FROM LENGTH TERMID"
    when "RETRIEVE" then return "INTO SET LENGTH"
    when "WRITE OPERATOR" then return "TEXT TEXTLENGTH"
    otherwise return .nil
  end

/* ------------------------------------------------- running: for PlEngine */
::class PlCics public mixinclass Object
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"
::attribute cicsHost unguarded       -- the region; .nil: there is none
::attribute cicsHandle unguarded     -- CONDITION, AID, ABEND: what HANDLE and IGNORE have set
::attribute cicsStack unguarded      -- of PUSH HANDLE
::attribute cicsArea unguarded       -- the COMMAREA this program was given, as storage
::attribute cicsEnd unguarded        -- how the program ended: RETURN, XCTL or ABEND and what goes with it
::attribute cicsPrefix unguarded     -- by file: the generic key of the browse

::method cicsBegin
  self~cicsHandle = self~cicsNone
  self~cicsStack = .array~new
  self~cicsEnd = .nil

::method cicsNone
  h = .directory~new
  h["CONDITION"] = .directory~new
  h["AID"] = .directory~new
  h["ABEND"] = .nil
  return h

/* the argument of the main procedure: a pointer to the COMMAREA */
::method cicsArgs
  use arg proc
  if self~cicsHost == .nil | proc~params~items \= 1 then return .nil
  if self~cicsArea == .nil then return .array~of("NULL")
  return .array~of(self~cicsArea)

/* bytes as storage that a pointer can point to */
::method cicsStorage
  use arg bytes, name
  st = .PlVar~new(.PlType~char(bytes~length), name)
  st~recBytes = bytes
  st~v = ""
  return st

/* ---- the values of options */
::method cicsHas
  use arg s, name
  return s~opts~hasIndex(name)

::method cicsText
  use arg s, name, f
  return self~toChar(self~scalar(self~ev(s~opts[name], f)))~strip("T")~strip("T", "00"x)

::method cicsInt
  use arg s, name, f
  return self~intOf(self~ev(s~opts[name], f))

::method cicsPlace
  use arg s, name, f
  n = s~opts[name]
  if n~isA(.String) then self~refuse("CICS", "EXEC CICS" s~verb":" name "needs a variable")
  if n~kind \== "REF" then self~refuse("CICS", "EXEC CICS" s~verb":" name "needs a variable, and is given an expression")
  return self~resolveRef(n, f)

::method cicsPut
  use arg s, name, v, f
  if \s~opts~hasIndex(name) then return
  st = self~cicsPlace(s, name, f)
  self~store(st, .PlVal~new(v, .PlType~char(v~length)))

::method cicsNum
  use arg s, name, v, f
  if \s~opts~hasIndex(name) then return
  self~store(self~cicsPlace(s, name, f), .PlVal~new(v, .PlType~fixed("DEC", 15, 0)))

/* the bytes of FROM or COMMAREA, cut to LENGTH */
::method cicsBytes
  use arg s, name, f
  n = s~opts[name]
  if n~isA(.Directory) then if n~kind == "REF" then do
    st = self~resolveRef(n, f)
    bytes = self~image(st)
    if st~isA(.PlVar) then if st~t~kind == "CHAR" & st~t~varying = 1 then self~note("CICS_VARYING", "EXEC CICS" s~verb":" name "is VARYING, and its first two bytes, the length, are sent with it, as a translator does it")
  end
  else bytes = self~dialect~toRecord(self~toChar(self~scalar(self~ev(n, f))))
  if self~cicsHas(s, "LENGTH") then do
    k = self~cicsInt(s, "LENGTH", f)
    if k > bytes~length then self~refuse("CICS", "EXEC CICS" s~verb": LENGTH is" k "and" name "has" bytes~length "byte(s): what lies behind it would be taken too")
    if k < 0 then self~refuse("CICS", "EXEC CICS" s~verb": LENGTH is" k)
    bytes = bytes~left(k)
  end
  return bytes

/* data into INTO or SET; .true when it was too long */
::method cicsGive
  use arg s, data, f
  if self~cicsHas(s, "SET") then do
    self~store(self~cicsPlace(s, "SET", f), .PlVal~new(self~cicsStorage(data, "what EXEC CICS" s~verb "read"), .PlType~other("PTR")))
    self~cicsNum(s, "LENGTH", data~length, f)
    return .false
  end
  st = self~cicsPlace(s, "INTO", f)
  self~notConstant(st, "EXEC CICS" s~verb "cannot store into it")
  room = self~sizeOf(st)
  vary = .false
  if st~isA(.PlVar) then vary = (st~t~kind == "CHAR" & st~t~varying = 1)
  if vary then room = st~t~len
  most = room
  if self~cicsHas(s, "LENGTH") then do
    most = self~cicsInt(s, "LENGTH", f)
    if most > room then self~refuse("CICS", "EXEC CICS" s~verb": LENGTH is" most "and INTO has room for" room)
  end
  long = (data~length > most)
  part = data~left(min(data~length, most))
  if vary then self~store(st, .PlVal~new(self~dialect~fromRecord(part), .PlType~char(part~length)))
  else self~bytesInto(st, part, room, "EXEC CICS" s~verb)
  if self~cicsHas(s, "LENGTH") then if s~opts["LENGTH"]~kind == "REF" then self~cicsNum(s, "LENGTH", data~length, f)
  return long

/* bytes into storage; when they are fewer, the rest keeps what it has */
::method bytesInto
  use arg st, part, room, who
  if part~length < room then do
    lv = .array~new
    self~leaves(st, lv)
    all = .true
    do one over lv
      if one~v == .nil & one~overlay == .nil then all = .false
    end
    if all then part = part || self~image(st)~substr(part~length + 1)
    else do
      self~note("STORAGE_SHORT", who "brings" part~length "byte(s) into" st~name", which has" room "and no value yet: the rest is set to X'00' here; really it is what happens to lie there")
      part = part || "00"x~copies(room - part~length)
    end
  end
  self~deserialize(st, "00"x~copies(self~leadPad(st)) || part, 1)
  self~flushStorage(st)

::method cicsFile
  use arg s, f
  if self~cicsHas(s, "FILE") then return self~cicsText(s, "FILE", f)~upper
  if self~cicsHas(s, "DATASET") then return self~cicsText(s, "DATASET", f)~upper
  self~refuse("CICS", "EXEC CICS" s~verb "needs FILE")

/* the key in RIDFLD as bytes */
::method cicsKey
  use arg s, f, klen
  if \self~cicsHas(s, "RIDFLD") then self~refuse("CICS", "EXEC CICS" s~verb "needs RIDFLD")
  n = s~opts["RIDFLD"]
  if n~kind == "REF" then key = self~image(self~resolveRef(n, f))
  else key = self~dialect~toRecord(self~toChar(self~scalar(self~ev(n, f))))
  if self~cicsHas(s, "KEYLENGTH") then klen = self~cicsInt(s, "KEYLENGTH", f)
  if key~length < klen then self~refuse("CICS", "EXEC CICS" s~verb": RIDFLD has" key~length "byte(s), and the key has" klen)
  return key~left(klen)

/* ---- one command */
::method xEXEC
  use arg s, f
  if s~lang == "SQL" then return self~sqlExec(s, f)
  if s~lang == "DLI" then return self~dliExec(s, f)
  if self~cicsHost == .nil then self~refuse("CICS", "EXEC CICS" (s~verb == "$EIB")~?("is in this program", s~verb)": this program needs a CICS region, and none was given. pl1.rex --cics FILE makes one from a text; a program that uses the engine sets cicsHost")
  verb = s~verb
  if verb == "$EIB" then do
    self~cicsEib(f)
    return .nil
  end
  region = self~cicsHost
  region~say("LOG", "line" s~line":" verb)
  r = .directory~new
  r~cond = "NORMAL"
  r~resp2 = 0
  r~rsrce = ""
  r~leave = .nil
  self~cicsDo(s, f, region, r)
  fn = region~functionCode(verb)
  if fn \== "" then self~cicsSetEib(f, "EIBFN", self~dialect~fromStorage(fn~x2c))
  self~cicsSetEib(f, "EIBRCODE", self~dialect~fromStorage(region~returnCode(fn, r~cond)))
  if r~rsrce \== "" then self~cicsSetEib(f, "EIBRSRCE", r~rsrce~left(8))
  code = region~condCode(r~cond)
  self~cicsSetEib(f, "EIBRESP", code)
  self~cicsSetEib(f, "EIBRESP2", r~resp2)
  self~cicsNum(s, "RESP", code, f)
  self~cicsNum(s, "RESP2", r~resp2, f)
  if r~leave \== .nil then return r~leave
  quiet = (self~cicsHas(s, "RESP") | self~cicsHas(s, "NOHANDLE"))
  /* a key with HANDLE AID goes before a condition */
  if verb~word(1) == "RECEIVE" & \quiet then do
    h = self~cicsHandle["AID"]
    t = h[region~aid]
    if t == .nil & region~aid \== "ENTER" then t = h["ANYKEY"]
    if t \== .nil then if \t~isA(.String) then return self~cicsGo(t, f, "HANDLE AID" region~aid)
  end
  if r~cond == "NORMAL" | quiet then return .nil
  h = self~cicsHandle["CONDITION"]
  t = h[r~cond]
  if t == .nil then t = h["ERROR"]
  if t == .nil then t = "DEFAULT"
  if t~isA(.String) then do
    if t == "IGNORE" then return .nil
    if r~cond == "EOC" then return .nil
    return self~cicsAbend(region~abendCode(r~cond), "EXEC CICS" verb "raised" r~cond || (r~rsrce == "")~?("", " (" || r~rsrce~strip || ")") || ", and nothing in the program handles it", f, s~line)
  end
  return self~cicsGo(t, f, "HANDLE CONDITION" r~cond)

::method cicsGo
  use arg target, f, what
  return .PlJump~new("GOTO", target~name, target~frame, self~cur~line)

/* an abend: to the label of HANDLE ABEND, or out of the program */
::method cicsAbend
  use arg code, why, f, line
  self~cicsHost~abcode = code
  t = self~cicsHandle["ABEND"]
  if t \== .nil then do
    /* it is used once: an abend in the routine itself ends the program */
    self~cicsHandle["ABEND"] = .nil
    self~note("CICS_ABEND", "abend" code":" why". Control goes to the label of HANDLE ABEND")
    return self~cicsGo(t, f, "HANDLE ABEND")
  end
  e = .directory~new
  e~how = "ABEND"
  e~code = code
  e~why = why
  e~line = line
  self~cicsLeave(e)

::method cicsLeave
  use arg e
  self~cicsEnd = e
  self~raiseFinish
  d = .directory~new
  d~outcome = "RETURN"
  d~ended = "EXEC CICS" e~how
  if e~how == "ABEND" then do
    d~outcome = "CONDITION"
    d~name = "ABEND" e~code
    d~oncode = 0
    d~line = e~line
    d~what = e~why
  end
  self~endHere(d)

/* ---- the EIB */
::method cicsEib
  use arg f
  g = self~cicsHost
  self~cicsSetEib(f, "EIBTIME", "0" || g~time)
  self~cicsSetEib(f, "EIBDATE", g~date)
  self~cicsSetEib(f, "EIBTRNID", g~transid~left(4))
  self~cicsSetEib(f, "EIBTASKN", g~task)
  self~cicsSetEib(f, "EIBTRMID", g~termid~left(4))
  self~cicsSetEib(f, "EIBCPOSN", 0)
  n = 0
  if self~cicsArea \== .nil then n = self~cicsArea~recBytes~length
  self~cicsSetEib(f, "EIBCALEN", n)
  self~cicsSetEib(f, "EIBAID", self~dialect~fromStorage(g~aidByte(g~aid)))
  self~cicsSetEib(f, "EIBRESP", 0)
  self~cicsSetEib(f, "EIBRESP2", 0)
  self~cicsSetEib(f, "EIBFN", "0000"x)
  self~cicsSetEib(f, "EIBRCODE", "00"x~copies(6))
  do nm over "EIBDS EIBREQID EIBRSRCE"~makeArray(" ")
    self~cicsSetEib(f, nm, " "~copies(8))
  end

::method cicsSetEib
  use arg f, name, v
  st = self~lookupAny(f, "DFHEIBLK")
  if \st~isA(.PlStruct) then return
  one = st~kids[name]
  t = .PlType~char(v~length)
  if "EIBTIME EIBDATE EIBTASKN EIBCPOSN EIBCALEN EIBRESP EIBRESP2"~wordPos(name) > 0 then t = .PlType~fixed("DEC", 15, 0)
  self~store(one, .PlVal~new(v, t))

/* ---- what each command does; r tells how it went */
::method cicsDo
  use arg s, f, g, r
  verb = s~verb
  select
    when verb == "HANDLE CONDITION" | verb == "HANDLE AID" then do
      h = self~cicsHandle[verb~word(2)]
      do nm over s~names
        if nm == "HANDLE" | nm == verb~word(2) | "RESP RESP2 NOHANDLE"~wordPos(nm) > 0 then iterate
        if verb == "HANDLE CONDITION" then known = g~knows(nm)
        else known = (g~aidByte(nm) \== "" | nm == "ANYKEY")
        if \known then self~refuse("CICS", "EXEC CICS" verb": '"nm"' is no" (verb == "HANDLE AID")~?("key", "condition") "that is known here")
        o = s~opts[nm]
        if o~isA(.String) then h[nm] = "DEFAULT"
        else h[nm] = self~labelOf(o, f, "CICS", "EXEC CICS" verb nm)
      end
    end
    when verb == "IGNORE CONDITION" then do nm over s~names
      if nm == "IGNORE" | nm == "CONDITION" | "RESP RESP2 NOHANDLE"~wordPos(nm) > 0 then iterate
      if \g~knows(nm) then self~refuse("CICS", "EXEC CICS IGNORE CONDITION: '"nm"' is no condition that is known here")
      h = self~cicsHandle["CONDITION"]
      h[nm] = "IGNORE"
    end
    when verb == "HANDLE ABEND" then do
      if self~cicsHas(s, "LABEL") then self~cicsHandle["ABEND"] = self~labelOf(s~opts["LABEL"], f, "CICS", "EXEC CICS HANDLE ABEND")
      else if self~cicsHas(s, "CANCEL") then self~cicsHandle["ABEND"] = .nil
      else self~refuse("UNSUPPORTED", "EXEC CICS HANDLE ABEND RESET is not supported")
    end
    when verb == "PUSH HANDLE" then do
      self~cicsStack~append(self~cicsHandle)
      self~cicsHandle = self~cicsNone
    end
    when verb == "POP HANDLE" then do
      if self~cicsStack~items = 0 then r~cond = "INVREQ"
      else self~cicsHandle = self~cicsStack~remove(self~cicsStack~last)
    end
    when "READ WRITE REWRITE DELETE UNLOCK STARTBR RESETBR READNEXT READPREV ENDBR"~wordPos(verb) > 0 then self~cicsFiles(s, f, g, r)
    when "SEND RECEIVE"~wordPos(verb~word(1)) > 0 then self~cicsTerminal(s, f, g, r)
    when verb~word(2) == "TS" | verb~word(2) == "TD" then self~cicsQueues(s, f, g, r)
    when "LINK XCTL RETURN ABEND"~wordPos(verb) > 0 then self~cicsControl(s, f, g, r)
    otherwise self~cicsOther(s, f, g, r)
  end

::method cicsControl
  use arg s, f, g, r
  verb = s~verb
  e = .directory~new
  e~how = verb
  e~line = s~line
  e~bytes = .nil
  if self~cicsHas(s, "COMMAREA") then e~bytes = self~cicsBytes(s, "COMMAREA", f)
  else if self~cicsHas(s, "LENGTH") then self~refuse("CICS", "EXEC CICS" verb "has LENGTH and no COMMAREA")
  select
    when verb == "ABEND" then do
      code = ""
      if self~cicsHas(s, "ABCODE") then code = self~cicsText(s, "ABCODE", f)
      if self~cicsHas(s, "CANCEL") then self~cicsHandle["ABEND"] = .nil
      r~leave = self~cicsAbend(code, "EXEC CICS ABEND", f, s~line)
    end
    when verb == "RETURN" then do
      e~transid = ""
      if self~cicsHas(s, "TRANSID") then e~transid = self~cicsText(s, "TRANSID", f)
      if e~transid == "" & e~bytes \== .nil then do
        r~cond = "INVREQ"
        return
      end
      /* below the highest level TRANSID waits, and a later RETURN can put another in its place; COMMAREA is for the highest only */
      if g~level > 1 & e~bytes \== .nil then do
        r~cond = "INVREQ"
        r~resp2 = 2
        return
      end
      if e~transid \== "" then g~later = e~transid
      self~cicsLeave(e)
    end
    otherwise do
      name = self~cicsText(s, "PROGRAM", f)~upper
      r~rsrce = name
      if g~sourceOf(name) == .nil then do
        r~cond = "PGMIDERR"
        r~resp2 = 1
        return
      end
      e~program = name
      if verb == "XCTL" then self~cicsLeave(e)
      /* LINK: the program runs a level down, and what it makes of the COMMAREA comes back */
      back = g~link(self, name, e~bytes)
      if back~how == "ABEND" then do
        r~leave = self~cicsAbend(back~code, "the program" name "that was linked to:" back~why, f, s~line)
        return
      end
      if back~how == "REFUSE" then self~refuse(back~code, "in the program" name", line" back~line":" back~why)
      if e~bytes \== .nil then do
        st = self~cicsPlace(s, "COMMAREA", f)
        all = self~image(st)
        self~deserialize(st, "00"x~copies(self~leadPad(st)) || back~bytes || all~substr(back~bytes~length + 1), 1)
        self~flushStorage(st)
      end
    end
  end

::method cicsFiles
  use arg s, f, g, r
  verb = s~verb
  name = self~cicsFile(s, f)
  r~rsrce = name
  self~cicsSetEib(f, "EIBDS", name~left(8))
  fl = g~files[name]
  if fl == .nil then do
    r~cond = "FILENOTFOUND"
    r~resp2 = 1
    return
  end
  held = self~cicsHost~held[name]
  generic = self~cicsHas(s, "GENERIC")
  if "READ WRITE DELETE STARTBR RESETBR"~wordPos(verb) > 0 then do
    r~resp2 = self~cicsKeyFault(s, f, fl, generic)
    if r~resp2 > 0 then do
      r~cond = "INVREQ"
      return
    end
  end
  select
    when verb == "READ" then do
      key = self~cicsKey(s, f, fl~len)
      at = fl~find(key, self~cicsHas(s, "GTEQ"), generic)
      if at = 0 then do
        r~cond = "NOTFND"
        r~resp2 = 80
        return
      end
      if self~cicsHas(s, "UPDATE") then do
        if held \== .nil then do
          r~cond = "INVREQ"
          r~resp2 = 28
          return
        end
        self~cicsHost~held[name] = fl~keyAt(at)
      end
      if self~cicsGive(s, fl~records[at], f) then self~cicsCut(r)
    end
    when verb == "WRITE" then do
      key = self~cicsKey(s, f, fl~len)
      rec = self~cicsBytes(s, "FROM", f)
      if rec~substr(fl~start, fl~len) \== key then do
        r~cond = "INVREQ"
        r~resp2 = 23
        return
      end
      if fl~find(key, .false, .false) > 0 then do
        r~cond = "DUPREC"
        r~resp2 = 150
        return
      end
      fl~insert(rec)
    end
    when verb == "REWRITE" then do
      if held == .nil then do
        r~cond = "INVREQ"
        r~resp2 = 30
        return
      end
      rec = self~cicsBytes(s, "FROM", f)
      if rec~substr(fl~start, fl~len) \== held then do
        /* the manual gives no RESP2 for a changed key; what is left is the VSAM error, which ends the browse too */
        r~cond = "ILLOGIC"
        r~resp2 = 110
        do w over g~browses~allIndexes
          if w~word(1) == name then g~browses~remove(w)
        end
        return
      end
      fl~records[fl~find(held, .false, .false)] = rec
      self~cicsHost~held~remove(name)
    end
    when verb == "UNLOCK" then self~cicsHost~held~remove(name)
    when verb == "DELETE" then do
      n = 0
      if \self~cicsHas(s, "RIDFLD") then do
        if held == .nil then do
          r~cond = "INVREQ"
          r~resp2 = 31
          return
        end
        fl~records~delete(fl~find(held, .false, .false))
        self~cicsHost~held~remove(name)
        n = 1
      end
      else do
        key = self~cicsKey(s, f, fl~len)
        do forever
          at = fl~find(key, .false, generic)
          if at = 0 then leave
          fl~records~delete(at)
          n = n + 1
          if \generic then leave
        end
        if n = 0 then do
          r~cond = "NOTFND"
          r~resp2 = 80
        end
      end
      self~cicsNum(s, "NUMREC", n, f)
    end
    otherwise self~cicsBrowse(s, f, g, r, fl, name)
  end

/* KEYLENGTH against the file: the RESP2 of INVREQ, or 0 */
::method cicsKeyFault
  use arg s, f, fl, generic
  if \self~cicsHas(s, "KEYLENGTH") then return 0
  n = self~cicsInt(s, "KEYLENGTH", f)
  if \generic then return (n = fl~len)~?(0, 26)
  if n < 0 then return 42
  if n >= fl~len then return 25
  return 0

/* a record that was cut to what the program has room for */
::method cicsCut
  use arg r
  r~cond = "LENGERR"
  r~resp2 = 11

/* A browse knows the record it read last (key), what it left in RIDFLD (rid), and how STARTBR asked.  */
/* A READNEXT or READPREV that finds another value in RIDFLD begins anew from that value.               */
::method cicsBrowse
  use arg s, f, g, r, fl, name
  verb = s~verb
  /* REQID tells several browses of one file apart; 0 when it is not given */
  id = 0
  if self~cicsHas(s, "REQID") then id = self~cicsInt(s, "REQID", f)
  name = name id
  b = g~browses[name]
  if verb == "STARTBR" then do
    if b \== .nil then do
      r~cond = "INVREQ"
      r~resp2 = 33
      return
    end
  end
  else if b == .nil then do
    r~cond = "INVREQ"
    r~resp2 = word("36 34 41 35", "RESETBR READNEXT READPREV ENDBR"~wordPos(verb))
    return
  end
  if verb == "ENDBR" then do
    g~browses~remove(name)
    return
  end
  all = self~dialect~toRecord(self~dialect~fromStorage("FF"x))~copies(fl~len)
  if verb == "STARTBR" | verb == "RESETBR" then do
    key = self~cicsKey(s, f, fl~len)
    c = .directory~new
    c~generic = self~cicsHas(s, "GENERIC")
    c~gteq = \self~cicsHas(s, "EQUAL")
    c~klen = key~length
    c~rid = key
    c~last = ""
    c~key = ""
    /* all high is behind the last record, for READPREV */
    if key \== all then do
      at = fl~find(key, c~gteq, c~generic)
      if at = 0 then do
        r~cond = "NOTFND"
        r~resp2 = 80
        return
      end
      c~key = fl~keyAt(at)
    end
    g~browses[name] = c
    return
  end
  st = self~cicsPlace(s, "RIDFLD", f)
  rid = self~image(st)
  if rid~length < fl~len then self~refuse("CICS", "EXEC CICS" verb": RIDFLD has" rid~length "byte(s), and the key that comes back has" fl~len)
  rid = rid~left(fl~len)
  moved = .false
  if self~cicsHas(s, "KEYLENGTH") then do
    n = self~cicsInt(s, "KEYLENGTH", f)
    bad = 0
    if \b~generic then bad = (n = fl~len)~?(0, 26)
    else if n < 0 then bad = 42
    else if n > fl~len then bad = 25
    if bad > 0 then do
      r~cond = "INVREQ"
      r~resp2 = bad
      return
    end
    if b~generic & n < fl~len & (n = 0 | n \= b~klen) then do
      b~klen = n
      moved = .true
    end
  end
  if b~generic & verb == "READPREV" then do
    r~cond = "INVREQ"
    r~resp2 = 24
    return
  end
  ask = rid~left(b~klen)
  if ask \== b~rid~left(b~klen) then moved = .true
  if verb == "READNEXT" then do
    if moved | b~last == "READPREV" | b~key == "" then do
      at = fl~find(ask, b~gteq, b~generic)
      if at = 0 then do
        r~cond = "NOTFND"
        r~resp2 = 80
        return
      end
    end
    else do
      at = fl~find(b~key, .true, .false)
      if at > 0 & b~last == "READNEXT" then if fl~keyAt(at) == b~key then at = at + 1
    end
  end
  else select
    when ask == all then at = fl~records~items
    when \moved & b~last == "READPREV" then do
      at = fl~find(b~key, .true, .false)
      if at = 0 then at = fl~records~items + 1
      at = at - 1
    end
    otherwise do
      /* the other direction, or straight behind STARTBR: a record with just this key */
      at = fl~find(ask, .false, .false)
      if at = 0 then do
        r~cond = "NOTFND"
        r~resp2 = 80
        return
      end
    end
  end
  if at < 1 | at > fl~records~items then do
    r~cond = "ENDFILE"
    r~resp2 = 90
    return
  end
  b~key = fl~keyAt(at)
  b~rid = b~key
  b~last = verb
  if self~cicsGive(s, fl~records[at], f) then self~cicsCut(r)
  self~deserialize(st, "00"x~copies(self~leadPad(st)) || b~key || self~cicsRest(st, b~key~length), 1)
  self~flushStorage(st)

::method cicsRest
  use arg st, n
  if self~sizeOf(st) <= n then return ""
  return self~image(st)~substr(n + 1)

/* ---- the terminal */
::method cicsTerminal
  use arg s, f, g, r
  verb = s~verb
  how = ""
  do w over "DATAONLY MAPONLY ERASE ERASEAUP FREEKB ALARM FRSET"~makeArray(" ")
    if self~cicsHas(s, w) then how = how w
  end
  select
    when verb == "SEND TEXT" | verb == "SEND" then do
      if self~cicsHas(s, "ERASE") then g~wipe
      g~say("SCREEN", verb || how)
      g~say("SCREEN", "  " || self~dialect~fromRecord(self~cicsBytes(s, "FROM", f))~strip("T"))
    end
    when verb == "SEND CONTROL" | verb == "SEND PAGE" then do
      if self~cicsHas(s, "ERASE") then g~wipe
      g~say("SCREEN", verb || how)
    end
    when verb == "SEND MAP" then do
      map = self~cicsText(s, "MAP", f)~upper
      r~rsrce = map
      g~say("SCREEN", "SEND MAP" map || how)
      bms = self~cicsBms(s, map, f, g)
      if bms \== .nil then do
        self~cicsSendBms(s, bms, f, g)
        return
      end
      if \self~cicsHas(s, "MAPONLY") then do line over self~cicsFields(self~cicsMapArea(s, f, "FROM"))
        g~say("SCREEN", "  " || line)
      end
      /* the cursor is asked for in the length of a field, which the structure for input has */
      if \self~cicsHas(s, "FROM") & s~area \== .nil then do
        nm = s~area~parts[1]~name
        ip = self~lookupAny(f, nm~left(nm~length - 1)"I")
        if ip \== .nil then do line over self~cicsFields(self~resolveRef(s~areaIn, f))
          if line~left(9) == "cursor at" then g~say("SCREEN", "  " || line)
        end
      end
      if self~cicsHas(s, "CURSOR") then if \s~opts["CURSOR"]~isA(.String) then g~say("SCREEN", "  cursor at position" self~cicsInt(s, "CURSOR", f))
    end
    when verb == "RECEIVE" then do
      if \g~receive then self~refuse("CICS_NO_INPUT", "EXEC CICS RECEIVE waits for the terminal, and the text of the region has no INPUT left")
      self~cicsSetEib(f, "EIBAID", self~dialect~fromStorage(g~aidByte(g~aid)))
      g~say("SCREEN", "RECEIVE:" g~aid "'"g~text"'")
      if self~cicsHas(s, "INTO") then if self~cicsGive(s, self~dialect~toRecord(g~text), f) then r~cond = "LENGERR"
    end
    otherwise do
      map = self~cicsText(s, "MAP", f)~upper
      r~rsrce = map
      if \g~receive then self~refuse("CICS_NO_INPUT", "EXEC CICS RECEIVE MAP("map") waits for the terminal, and the text of the region has no INPUT left")
      self~cicsSetEib(f, "EIBAID", self~dialect~fromStorage(g~aidByte(g~aid)))
      what = ""
      do nm over g~fields~allIndexes~sort
        what = what nm"='"g~fields[nm]"'"
      end
      g~say("SCREEN", "RECEIVE MAP" map":" g~aid || what)
      if g~aid == "CLEAR" then g~wipe
      bms = self~cicsBms(s, map, f, g)
      if bms \== .nil then do
        self~cicsReceiveBms(s, bms, f, g, r)
        return
      end
      if g~fields~items = 0 | "CLEAR PA1 PA2 PA3"~wordPos(g~aid) > 0 then do
        r~cond = "MAPFAIL"
        return
      end
      self~cicsFill(self~cicsMapArea(s, f, "INTO"), g~fields, map)
    end
  end

/* the map from the BMS source of its map set, or .nil when that is not among the members */
::method cicsBms
  use arg s, map, f, g
  name = map
  if self~cicsHas(s, "MAPSET") then name = self~cicsText(s, "MAPSET", f)~upper
  if \g~mapSets~hasIndex(name) then do
    text = self~members[name]
    if text == .nil then return .nil
    if \.PlBms~isSource(text) then return .nil
    g~mapSets[name] = .PlBms~new(text)
  end
  b = g~mapSets[name]
  if b~problem \== "" then self~refuse("CICS", "the map set" name":" b~problem)
  if b~maps[map] == .nil then self~refuse("CICS", "EXEC CICS" s~verb": the map set" name "has no map" map)
  return b~maps[map]

/* The data of the symbolic map go to their places on the screen, whatever the names in the structure are:  */
/* a field whose data begin with X'00' has none, and shows its INITIAL (nothing new with DATAONLY)          */
::method cicsSendBms
  use arg s, m, f, g
  d = self~dialect
  dataOnly = self~cicsHas(s, "DATAONLY")
  bytes = ""
  if \self~cicsHas(s, "MAPONLY") then do
    st = self~cicsMapArea(s, f, "FROM")
    raw = self~rawBytes(st)
    bytes = raw[1]
    if raw[2]~pos("0") > 0 then do
      self~note("CICS_MAP_UNSET", "EXEC CICS SEND MAP("m~name"): some of the structure was never given a value. It is taken as X'00', no data; the real program sends what lay in storage. Clear the map first")
      bytes = bytes~bitAnd(raw[2]~translate("FF00"x, "10"))
    end
    if bytes~length < m~size then self~refuse("CICS", "EXEC CICS SEND MAP("m~name"): the map has" m~size "bytes, and the structure" bytes~length)
  end
  sc = g~screen
  if self~cicsHas(s, "ERASE") then do
    g~wipe
    sc~fit(max(24, m~rows), max(80, m~cols))
  end
  if \dataOnly then do fd over m~fields
    if fd~name == "" then sc~put(fd~row, fd~col, fd~initial)
  end
  cursor = ""
  more = .array~new
  do p over m~fieldPlaces
    fd = p[2]
    data = ""
    if bytes \== "" then do
      one = bytes~substr(p[3] + 1, 3 + m~attrs~length + fd~length)
      if one~left(2) == "FFFF"x then cursor = p[1]
      data = one~substr(4 + m~attrs~length)
      if data~left(1) == "00"x then data = ""
      over = one~substr(3, 1)
      said = ""
      if over \== "00"x then said = "attribute '"d~fromStorage(over)"'"
      do i = 1 to m~attrs~length
        x = one~substr(3 + i, 1)
        if x \== "00"x then said = said m~attrs~subchar(i)"='"d~fromStorage(x)"'"
      end
      if said \== "" then more~append(p[1] said~strip)
    end
    else over = "00"x
    old = g~onScreen[p[1]]
    if over \== "00"x then look = d~fromStorage(over)
    else if dataOnly & old \== .nil then look = old[2]
    else look = self~bmsLook(fd)
    if data \== "" then shown = d~fromStorage(data)
    else if dataOnly then do
      if over == "00"x then iterate
      shown = (old == .nil)~?("", old[1])
    end
    else shown = fd~initial
    if data == "" then shown = shown~left(fd~length)
    g~onScreen[p[1]] = .array~of(shown, look)
    dark = ("<(*)%_@'"~pos(look) > 0)
    if dark & shown~translate(" ", "00"x)~strip \== "" then more~append(p[1] "is dark and not seen: '"shown~translate(" ", "00"x)~strip("T")"'")
    sc~put(p[4], p[5], (dark)~?(" "~copies(fd~length), shown))
    if cursor == "" then if fd~attrb~wordPos("IC") > 0 & \dataOnly then ic = p[1]
  end
  do line over sc~shown
    g~say("SCREEN", line)
  end
  do line over more
    g~say("SCREEN", "  " || line)
  end
  if self~cicsHas(s, "CURSOR") then if \s~opts["CURSOR"]~isA(.String) then do
    g~say("SCREEN", "  cursor at position" self~cicsInt(s, "CURSOR", f))
    return
  end
  if cursor == "" then if var("ic") then cursor = ic
  if cursor \== "" then g~say("SCREEN", "  cursor at" cursor)

/* the attribute byte, as a character, of the operand ATTRB */
::method bmsLook
  use arg fd
  a = fd~attrb
  /* columns: unprotected, numeric, protected, autoskip; rows: normal, bright, dark; each with and without FSET */
  col = 3
  if a~wordPos("UNPROT") > 0 then col = 1
  if a~wordPos("NUM") > 0 then col = 2
  if a~wordPos("ASKIP") > 0 then col = 4
  if a~wordPos("PROT") > 0 then col = 3
  if col = 3 & a~wordPos("PROT") = 0 then col = 1
  row = 1
  if a~wordPos("BRT") > 0 then row = 2
  if a~wordPos("DRK") > 0 then row = 3
  table = .array~of(" &-0" || "AJ/1", "HQY8" || "IRZ9", "<*%@" || "()_'")
  return table[row]~subchar(col + (a~wordPos("FSET") > 0) * 4)

/* What the user has typed goes into the symbolic map, with its length, and what the program sent with the */
/* modified data tag on (FSET) comes back too; all else is X'00'                                            */
::method cicsReceiveBms
  use arg s, m, f, g, r
  d = self~dialect
  sent = .directory~new
  known = .directory~new
  do p over m~fieldPlaces
    known[p[1]] = 1
    was = g~onScreen[p[1]]
    look = self~bmsLook(p[2])
    if was \== .nil then look = was[2]
    if g~fields~hasIndex(p[1]) then do
      v = g~fields[p[1]]
      if " ADEHI<(&JMNQR*)"~pos(look) = 0 then self~refuse("CICS", "the region has an input for the field" p[1]", and the field is protected: the user cannot type into it")
      if v~length > p[2]~length then self~refuse("CICS", "the region has" v~length "characters for the field" p[1]", which has room for" p[2]~length)
      sent[p[1]] = v
      g~onScreen[p[1]] = .array~of(v, look)
      g~screen~put(p[4], p[5], v~left(p[2]~length))
    end
    else if was \== .nil then if "AEI(JNR)/VZ_159'"~pos(look) > 0 then sent[p[1]] = was[1]~changeStr("00"x, "")
  end
  do k over g~fields~allIndexes~sort
    if \known~hasIndex(k) then self~refuse("CICS", "the region has an input for the field" k", and the map" m~name "has no field of that name")
  end
  if sent~items = 0 | "CLEAR PA1 PA2 PA3"~wordPos(g~aid) > 0 then do
    r~cond = "MAPFAIL"
    return
  end
  st = self~cicsMapArea(s, f, "INTO")
  room = self~sizeOf(st)
  if room < m~size then self~refuse("CICS", "EXEC CICS RECEIVE MAP("m~name"): the map has" m~size "bytes, and the structure" room)
  out = .mutableBuffer~new("00"x~copies(m~size))
  do p over m~fieldPlaces
    if \sent~hasIndex(p[1]) then iterate
    v = sent[p[1]]
    fd = p[2]
    out~replaceAt(v~length~d2c(2), p[3] + 1, 2)
    how = fd~justify
    if how == "" & fd~attrb~wordPos("NUM") > 0 then how = "RIGHT ZERO"
    pad = (how~wordPos("ZERO") > 0 | (how~wordPos("RIGHT") > 0 & how~wordPos("BLANK") = 0))~?("0", " ")
    if how~wordPos("RIGHT") > 0 then v = v~right(fd~length, pad)
    else v = v~left(fd~length, pad)
    out~replaceAt(d~toRecord(v), p[3] + 4 + m~attrs~length, fd~length)
  end
  self~deserialize(st, "00"x~copies(self~leadPad(st)) || out~string || self~cicsRest(st, m~size), 1)
  self~flushStorage(st)

/* the structure of a map: FROM or INTO, or the name of the map with O or I */
::method cicsMapArea
  use arg s, f, name
  if self~cicsHas(s, name) then return self~cicsPlace(s, name, f)
  if s~area == .nil then self~refuse("CICS", "EXEC CICS" s~verb "needs" name "when MAP is not written as a string")
  nm = s~area~parts[1]~name
  if self~lookupAny(f, nm) == .nil then self~refuse("CICS", "EXEC CICS" s~verb": the structure" nm "of the map is not declared. It comes with %INCLUDE of the map set (--include NAME=FILE)")
  st = self~resolveRef(s~area, f)
  if \st~isA(.PlStruct) then self~refuse("CICS", "EXEC CICS" s~verb":" nm "is no structure")
  return st

/* the members of a map: NAMEL, NAMEF or NAMEA, NAMEI or NAMEO */
::method cicsFields
  use arg st
  lv = .array~new
  self~leaves(st, lv)
  out = .array~new
  attr = ""
  cursor = ""
  do one over lv
    nm = one~name
    nm = nm~substr(nm~lastPos(".") + 1)
    if nm~pos("(") > 0 then nm = nm~left(nm~pos("(") - 1)
    if nm~left(5) == "DFHMS" | nm == "*" | nm~length < 2 then iterate
    kind = nm~right(1)
    base = nm~left(nm~length - 1)
    if one~unionOf \== .nil then self~refreshUnion(one)
    if one~v == .nil & one~overlay == .nil & one~bad == .nil then iterate
    select
      when kind == "L" & one~t~kind == "FIXED" then if self~load(one)~v = -1 then cursor = base
      when kind == "A" | kind == "F" then do
        b = self~image(one)
        if b~strip("B", "00"x) \== "" then attr = self~dialect~fromRecord(b)
      end
      when kind == "O" | kind == "I" then do
        b = self~image(one)
        if b~strip("B", "00"x) == "" then do
          if attr \== "" then out~append(base "attribute '"attr"'")
        end
        else out~append(base "= '"self~dialect~fromRecord(b)~changeStr("00"x, " ")~strip("T")"'" || (attr == "")~?("", " attribute '"attr"'"))
        attr = ""
      end
      otherwise nop
    end
  end
  if cursor \== "" then out~append("cursor at" cursor)
  return out

::method cicsFill
  use arg st, fields, map
  lv = .array~new
  self~leaves(st, lv)
  used = .directory~new
  do one over lv
    nm = one~name
    nm = nm~substr(nm~lastPos(".") + 1)
    if nm~pos("(") > 0 then self~refuse("UNSUPPORTED", "EXEC CICS RECEIVE MAP("map"): an array in the map is not supported")
    if nm~left(5) == "DFHMS" | nm == "*" then do
      self~cicsByte(one, "")
      iterate
    end
    kind = nm~right(1)
    base = nm~left(nm~length - 1)
    v = .nil
    do k over .array~of(base, nm)
      if fields~hasIndex(k) then do
        v = fields[k]
        used[k] = 1
      end
    end
    select
      when kind == "L" then do
        n = 0
        if v \== .nil then n = v~length
        self~store(one, .PlVal~new(n, .PlType~fixed("BIN", 15, 0)))
      end
      when kind == "I" & v \== .nil then self~cicsByte(one, self~dialect~toRecord(v~left(self~sizeOf(one))))
      otherwise self~cicsByte(one, "")
    end
  end
  self~flushStorage(st)
  do k over fields~allIndexes~sort
    if \used~hasIndex(k) then self~refuse("CICS", "the region has an input for the field" k", and the map" map "has no" k || "I")
  end

/* bytes into one variable, X'00' for what is missing */
::method cicsByte
  use arg one, bytes
  n = self~sizeOf(one)
  self~deserialize(one, bytes || "00"x~copies(n - bytes~length), 1)

/* ---- queues */
::method cicsQueues
  use arg s, f, g, r
  verb = s~verb~word(1)
  td = (s~verb~word(2) == "TD")
  name = self~cicsText(s, self~cicsHas(s, "QNAME")~?("QNAME", "QUEUE"), f)
  r~rsrce = name
  q = g~queue(td, name)
  if verb == "WRITEQ" then do
    data = self~cicsBytes(s, "FROM", f)
    if td then do
      g~queueFor(td, name)~append(data)
      return
    end
    if self~cicsHas(s, "REWRITE") then do
      if q == .nil then do
        r~cond = "QIDERR"
        return
      end
      i = self~cicsInt(s, "ITEM", f)
      if i < 1 | i > q~items then do
        r~cond = "ITEMERR"
        return
      end
      q[i] = data
      return
    end
    q = g~queueFor(td, name)
    q~append(data)
    self~cicsNum(s, "ITEM", q~items, f)
    self~cicsNum(s, "NUMITEMS", q~items, f)
    return
  end
  if q == .nil then do
    r~cond = (td & verb == "READQ")~?("QZERO", "QIDERR")
    return
  end
  if verb == "DELETEQ" then do
    g~dropQueue(td, name)
    return
  end
  if td then do
    if q~items = 0 then r~cond = "QZERO"
    else if self~cicsGive(s, q~delete(1), f) then r~cond = "LENGERR"
    return
  end
  if self~cicsHas(s, "ITEM") then i = self~cicsInt(s, "ITEM", f)
  else i = g~cursor(name) + 1
  if i < 1 | i > q~items then do
    r~cond = "ITEMERR"
    return
  end
  g~setCursor(name, i)
  self~cicsNum(s, "NUMITEMS", q~items, f)
  if self~cicsGive(s, q[i], f) then r~cond = "LENGERR"

/* ---- the rest */
::method cicsOther
  use arg s, f, g, r
  verb = s~verb
  select
    when verb == "ASKTIME" then do
      g~clock = self~clock
      self~cicsSetEib(f, "EIBTIME", "0" || g~time)
      self~cicsSetEib(f, "EIBDATE", g~date)
      self~cicsNum(s, "ABSTIME", g~absTime, f)
    end
    when verb == "FORMATTIME" then do
      if \self~cicsHas(s, "ABSTIME") then self~refuse("CICS", "EXEC CICS FORMATTIME needs ABSTIME")
      parse value g~partsOf(self~cicsInt(s, "ABSTIME", f)) with yy +4 mm +2 dd +2 hms +6 . +3 ddd .
      ds = ""
      if self~cicsHas(s, "DATESEP") then ds = s~opts["DATESEP"]~isA(.String)~?("/", "?")
      if ds == "?" then ds = self~cicsText(s, "DATESEP", f)
      ts = ""
      if self~cicsHas(s, "TIMESEP") then ts = s~opts["TIMESEP"]~isA(.String)~?(":", "?")
      if ts == "?" then ts = self~cicsText(s, "TIMESEP", f)
      y2 = yy~right(2)
      self~cicsPut(s, "YYYYMMDD", yy || ds || mm || ds || dd, f)
      self~cicsPut(s, "YYMMDD", y2 || ds || mm || ds || dd, f)
      self~cicsPut(s, "DDMMYYYY", dd || ds || mm || ds || yy, f)
      self~cicsPut(s, "DDMMYY", dd || ds || mm || ds || y2, f)
      self~cicsPut(s, "MMDDYYYY", mm || ds || dd || ds || yy, f)
      self~cicsPut(s, "MMDDYY", mm || ds || dd || ds || y2, f)
      self~cicsPut(s, "YYYYDDD", yy || ds || ddd, f)
      self~cicsPut(s, "YYDDD", y2 || ds || ddd, f)
      self~cicsPut(s, "TIME", hms~left(2) || ts || hms~substr(3, 2) || ts || hms~right(2), f)
      self~cicsNum(s, "DAYOFWEEK", (date("B", yy || mm || dd, "S") + 1) // 7, f)
      self~cicsNum(s, "DAYOFMONTH", dd % 1, f)
      self~cicsNum(s, "MONTHOFYEAR", mm % 1, f)
      self~cicsNum(s, "YEAR", yy % 1, f)
    end
    when verb == "SYNCPOINT" then do
          /* it ends the browses and gives up the record read with UPDATE */
      g~held = .directory~new
      g~browses = .directory~new
      if self~cicsHas(s, "ROLLBACK") then g~rollback
      else g~commit
      self~sqlSync(self~cicsHas(s, "ROLLBACK"), s, f)
      self~dliTaskEnd(\self~cicsHas(s, "ROLLBACK"))
    end
    when verb == "ASSIGN" then do nm over s~opts~allIndexes
      if "RESP RESP2 NOHANDLE"~wordPos(nm) > 0 then iterate
      self~cicsPut(s, nm, g~assigned(nm), f)
    end
    when verb == "ADDRESS" then do
      if self~cicsHas(s, "EIB") then self~store(self~cicsPlace(s, "EIB", f), .PlVal~new(self~lookupAny(f, "DFHEIBLK"), .PlType~other("PTR")))
      if self~cicsHas(s, "COMMAREA") then self~store(self~cicsPlace(s, "COMMAREA", f), .PlVal~new((self~cicsArea == .nil)~?("NULL", self~cicsArea), .PlType~other("PTR")))
    end
    when verb == "GETMAIN" then do
      n = self~cicsInt(s, self~cicsHas(s, "FLENGTH")~?("FLENGTH", "LENGTH"), f)
      if n < 1 then do
        r~cond = "LENGERR"
        return
      end
      fill = "00"x
      if self~cicsHas(s, "INITIMG") then fill = self~toChar(self~scalar(self~ev(s~opts["INITIMG"], f)))~left(1)
      st = self~byteStorage("GETMAIN", n)
      st~v = fill~copies(n)
      self~heap[st] = 1
      self~store(self~cicsPlace(s, "SET", f), .PlVal~new(st, .PlType~other("PTR")))
    end
    when verb == "FREEMAIN" then do
      if self~cicsHas(s, "DATAPOINTER") then st = self~scalar(self~ev(s~opts["DATAPOINTER"], f))~v
      else self~refuse("UNSUPPORTED", "EXEC CICS FREEMAIN is supported with DATAPOINTER only")
      if st~isA(.String) then r~cond = "INVREQ"
      else if self~heap[st] == .nil | st~freed = 1 then r~cond = "INVREQ"
      else st~freed = 1
    end
    when verb == "START" then do
      data = ""
      if self~cicsHas(s, "FROM") then data = self~cicsBytes(s, "FROM", f)
      tr = self~cicsText(s, "TRANSID", f)
      r~rsrce = tr
      g~started~append(.array~of(tr, data))
      g~say("SCREEN", "START TRANSID" tr "'" || self~dialect~fromRecord(data) || "': it is written down and not run")
    end
    when verb == "RETRIEVE" then do
      if g~startData == .nil then r~cond = "ENDDATA"
      else do
        data = self~dialect~toRecord(g~startData)
        g~startData = .nil
        if self~cicsGive(s, data, f) then r~cond = "LENGERR"
      end
    end
    when verb == "WRITE OPERATOR" then do
      t = self~cicsText(s, "TEXT", f)
      if self~cicsHas(s, "TEXTLENGTH") then t = t~left(self~cicsInt(s, "TEXTLENGTH", f))
      g~say("SCREEN", "OPERATOR:" t)
    end
    /* alone in the region: nobody else holds anything, and time does not pass */
    when verb == "ENQ" | verb == "DEQ" | verb == "DELAY" then nop
    otherwise self~refuse("CICS", "EXEC CICS" verb "is not carried out")
  end

/* ------------------------------------------------------------ a file */
::class PlCicsFile public
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"
::attribute records
::attribute start
::attribute len
::method init
  expose records start len
  use arg start, len, records = .nil
  if records == .nil then records = .array~new

::method keyAt
  expose records start len
  use arg i
  return records[i]~substr(start, len)

/* the place of the record with this key, of the first at or behind it, or of the first that begins with it; 0 for none */
::method find
  expose records
  use arg key, gteq, generic
  do i = 1 to records~items
    k = self~keyAt(i)
    if generic then k = k~left(key~length)
    if k == key then return i
    if k >> key then do
      if gteq then return i
      return 0
    end
  end
  return 0

::method insert
  expose records start len
  use arg rec
  key = rec~substr(start, len)
  at = 0
  do i = 1 to records~items
    if self~keyAt(i) >> key then leave
    at = i
  end
  if at = 0 then records~insert(rec, .nil)
  else records~insert(rec, at)

::method copy
  expose records start len
  return .PlCicsFile~new(start, len, records~copy)

/* ---------------------------------------------------------- the region */
/* Made from a text, one thing a line; # begins a remark.                       */
/*   TRANSID PAY1             the transaction the user types first              */
/*   TERMID T001   USERID U   APPLID A   SYSID S   NETNAME N   OPID O           */
/*   COMMAREA 'text'          what the first task is given                      */
/*   STARTDATA 'text'         what RETRIEVE gives                               */
/*   FILE CUSTMAS 1,5         a file, its key at column 1, 5 long; a third number */
/*                            is the length its records are filled up to         */
/*   REC text                 a record of it, the rest of the line as it stands */
/*   QUEUE NAME   ITEM text   a temporary storage queue and what is in it       */
/*   PROGRAM NAME  TRANS PAY2 NAME   which program a transaction begins with    */
/*   INPUT ENTER              the user presses a key: ENTER CLEAR PA1 PF3 ...   */
/*   FIELD NAME 'text'        and has filled in this field of the map           */
/*   TEXT 'text'              and has typed this on an empty screen             */
::class PlCicsRegion public
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"
::attribute problem
::attribute files        -- name: a PlCicsFile
::attribute browses      -- of the task, also below LINK: file and REQID, and where the browse stands
::attribute held         -- of the task: by file, the key of the record read with UPDATE
::attribute programs     -- name: its source
::attribute started      -- (transaction, data) of EXEC CICS START
::attribute startData
::attribute lines        -- what the terminal showed and got
::attribute log          -- every command
::attribute transid
::attribute later        -- the transaction that a RETURN of this task has named
::attribute termid
::attribute task
::attribute aid
::attribute fields
::attribute text
::attribute clock
::attribute abcode
::attribute screen       -- what stands on the terminal, a PlBmsScreen; for maps whose BMS source is given
::attribute onScreen     -- by field: (what was sent, its attribute byte as a character)
::attribute mapSets      -- by name: a PlBms
::attribute level        -- 1 for the first program of a task, more below LINK

::method init
  expose problem files browses programs started startData lines log transid termid task aid fields text clock abcode level,
         ts td reads inputs inputAt facts trans firstArea fresh saved source done stopAt armAt code
  use arg source = ""
  code = .nil
  programs = .directory~new
  done = 0
  stopAt = 0
  armAt = -1
  self~restart

/* The text is in the code of this machine. Where records are EBCDIC (--ebcdic) what the text says of them   */
/* must be too, and then the keys have the order of EBCDIC, letters before digits. Everything begins anew.    */
::method inRecordsOf
  expose code
  use arg dialect
  code = .nil
  if dialect~ebcdicRecords then code = dialect
  self~restart

/* everything as the text has it; the programs stay */
::method restart
  expose problem files browses programs started startData lines log transid termid task aid fields text clock abcode level,
         ts td reads inputs inputAt facts trans firstArea fresh saved source code
  problem = ""
  files = .directory~new
  browses = .directory~new
  self~held = .directory~new
  started = .array~new
  startData = .nil
  self~screen = .PlBmsScreen~new
  self~onScreen = .directory~new
  self~mapSets = .directory~new
  lines = .array~new
  log = .array~new
  transid = "TRAN"
  termid = "T001"
  task = 0
  aid = "ENTER"
  fields = .directory~new
  text = ""
  clock = "20000101000000000"
  abcode = ""
  level = 1
  ts = .directory~new
  td = .directory~new
  reads = .directory~new
  inputs = .array~new
  inputAt = 0
  trans = .directory~new
  firstArea = .nil
  fresh = .false
  saved = .nil
  facts = .directory~new
  facts["APPLID"] = "REXXCICS"
  facts["USERID"] = "CICSUSER"
  facts["SYSID"] = "CICS"
  facts["NETNAME"] = "T001"
  facts["OPID"] = ""
  fl = .nil
  pad = 0
  q = .nil
  in = .nil
  n = 0
  do line over source~makeArray("0A"x)
    n = n + 1
    if line~strip == "" | line~strip~left(1) == "#" then iterate
    line = line~strip("L")
    parse var line key rest
    key = key~upper
    select
      when key == "TRANSID" then transid = rest~strip
      when key == "TERMID" then do
        termid = rest~strip
        facts["NETNAME"] = termid
      end
      when facts~hasIndex(key) then facts[key] = rest~strip
      when key == "COMMAREA" then firstArea = self~quoted(rest)
      when key == "STARTDATA" then startData = self~quoted(rest)
      when key == "FILE" then do
        parse var rest nm from "," size "," long
        if \from~strip~datatype("W") | \size~strip~datatype("W") then return self~bad(n, "FILE name start,length of the key")
        fl = .PlCicsFile~new(from~strip, size~strip)
        files[nm~upper] = fl
        if \(long~strip == "" | long~strip~datatype("W")) then return self~bad(n, "FILE name start,length of the key,length of the records")
        pad = 0
        if long~strip \== "" then pad = long~strip
      end
      when key == "REC" then do
        if fl == .nil then return self~bad(n, "REC stands behind a FILE")
        rest = rest~left(max(pad, rest~length))
        if code \== .nil then rest = code~toRecord(rest)
        fl~insert(rest)
      end
      when key == "QUEUE" then do
        q = .array~new
        ts[rest~strip] = q
      end
      when key == "ITEM" then do
        if q == .nil then return self~bad(n, "ITEM stands behind a QUEUE")
        if code \== .nil then rest = code~toRecord(rest)
        q~append(rest)
      end
      when key == "TRANS" then trans[rest~word(1)] = rest~word(2)~upper
      when key == "INPUT" then do
        in = .directory~new
        in~aid = rest~strip~upper
        if in~aid == "" then in~aid = "ENTER"
        if self~aidByte(in~aid) == "" then return self~bad(n, "'"in~aid"' is no key: ENTER, CLEAR, PA1 to PA3, PF1 to PF24")
        in~fields = .directory~new
        in~text = ""
        inputs~append(in)
      end
      when key == "FIELD" | key == "TEXT" then do
        if in == .nil then return self~bad(n, key "stands behind an INPUT")
        if key == "TEXT" then in~text = self~quoted(rest)
        else do
          parse var rest nm rest
          in~fields[nm~upper] = self~quoted(rest)
        end
      end
      otherwise return self~bad(n, "'"key"' is not known")
    end
  end

::method bad
  expose problem
  use arg n, what
  problem = "line" n":" what
  return ""

::method quoted
  use arg t
  t = t~strip
  if t~length > 1 & t~left(1) == "'" & t~right(1) == "'" then return t~substr(2, t~length - 2)~changeStr("''", "'")
  return t

/* ---- a dialogue: task after task, until the user presses no more keys */
/* stop and arm are for a bench: the statement of the whole dialogue to pause before, and the one behind */
/* which breakpoints hold. The statements of linked programs are not counted                            */
::method converse
  expose inputs inputAt transid trans firstArea fresh aid fields text task lines level clock browses abcode done stopAt armAt
  use arg engine, source, input = "", stop = 0, arm = (-1)
  done = 0
  stopAt = stop
  if stop = 0 then stopAt = engine~pauseAtStep
  armAt = arm
  clock = engine~clock
  area = .nil
  if firstArea \== .nil then area = engine~dialect~toRecord(firstArea)
  out = ""
  notes = .array~new
  aid = "ENTER"
  fields = .directory~new
  text = transid
  fresh = .true
  do forever
    task = task + 1
    level = 1
    self~later = ""
    self~held = .directory~new
    abcode = ""
    browses = .directory~new
    self~commit
    what = ""
    if area \== .nil then what = ", COMMAREA of" area~length "byte(s)"
    self~say("SCREEN", "--- task" task", transaction" transid", key" aid || what)
    prog = source
    if trans~hasIndex(transid) then prog = self~sourceOf(trans[transid])
    if prog == .nil then do
      self~say("SCREEN", "--- the program" trans[transid] "of transaction" transid "is not given")
      leave
    end
    at = lines~items
    r = self~program(engine, prog, area, input)
    out = out || r["output"]
    do n over r["notes"]
      notes~append(n)
    end
    e = engine~cicsEnd
    if r["outcome"] == "PAUSED" then leave
    if r["outcome"] \== "RETURN" then do
      self~rollback
      engine~sqlTaskEnd(.false)
      engine~dliTaskEnd(.false)
      if r["outcome"] == "CONDITION" & e \== .nil then self~say("SCREEN", "--- abend" e~code)
      leave
    end
    self~commit
    engine~sqlTaskEnd(.true)
    engine~dliTaskEnd(.true)
    next = self~later
    if next == "" then do
      if inputAt < inputs~items then self~say("SCREEN", "--- the dialogue is over," inputs~items - inputAt "input(s) not used")
      leave
    end
    transid = next
    area = .nil
    if e \== .nil then area = e~bytes
    if inputAt >= inputs~items then do
      self~say("SCREEN", "--- the terminal waits; the next key begins transaction" transid)
      leave
    end
    self~take
    fresh = .true
  end
  r["output"] = out || (out == "" | out~right(1) == "0A"x)~?("", "0A"x) || lines~makeString("L", "0A"x)
  r["notes"] = notes
  r["cics"] = lines
  r["steps"] = done
  return r

/* one program and those it gives control to with XCTL */
::method program
  expose browses level done stopAt armAt
  use arg engine, source, area, input = ""
  do forever
    if level = 1 then do
      engine~pauseAtStep = 0
      if stopAt > done then engine~pauseAtStep = stopAt - done
      engine~armAfter = -1
      if armAt >= done then engine~armAfter = armAt - done
    end
    engine~cicsHost = self
    engine~cicsArea = .nil
    if area \== .nil then engine~cicsArea = engine~cicsStorage(area, "the COMMAREA")
    r = engine~run(source, input)
    if level = 1 then done = done + r["steps"]
    e = engine~cicsEnd
    if r["outcome"] \== "RETURN" | e == .nil then leave
    if e~how \== "XCTL" then leave
    self~say("LOG", "XCTL to" e~program)
    source = self~sourceOf(e~program)
    area = e~bytes
  end
  return r

/* EXEC CICS LINK: the answer says how the program ended, and the COMMAREA as it left it */
::method link
  expose level
  use arg engine, name, bytes
  sub = engine~class~new
  sub~dialect = engine~dialect
  sub~clock = engine~clock
  sub~sqlHost = engine~sqlHost
  sub~dliHost = engine~dliHost
  outer = .false
  if sub~dliHost \== .nil then do
    outer = sub~dliHost~kept
    sub~dliHost~kept = .true
  end
  do m over engine~members~allIndexes
    sub~members[m] = engine~members[m]
  end
  level = level + 1
  if level > 20 then engine~refuse("CICS", "EXEC CICS LINK goes 20 levels down")
  first = .nil
  if bytes \== .nil then first = bytes
  r = self~program(sub, self~sourceOf(name), bytes)
  if sub~dliHost \== .nil then sub~dliHost~kept = outer
  level = level - 1
  back = .directory~new
  back~how = "RETURN"
  back~bytes = first
  if sub~cicsArea \== .nil then back~bytes = sub~cicsArea~recBytes
  if r["output"] \== "" then self~say("SCREEN", "SYSPRINT of" name":" r["output"])
  do n over r["notes"]
    self~say("LOG", "note in" name":" n)
  end
  select
    when r["outcome"] == "CONDITION" then do
      back~how = "ABEND"
      back~code = "ASRA"
      back~why = r["what"]
      if sub~cicsEnd \== .nil then back~code = sub~cicsEnd~code
    end
    when r["outcome"] \== "RETURN" then do
      back~how = "REFUSE"
      back~code = r["code"]
      back~line = r["line"]
      back~why = r["what"]
    end
    otherwise nop
  end
  return back

::method sourceOf
  expose programs
  use arg name
  return programs[name]

/* the input that began the task is there for the first RECEIVE; the next waits for the next key */
::method receive
  expose fresh inputs inputAt
  if fresh then do
    fresh = .false
    return .true
  end
  if inputAt >= inputs~items then return .false
  self~take
  return .true

::method take
  expose inputs inputAt aid fields text
  inputAt = inputAt + 1
  aid = inputs[inputAt]~aid
  fields = inputs[inputAt]~fields
  text = inputs[inputAt]~text

/* ERASE, and the key CLEAR */
::method wipe
  self~screen~clear
  self~onScreen = .directory~new

::method say
  expose lines log
  use arg what, line
  log~append(line)
  if what == "SCREEN" then lines~append(line)

/* ---- recovery: files and queues as they were at the last syncpoint */
::method commit
  expose files ts td saved
  saved = .array~of(self~copyOf(files), self~copyOf(ts), self~copyOf(td))

::method rollback
  expose files ts td saved
  if saved == .nil then return
  files = self~copyOf(saved[1])
  ts = self~copyOf(saved[2])
  td = self~copyOf(saved[3])

::method copyOf
  use arg d
  n = .directory~new
  do k over d~allIndexes
    n[k] = d[k]~copy
  end
  return n

/* ---- queues */
::method queue
  expose ts td
  use arg isTd, name
  if isTd then return td[name]
  return ts[name]
::method queueFor
  expose ts td
  use arg isTd, name
  d = ts
  if isTd then d = td
  if d[name] == .nil then d[name] = .array~new
  return d[name]
::method dropQueue
  expose ts td reads
  use arg isTd, name
  if isTd then td~remove(name)
  else do
    ts~remove(name)
    reads~remove(name)
  end
::method cursor
  expose reads
  use arg name
  if reads[name] == .nil then return 0
  return reads[name]
::method setCursor
  expose reads
  use arg name, i
  reads[name] = i

::method assigned
  expose facts abcode transid trans
  use arg name
  if name == "ABCODE" then return abcode
  if name == "PROGRAM" then return (trans~hasIndex(transid))~?(trans[transid], "MAIN")
  return facts[name]

/* ---- time: milliseconds since the beginning of 1900 */
::method time
  expose clock
  return clock~substr(9, 6)
::method date
  expose clock
  y = clock~left(4)
  return (y % 100 - 19) || y~right(2) || date("D", clock~left(8), "S")~right(3, "0")
::method absTime
  expose clock
  h = clock~substr(9, 2) * 3600 + clock~substr(11, 2) * 60 + clock~substr(13, 2)
  return ((date("B", clock~left(8), "S") - date("B", "19000101", "S")) * 86400 + h) * 1000 + clock~substr(15, 3)
/* YYYYMMDDHHMMSSmmm and the day of the year */
::method partsOf
  use arg n
  days = n % 86400000
  ms = n // 86400000
  sec = ms % 1000
  d = date("S", days + date("B", "19000101", "S"), "B")
  return d || (sec % 3600)~right(2, "0") || (sec // 3600 % 60)~right(2, "0") || (sec // 60)~right(2, "0") || (ms // 1000)~right(3, "0") || date("D", d, "S")~right(3, "0")

/* ---- tables */
::method condNames
  return "ERROR RDATT WRBRK EOF EODS EOC INBFMH ENDINPT NONVAL NOSTART TERMIDERR FILENOTFOUND NOTFND DUPREC DUPKEY INVREQ IOERR NOSPACE NOTOPEN ENDFILE ILLOGIC LENGERR QZERO SIGNAL QBUSY ITEMERR PGMIDERR TRANSIDERR ENDDATA INVTSREQ EXPIRED RETPAGE RTEFAIL RTESOME TSIOERR MAPFAIL INVERRTERM INVMPSZ IGREQID OVERFLOW INVLDC NOSTG JIDERR QIDERR"
::method condCode
  use arg name
  if name == "NORMAL" then return 0
  if name == "DSIDERR" then name = "FILENOTFOUND"
  n = self~condNames~wordPos(name)
  if n > 0 then return n
  select case name
    when "SYSIDERR" then return 53
    when "ISCINVREQ" then return 54
    when "ENQBUSY" then return 55
    when "NOTAUTH" then return 70
    when "SUPPRESSED" then return 72
    when "ROLLEDBACK" then return 82
    when "DISABLED" then return 84
    otherwise return -1
  end
::method knows
  use arg name
  return (self~condCode(name) > 0)
::method abendCode
  use arg cond
  c = .directory~new
  c["ERROR"] = "AEIA"
  c["FILENOTFOUND"] = "AEIL"
  c["NOTFND"] = "AEIM"
  c["DUPREC"] = "AEIN"
  c["INVREQ"] = "AEIP"
  c["ENDFILE"] = "AEIT"
  c["ILLOGIC"] = "AEIU"
  c["LENGERR"] = "AEIV"
  c["QZERO"] = "AEIW"
  c["ITEMERR"] = "AEIZ"
  c["PGMIDERR"] = "AEI0"
  c["ENDDATA"] = "AEI2"
  c["MAPFAIL"] = "AEI9"
  c["QIDERR"] = "AEYH"
  if c[cond] == .nil then return "AEI?"
  return c[cond]
/* the six bytes of EIBRCODE: what they are depends on the group of the command */
::method returnCode
  use arg fn, cond
  if cond == "NORMAL" | fn == "" then return "00"x~copies(6)
  select case fn~left(2)
    when "06" then t = "FILENOTFOUND:01 ILLOGIC:02 INVREQ:08 ENDFILE:0F NOTFND:81 DUPREC:82 LENGERR:E1"
    when "08" then t = "QZERO:01 QIDERR:02 INVREQ:E0 LENGERR:E1"
    when "0A" then t = "ITEMERR:01 QIDERR:02 INVREQ:20 LENGERR:E1"
    when "0E" then t = "PGMIDERR:01 INVREQ:E0 LENGERR:E1"
    when "10" then t = "ENDDATA:01 INVREQ:FF LENGERR:E1"
    when "18" then t = "INVREQ:01 MAPFAIL:04 LENGERR:E1"
    otherwise t = "INVREQ:E0 LENGERR:E1"
  end
  do w over t~makeArray(" ")
    parse var w a ":" x
    if a == cond then return x~x2c || "00"x~copies(5)
  end
  return "00"x~copies(6)
::method functionCode
  use arg verb
  f = .directory~new
  do w over "HANDLE_CONDITION:0204 HANDLE_AID:0206 ASSIGN:0208 IGNORE_CONDITION:020A PUSH_HANDLE:020C POP_HANDLE:020E ADDRESS:0202 RECEIVE:0402 SEND:0404 READ:0602 WRITE:0604 REWRITE:0606 DELETE:0608 UNLOCK:060A STARTBR:060C READNEXT:060E READPREV:0610 ENDBR:0612 RESETBR:0614 WRITEQ_TD:0802 READQ_TD:0804 WRITEQ_TS:0A02 READQ_TS:0A04 DELETEQ_TS:0A06 GETMAIN:0C02 FREEMAIN:0C04 LINK:0E02 XCTL:0E04 RETURN:0E08 ABEND:0E0C ASKTIME:1002 DELAY:1004 START:1008 RETRIEVE:100A ENQ:1204 DEQ:1206 SYNCPOINT:1602 RECEIVE_MAP:1802 SEND_MAP:1804 SEND_TEXT:1806 SEND_CONTROL:1812 FORMATTIME:4A04"~makeArray(" ")
    parse var w k ":" v
    f[k] = v
  end
  k = verb~translate("_", " ")
  if f[k] == .nil then return ""
  return f[k]
/* the byte a 3270 sends for a key */
::method aidByte
  use arg name
  k = "ENTER:7D CLEAR:6D PA1:6C PA2:6E PA3:6B PF1:F1 PF2:F2 PF3:F3 PF4:F4 PF5:F5 PF6:F6 PF7:F7 PF8:F8 PF9:F9 PF10:7A PF11:7B PF12:7C PF13:C1 PF14:C2 PF15:C3 PF16:C4 PF17:C5 PF18:C6 PF19:C7 PF20:C8 PF21:C9 PF22:4A PF23:4B PF24:4C"
  do w over k~makeArray(" ")
    parse var w a ":" x
    if a == name then return x~x2c
  end
  return ""
/* DFHAID and the commoner names of DFHBMSCA, for %INCLUDE when the host gives no such member */
::method member class
  use arg name, text = .nil
  if text \== .nil then do
    if \.PlBms~isSource(text) then return text
    b = .PlBms~new(text)
    if b~problem \== "" then return .array~of(b~problem)
    return b~plText
  end
  if name == "DFHAID" then return "DCL DFHENTER CHAR(1) STATIC INIT('7D'X), DFHCLEAR CHAR(1) STATIC INIT('6D'X), DFHPA1 CHAR(1) STATIC INIT('6C'X), DFHPA2 CHAR(1) STATIC INIT('6E'X), DFHPA3 CHAR(1) STATIC INIT('6B'X)," ||,
    self~keys || ";"
  if name == "DFHBMSCA" then return "DCL DFHBMASK CHAR(1) STATIC INIT('0'), DFHBMUNP CHAR(1) STATIC INIT(' '), DFHBMUNN CHAR(1) STATIC INIT('&'), DFHBMPRO CHAR(1) STATIC INIT('-'), DFHBMBRY CHAR(1) STATIC INIT('H'), DFHBMDAR CHAR(1) STATIC INIT('<')," ||,
    "DFHBMFSE CHAR(1) STATIC INIT('A'), DFHBMPRF CHAR(1) STATIC INIT('/'), DFHBMASF CHAR(1) STATIC INIT('1'), DFHBMASB CHAR(1) STATIC INIT('8'), DFHUNIMD CHAR(1) STATIC INIT('I');"
  return .nil
::method keys class
  r = self~new
  t = ""
  do i = 1 to 24
    t = t || (i = 1)~?("", ", ") || "DFHPF" || i "CHAR(1) STATIC INIT('" || r~aidByte("PF" || i)~c2x || "'X)"
  end
  return t

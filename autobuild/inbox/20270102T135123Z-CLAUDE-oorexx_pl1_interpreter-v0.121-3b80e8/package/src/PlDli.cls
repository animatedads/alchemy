/* PlDli.cls - DL/I calls of a PL/I program, CALL PLITDLI(count, function,     */
/* PCB, I/O area, SSAs ...), and hierarchical databases in memory for them.    */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.6).                            */
/*                                                                             */
/* PlDli belongs to PlEngine: it takes the call apart and fills the I/O area   */
/* and the PCB. PlDliDatabases holds the databases and the PCBs and carries    */
/* out the call. A host sets e~dliHost; the main procedure then gets one       */
/* POINTER for each PCB, in the order of the text.                             */
/*                                                                             */
/* From IBM's documentation: the form of the call, of the PCB mask and of the  */
/* SSA, what GN gives after GB, when GB and when GE, FIRST, LAST and HERE.     */
/* Also the position after a call that found nothing, and how long a hold      */
/* lasts. Since v0.120 messages: the length of a segment for PLITDLI, QC and QD   */
/* from IMS Application Programming: Transaction Manager; the I/O PCB, QE and QH */
/* from pages on the web. From what I know of IMS and have not read up: F, L and V in detail.  */
::options digits 80 novalue error
::requires "PlRuntime.cls"

/* ------------------------------------------------ reading: for PlParser */
/* EXEC DLI, from IBM's EXEC DLI Commands for CICS and IMS: the commands, their options and what the DIB holds */
::class PlDliReader public mixinclass Object
::method dliStmt
  use arg text
  n = self~node("EXEC")
  n~lang = "DLI"
  sub = self~class~new("0A"x~copies(n~line - 1) || text, .nil, self~dialect)
  got = sub~dliOptions
  if got~isA(.String) then self~fail("EXEC DLI" got)
  n~verb = got~verb
  n~opts = got~given
  n~segs = got~segs
  return n

/* the command is the whole source of this parser: a directory, or a text that says what is wrong */
::method dliOptions
  o = .directory~new
  o~given = .directory~new
  o~segs = .array~new
  verb = self~word
  if verb == "GET" then do
    verb = word("? GU GN", "UNIQUE NEXT"~wordPos(self~word) + 1)
    if verb == "GN" & self~isId("IN") then do
      self~word
      if self~word \== "PARENT" then return "GET NEXT IN is followed by PARENT"
      verb = "GNP"
    end
  end
  k = "INSERT REPLACE DELETE SCHEDULE TERMINATE CHECKPOINT"~wordPos(verb)
  if k > 0 then verb = word("ISRT REPL DLET SCHD TERM CHKP", k)
  o~verb = verb
  select case verb
    when "GU", "GN", "GNP" then do
      tops = "PCB KEYFEEDBACK FEEDBACKLEN INTO SEGLENGTH"
      each = "INTO SEGLENGTH WHERE FIELDLENGTH KEYS KEYLENGTH LOCKED LOCKCLASS SETPARENT"
    end
    when "ISRT", "LOAD" then do
      tops = "PCB"
      each = "FROM SEGLENGTH WHERE FIELDLENGTH KEYS KEYLENGTH"
    end
    when "REPL", "DLET" then do
      tops = "PCB"
      each = "FROM SEGLENGTH"
    end
    when "SCHD" then tops = "PSB SYSSERVE NODHABEND"
    when "TERM", "ROLB", "ROLL" then tops = ""
    when "CHKP" then tops = "ID"
    when "SYMCHKP" then tops = "ID AREA1 AREA2 AREA3 AREA4 AREA5 AREA6 AREA7 LENGTH1 LENGTH2 LENGTH3 LENGTH4 LENGTH5 LENGTH6 LENGTH7"
    when "XRST" then tops = "ID MAXLENGTH AREA1 AREA2 AREA3 AREA4 AREA5 AREA6 AREA7 LENGTH1 LENGTH2 LENGTH3 LENGTH4 LENGTH5 LENGTH6 LENGTH7"
    when "ACCEPT" then tops = "STATUSGROUP"
    when "REFRESH" then tops = "DBQUERY"
    otherwise return (verb == "")~?("has no command", verb "is not supported")
  end
  if "GU GN GNP ISRT LOAD REPL DLET"~wordPos(verb) = 0 then each = .nil
  seg = .nil
  codes = ""
  do while \self~atEof
    w = self~word
    if w == "" then return verb": '" || self~found || "' stands where an option is expected"
    if w == "USING" then iterate
    if each \== .nil then do
      if "FIRST LAST CURRENT"~wordPos(w) > 0 then do
        codes = codes || word("F L V", "FIRST LAST CURRENT"~wordPos(w))
        iterate
      end
      if w == "SEGMENT" then do
        seg = .directory~new
        seg~codes = codes
        codes = ""
        self~needOp("(")
        if self~isOp("(") then seg~nameIn = self~expression
        else do
          seg~nameIn = .nil
          seg~segName = self~word
        end
        self~needOp(")")
        o~segs~append(seg)
        iterate
      end
    end
    to = o~given
    if seg \== .nil & "PCB KEYFEEDBACK FEEDBACKLEN"~wordPos(w) = 0 then do
      if each~wordPos(w) = 0 then return verb": the option" w "of a SEGMENT is not supported"
      to = seg
    end
    else if tops~wordPos(w) = 0 then return verb": the option" w "is not supported" || (each \== .nil)~?(" before the first SEGMENT", "")
    if to~hasIndex(w) then return verb": the option" w "is given twice"
    select
      when "LOCKED SETPARENT SYSSERVE NODHABEND DBQUERY"~wordPos(w) > 0 then to[w] = .true
      when w == "PSB" then do
        self~needOp("(")
        if self~isOp("(") then to[w] = self~expression
        else to[w] = self~word
        self~needOp(")")
      end
      when w == "WHERE" then do
        self~needOp("(")
        got = self~dliWhere
        if got~isA(.String) then return verb":" got
        to[w] = got
        self~needOp(")")
      end
      when w == "FIELDLENGTH" then do
        self~needOp("(")
        to[w] = .array~new
        do until \self~isOp(",")
          if to[w]~items > 0 then self~needOp(",")
          to[w]~append(self~expression)
        end
        self~needOp(")")
      end
      otherwise
        self~needOp("(")
        to[w] = self~expression
        self~needOp(")")
    end
  end
  if codes \== "" then return verb": FIRST, LAST and CURRENT stand before the SEGMENT they belong to"
  return o

/* field operator value, joined by AND and OR: an array of (field, operator, value, connector behind it) */
::method dliWhere
  out = .array~new
  do forever
    nm = self~word
    if nm == "" then return "WHERE has a field of the segment before each operator, and '" || self~found || "' stands there"
    op = ""
    do t over "^= >= <= = > <"~makeArray(" ")
      if op == "" then if self~isOp(t) then do
        self~needOp(t)
        op = t
      end
    end
    if op == "" then do
      k = "EQ NE GT LT GE LE"~wordPos(self~word)
      if k = 0 then return "WHERE(" || nm "is followed by an operator"
      op = word("= ^= > < >= <=", k)
    end
    v = self~primary
    c = ""
    if self~isOp("&") | self~isOp("*") | self~isId("AND") then c = "&"
    if self~isOp("|") | self~isOp("+") | self~isId("OR") then c = "|"
    out~append(.array~of(nm, op, v, c))
    if c == "" then return out
    if self~word == "" then do t over "& * | +"~makeArray(" ")
      if self~isOp(t) then do
        self~needOp(t)
        leave
      end
    end
  end

/* ------------------------------------------------- running: for PlEngine */
::class PlDli public mixinclass Object
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"
::attribute dliHost unguarded      -- the databases; .nil: there are none
::attribute dliLog unguarded       -- what was called: (line, function, database, SSAs, status, segment)
::attribute dliPcbs unguarded      -- the PCBs of this run as storage

::method dliBegin
  self~dliLog = .array~new
  self~dliPcbs = .array~new
  if self~dliHost == .nil then return
  self~dliHost~begin
  do p over self~dliHost~pcbs
    self~dliPcbs~append(self~cicsStorage(self~dliMask(p), "the PCB of" p~dbname))
  end

/* what the program sent to terminals; its end is the last sync point */
::method dliSent
  use arg well
  if self~dliHost == .nil then return .array~new
  if well then self~dliHost~sent
  else self~dliHost~unsent
  return self~dliHost~replies

/* the bytes of a PCB mask */
::method dliMask
  use arg p
  d = self~dialect
  /* the terminal, two reserved, the status, and of a message: date 00yydddF, time hhmmsstF, number, MOD, user */
  if p~isAlt then return d~toRecord(p~lterm~left(8) || "  " || p~status)
  if p~isIo & p~message == .nil then return d~toRecord(p~lterm~left(8) || "  " || p~status) || "00"x~copies(20)
  if p~isIo then do
    c = self~clock
    day = date("D", c~left(8), "S")
    stamp = ("00" || c~substr(3, 2) || day~right(3, "0") || "F")~x2c || (c~substr(9, 7) || "F")~x2c
    return d~toRecord(p~lterm~left(8) || "  " || p~status) || stamp || self~binBytes(p~number, 4) || d~toRecord(" "~copies(16))
  end
  key = p~key
  return d~toRecord(p~dbname~left(8) || p~level~right(2, "0") || p~status~left(2) || p~procopt~left(4)) || self~binBytes(0, 4) ||,
    d~toRecord(p~segname~left(8)) || self~binBytes(key~length, 4) || self~binBytes(p~segments, 4) || key || "00"x~copies(p~keylen - key~length)

/* a pointer to each PCB for the main procedure */
::method dliArgs
  use arg proc
  n = proc~params~items
  /* a program of EXEC DLI names its PCBs by numbers, and a CICS program is given none */
  if n = 0 then do
    if self~cicsHost \== .nil then return .nil
    self~prepareBlock(proc)
    do d over proc~decls
      if d~name == "DLZDIB" then return .nil
    end
  end
  if n \= self~dliPcbs~items then self~refuse("DLI", proc~names[1] "has" n "parameter(s) and the PSB has" self~dliPcbs~items "PCB(s): the main procedure gets a POINTER to each")
  return self~dliPcbs~copy

::method dliCall
  use arg name, argNodes, f
  if self~dialect~subsetG then self~refuse("FLAVOUR", "CALL" name": AS/400 PL/I has no DL/I")
  if self~dliHost == .nil then self~refuse("DLI", "CALL" name": this program needs hierarchical databases, and none were given. pl1.rex --dli FILE makes them from a text; a program that uses the engine sets dliHost")
  if argNodes == .nil then argNodes = .array~new
  if argNodes~items < 3 then self~refuse("DLI", "CALL" name "needs the count of the parameters behind it, a function and a PCB")
  count = self~intOf(self~ev(argNodes[1], f))
  if count < 2 | count > argNodes~items - 1 then self~refuse("DLI", "CALL" name": the count says" count "and" argNodes~items - 1 "parameter(s) stand behind it. IMS would take what lies in storage")
  if count < argNodes~items - 1 then self~note("DLI_COUNT", "CALL" name": the count says" count "and" argNodes~items - 1 "parameters stand behind it: the last are not seen by DL/I")
  func = self~toChar(self~scalar(self~ev(argNodes[2], f)))~left(4)~strip
  buf = self~dliPcbOf(argNodes[3], f)
  at = 0
  do i = 1 to self~dliPcbs~items
    if self~dliPcbs[i] == buf then at = i
  end
  if at = 0 then self~refuse("DLI", "CALL" name": the third argument points to no PCB")
  pcb = self~dliHost~pcbs[at]
  area = .nil
  if count >= 3 then do
    if argNodes[4]~kind \== "REF" then self~refuse("DLI", "CALL" name": the I/O area must be a variable")
    area = self~resolveRef(argNodes[4], f)
  end
  ssas = .array~new
  do i = 5 to count + 1
    n = argNodes[i]
    if n~kind == "REF" then do
      st = self~resolveRef(n, f)
      b = self~image(st)
      if st~isA(.PlVar) then if st~t~kind == "CHAR" & st~t~varying = 1 then b = self~dialect~toRecord(self~load(st)~v)
      ssas~append(b)
    end
    else ssas~append(self~dialect~toRecord(self~toChar(self~scalar(self~ev(n, f)))))
  end
  data = ""
  if (pcb~isIo | pcb~isAlt) & "ISRT PURG CHNG"~wordPos(func) > 0 then do
    if area == .nil & func \== "PURG" then self~refuse("DLI", func "needs an I/O area")
    if area \== .nil then data = self~dliSegment(func, area)
  end
  else if "ISRT REPL DLET"~wordPos(func) > 0 then do
    if area == .nil then self~refuse("DLI", func "needs an I/O area")
    data = self~image(area)
  end
  r = self~dliHost~call(func, pcb, data, ssas, self~dialect)
  if r~isA(.String) then self~refuse("DLI", "CALL" name"("func"):" r)
  if r~data \== .nil then do
    if area == .nil then self~refuse("DLI", func "needs an I/O area")
    self~notConstant(area, func "cannot store into it")
    room = self~sizeOf(area)
    if r~data~length > room then self~refuse("DLI", func "brings" r~data~length "byte(s) of" pcb~segname", and the I/O area" area~name "has" room": what lies behind it would be overwritten")
    self~bytesInto(area, r~data, room, func)
  end
  if r~newMessage == 1 then do i = 1 to self~dliPcbs~items
    /* the positions in the databases went with the sync point */
    if \self~dliHost~pcbs[i]~isIo then self~dliPcbs[i]~recBytes = self~dliMask(self~dliHost~pcbs[i])
  end
  buf~recBytes = self~dliMask(pcb)
  shown = ""
  do b over ssas
    shown = shown self~dialect~fromRecord(b)~strip("T")
  end
  self~dliLog~append(.array~of(self~cur~line, func, pcb~dbname, shown~strip, pcb~status, pcb~segname))
  if pcb~status \== "  " & "GE GB GA GK II QC QD"~wordPos(pcb~status) = 0 then self~note("DLI_STATUS", func "on" pcb~dbname "was given the status" pcb~status":" self~dliHost~meaning(pcb~status))

/* ---- EXEC DLI. What comes back: .nil, or a jump to the label of EXEC CICS HANDLE ABEND */
::method dliExec
  use arg s, f
  verb = s~verb
  who = "EXEC DLI" verb
  host = self~dliHost
  if self~dialect~subsetG then self~refuse("FLAVOUR", "EXEC DLI" verb": AS/400 PL/I has no DL/I")
  if host == .nil then self~refuse("DLI", who": this program needs hierarchical databases, and none were given. pl1.rex --dli FILE makes them from a text; a program that uses the engine sets dliHost")
  online = (self~cicsHost \== .nil)
  if "SCHD TERM"~wordPos(verb) > 0 then do
    if \online then self~refuse("DLI", who "belongs to a program that runs under CICS: in a batch region the PSB is there from the beginning, and this program was given no CICS region")
    st = "  "
    if verb == "SCHD" then do
      if host~psb \== "" then st = "TC"
      else do
        nm = s~opts["PSB"]
        if nm == .nil then self~refuse("DLI", who "needs PSB(name)")
        if \nm~isA(.String) then nm = self~toChar(self~scalar(self~ev(nm, f)))~strip
        host~psb = nm
      end
    end
    else if host~psb == "" then st = "TG"
    else self~dliTaskEnd(.true)
    self~dliLog~append(.array~of(self~cur~line, verb, "", "", st, ""))
    return self~dliDone(s, f, st, .nil)
  end
  if online & host~psb == "" then return self~dliDone(s, f, "TH", .nil)
  if "CHKP SYMCHKP XRST ROLB ROLL ACCEPT REFRESH"~wordPos(verb) > 0 then do
    if online then if "ACCEPT REFRESH"~wordPos(verb) = 0 then self~refuse("DLI", who "belongs to a batch program; under CICS it is EXEC DLI TERM or EXEC CICS SYNCPOINT")
    select
      when verb == "CHKP" | verb == "SYMCHKP" then do
        if s~opts["ID"] == .nil then self~refuse("DLI", who "needs ID")
        host~commit
        host~forget
      end
      when verb == "XRST" then do
        /* an ordinary start: the area of the checkpoint id is given back blank */
        n = s~opts["ID"]
        if n \== .nil then if n~kind == "REF" then do
          st = self~resolveRef(n, f)
          if st~isA(.PlVar) then self~store(st, .PlVal~new("", .PlType~char(0)))
        end
        self~note("DLI_RESTART", who": the program is taken to begin at its beginning. A start from a checkpoint is not modelled")
      end
      when verb == "ROLB" | verb == "ROLL" then host~rollback
      otherwise nop
    end
    self~dliLog~append(.array~of(self~cur~line, verb, "", "", "  ", ""))
    if verb == "ROLL" then self~dliAbend("U0778", "EXEC DLI ROLL backs the changes out and ends the program", s~line)
    return self~dliDone(s, f, "  ", .nil)
  end
  /* the PCB: under CICS with DBCTL only those of databases are counted, in a batch region all */
  list = .array~new
  do p over host~pcbs
    if \online | \(p~isIo | p~isAlt) then list~append(p)
  end
  pcb = .nil
  if s~opts["PCB"] \== .nil then do
    n = self~intOf(self~ev(s~opts["PCB"], f))
    if n < 1 | n > list~items then self~refuse("DLI", who": PCB("n"), and the PSB has" list~items "PCB(s)" || (online)~?(" of databases", ""))
    pcb = list[n]
    if pcb~isIo | pcb~isAlt then self~refuse("DLI", who": PCB("n") is not the PCB of a database. In a batch region the I/O PCB is counted too, and the first database has PCB(2)")
  end
  else do p over list
    if pcb == .nil then if \(p~isIo | p~isAlt) then pcb = p
  end
  if pcb == .nil then self~refuse("DLI", who": the PSB has no PCB of a database")
  d = self~dialect
  ssas = .array~new
  types = .array~new
  do g over s~segs
    nm = g~segName
    if g~nameIn \== .nil then nm = self~toChar(self~scalar(self~ev(g~nameIn, f)))~strip
    t = host~typeOf(pcb~db, nm)
    if t == .nil then self~refuse("DLI", who": the database" pcb~dbname "has no segment" nm)
    types~append(t)
  end
  n = s~segs~items
  data = ""
  select
    when verb == "REPL" | verb == "DLET" then do
      if n = 0 then self~refuse("DLI", who "needs SEGMENT and FROM")
      if verb == "DLET" & n > 1 then self~refuse("DLI", who "takes one SEGMENT: what is below it goes with it")
      if pcb~held \== .nil then do x over pcb~held
        mine = .nil
        do i = 1 to n
          if types[i] == x~type then mine = s~segs[i]
        end
        if mine \== .nil then do
          data = data || self~dliFrom(mine, x~type, who, f)
        end
        else do
          data = data || x~data
          if verb == "REPL" then ssas~append(d~toRecord(x~type~name~left(8) || "*N"))
        end
      end
      do t over types
        ssas~append(d~toRecord(t~name~left(9)))
      end
      func = verb
    end
    when verb == "ISRT" | verb == "LOAD" then do
      if n = 0 then self~refuse("DLI", who "needs SEGMENT and FROM")
      first = 0
      do i = 1 to n
        has = (s~segs[i]["FROM"] \== .nil)
        if has & first = 0 then first = i
        if first > 0 & \has then self~refuse("DLI", who": the segment" types[i]~name "stands below one that is inserted and has no FROM")
        if has then data = data || self~dliFrom(s~segs[i], types[i], who, f)
      end
      if first = 0 then self~refuse("DLI", who "needs FROM with the last SEGMENT")
      do i = 1 to n
        self~dliSsa(ssas, s~segs[i], types[i], (i = first & first < n)~?("D", ""), i, who, f)
      end
      func = "ISRT"
    end
    otherwise
      if verb == "GU" & n = 0 then self~refuse("DLI", "EXEC DLI GU needs at least one SEGMENT")
      do i = 1 to n
        self~dliSsa(ssas, s~segs[i], types[i], (i < n & s~segs[i]["INTO"] \== .nil)~?("D", ""), i, who, f)
      end
      func = "GH" || verb~substr(2)
  end
  r = host~call(func, pcb, data, ssas, d)
  if r~isA(.String) then self~refuse("DLI", who":" r)
  st = pcb~status
  if verb == "LOAD" & st == "II" then st = "LB"
  if r~data \== .nil & func~left(2) == "GH" then do
    left = r~data
    if n = 0 then self~dliInto(s~opts, left, pcb~segname, who, f)
    else do i = 1 to n
      if left == "" then leave
      if i < n & s~segs[i]["INTO"] == .nil then iterate
      if i = n & "GE GB"~wordPos(st) > 0 then leave
      self~dliInto(s~segs[i], left~left(types[i]~bytes), types[i]~name, who, f)
      left = left~substr(types[i]~bytes + 1)
    end
  end
  do i = 1 to self~dliPcbs~items
    if host~pcbs[i] == pcb then self~dliPcbs[i]~recBytes = self~dliMask(pcb)
  end
  shown = ""
  do b over ssas
    shown = shown d~fromRecord(b)~strip("T")
  end
  self~dliLog~append(.array~of(self~cur~line, verb, pcb~dbname, shown~strip, st, pcb~segname))
  n = s~opts["KEYFEEDBACK"]
  if n \== .nil then do
    if n~kind \== "REF" then self~refuse("DLI", who": KEYFEEDBACK needs a variable")
    area = self~resolveRef(n, f)
    room = self~sizeOf(area)
    if s~opts["FEEDBACKLEN"] \== .nil then room = min(room, self~intOf(self~ev(s~opts["FEEDBACKLEN"], f)))
    if pcb~key~length > room then self~note("DLI_KEY_CUT", who": the concatenated key has" pcb~key~length "bytes and KEYFEEDBACK has room for" room)
    if pcb~key \== "" then self~bytesInto(area, pcb~key~left(min(room, pcb~key~length)), self~sizeOf(area), who)
  end
  return self~dliDone(s, f, st, pcb)

/* the DIB is filled; a status that no program is given ends it */
::method dliDone
  use arg s, f, st, pcb
  if "GA GB GD GE GG GK II LB NI TG"~wordPos(st) = 0 & st \== "  " then do
    host = self~dliHost
    why = "EXEC DLI" s~verb "came to the status" st":" host~meaning(st)
    if self~cicsHost \== .nil then return self~cicsAbend("DH" || st, why, f, s~line)
    self~dliAbend("U1041", why, s~line)
  end
  dib = self~lookupAny(f, "DLZDIB")
  if \dib~isA(.PlStruct) then return .nil
  self~store(dib~kids["DIBSTAT"], .PlVal~new(st, .PlType~char(2)))
  if pcb == .nil then return .nil
  self~store(dib~kids["DIBSEGM"], .PlVal~new(pcb~segname, .PlType~char(pcb~segname~length)))
  self~store(dib~kids["DIBSEGLV"], .PlVal~new(pcb~level~right(2, "0"), .PlType~char(2)))
  if s~opts["KEYFEEDBACK"] \== .nil then self~store(dib~kids["DIBKFBL"], .PlVal~new(pcb~key~length, .PlType~fixed("BIN", 15, 0)))
  return .nil

::method dliAbend
  use arg code, why, line
  self~raiseFinish
  d = .directory~new
  d~outcome = "CONDITION"
  d~ended = "ABEND" code
  d~name = "ABEND" code
  d~oncode = 0
  d~line = line
  d~what = why
  self~endHere(d)

/* the end of a task of CICS, TERM and SYNCPOINT: the PSB is given up */
::method dliTaskEnd
  use arg well
  host = self~dliHost
  if host == .nil then return
  if well then host~commit
  else host~rollback
  host~forget
  host~psb = ""

/* the bytes of a segment out of FROM */
::method dliFrom
  use arg g, t, who, f
  n = g["FROM"]
  if n == .nil then self~refuse("DLI", who": SEGMENT("t~name") needs FROM")
  if n~kind \== "REF" then self~refuse("DLI", who": FROM needs a variable")
  st = self~resolveRef(n, f)
  b = self~image(st)
  if g["SEGLENGTH"] \== .nil then b = b~left(min(b~length, self~intOf(self~ev(g["SEGLENGTH"], f))))
  if b~length < t~bytes then self~refuse("DLI", who": the segment" t~name "has" t~bytes "byte(s), and FROM brings" b~length": what lies behind it would be taken too")
  return b~left(t~bytes)

::method dliInto
  use arg g, data, nm, who, f
  n = g["INTO"]
  if n == .nil then return
  if n~kind \== "REF" then self~refuse("DLI", who": INTO needs a variable")
  st = self~resolveRef(n, f)
  self~notConstant(st, who "cannot store into it")
  room = self~sizeOf(st)
  most = room
  if g["SEGLENGTH"] \== .nil then most = min(room, self~intOf(self~ev(g["SEGLENGTH"], f)))
  if data~length > most then self~refuse("DLI", who "brings" data~length "byte(s) of" nm", and INTO has" most": what lies behind it would be overwritten")
  self~bytesInto(st, data, room, who)

/* one SEGMENT as the SSA that says the same; KEYS is a key for each level down to this one */
::method dliSsa
  use arg ssas, g, t, codes, i, who, f
  d = self~dialect
  codes = codes || g~codes
  if g~hasIndex("LOCKED") | g~hasIndex("LOCKCLASS") then codes = codes || "Q"
  if g~hasIndex("SETPARENT") then codes = codes || "P"
  head = d~toRecord(t~name~left(8) || (codes == "")~?("", "*" || codes))
  if g["KEYS"] \== .nil then do
    if g["WHERE"] \== .nil then self~refuse("DLI", who": SEGMENT("t~name") has KEYS and WHERE: it takes one of them")
    if i > 1 then self~refuse("DLI", who": KEYS is supported with the first SEGMENT only, for it names the levels above it too")
    b = self~dliBytes(g["KEYS"], f)
    if g["KEYLENGTH"] \== .nil then b = b~left(min(b~length, self~intOf(self~ev(g["KEYLENGTH"], f))))
    chain = .array~new
    x = t
    do while x \== .nil
      chain~insert(x, .nil)
      x = x~parent
    end
    at = 1
    do x over chain
      if x~key == .nil then self~refuse("DLI", who": KEYS for" t~name", and the segment" x~name "has no key")
      size = x~fields[x~key][2]
      if at + size - 1 > b~length then self~refuse("DLI", who": KEYS brings" b~length "byte(s), and the keys down to" x~name "have" (at + size - 1))
      if x == t then front = head
      else front = d~toRecord(x~name~left(8))
      ssas~append(front || d~toRecord("(" || x~key~left(8) || "= ") || b~substr(at, size) || d~toRecord(")"))
      at = at + size
    end
    return
  end
  if g["WHERE"] == .nil then do
    ssas~append(head || (codes == "")~?(d~toRecord(" "), ""))
    return
  end
  b = head || d~toRecord("(")
  k = 0
  do q over g["WHERE"]
    k = k + 1
    v = self~dliBytes(q[3], f)
    lens = g["FIELDLENGTH"]
    if lens \== .nil then if lens[k] \== .nil then v = v~left(min(v~length, self~intOf(self~ev(lens[k], f))))
    fd = t~fields[q[1]]
    if fd \== .nil then if fd[2] \= v~length then self~refuse("DLI", who": WHERE(" || q[1] q[2] "...): the field has" fd[2] "byte(s) and the value" v~length)
    b = b || d~toRecord(q[1]~left(8) || q[2]~left(2)) || v || d~toRecord((q[4] == "")~?(")", q[4]))
  end
  ssas~append(b)

::method dliBytes
  use arg n, f
  if n~kind == "REF" then do
    st = self~resolveRef(n, f)
    if st~isA(.PlVar) then if st~t~kind == "CHAR" & st~t~varying = 1 then return self~dialect~toRecord(self~load(st)~v)
    if st~isA(.PlVar) | st~isA(.PlStruct) | st~isA(.PlArray) then return self~image(st)
  end
  return self~dialect~toRecord(self~toChar(self~scalar(self~ev(n, f))))

/* What ISRT, PURG and CHNG on the PCB of a terminal take from the I/O area. A message segment of  */
/* PLITDLI begins with its length in a fullword, which counts two bytes less than there are (IMS,  */
/* Application Programming: Transaction Manager), and two bytes ZZ; the text is what is behind.    */
::method dliSegment
  use arg func, area
  p = self~placeOf(area)
  bm = self~topBytes(p[1], func)
  size = self~sizeOf(area)
  if func == "CHNG" then do
    if size < 8 then self~refuse("DLI", "CHNG takes the name of a terminal in 8 characters, and" area~name "has" size)
    return self~dialect~fromStorage(self~dliPart(bm, p[2], 8, func, area))
  end
  if size < 6 then self~refuse("DLI", func": a message segment has its length, ZZ and a text, and the I/O area" area~name "has" size "byte(s)")
  long = self~dliPart(bm, p[2], 4, func, area)
  if self~dialect~byteOrder == "LITTLE" then long = long~reverse
  long = long~c2d(4) + 2
  if long < 6 then return ""
  if long > size then self~refuse("DLI", func": the length in the first four bytes of" area~name "says that the segment has" long "bytes, and it has" size": IMS would take what lies behind. For PLITDLI it is a fullword (FIXED BIN(31)) that counts two bytes less than the segment has")
  return self~dialect~fromStorage(self~dliPart(bm, p[2] + 6, long - 6, func, area))

::method dliPart
  use arg bm, from, n, func, area
  if bm[2]~substr(from + 1, n)~pos("0") > 0 then self~refuse("UNINITIALIZED", func "takes bytes of" area~name "that were never given a value")
  return bm[1]~substr(from + 1, n)

/* the PCB argument: a pointer, or the structure that is BASED on one */
::method dliPcbOf
  use arg n, f
  if n~kind \== "REF" then return .nil
  if n~ptr \== .nil then return self~scalar(self~ev(n~ptr, f))~v
  thing = self~lookupAny(f, n~parts[1]~name)
  if thing~isA(.PlBased) then do
    if thing~decl~basedRef == .nil then return .nil
    return self~scalar(self~ev(thing~decl~basedRef, thing~frame))~v
  end
  v = self~scalar(self~ev(n, f))
  if v~t~kind \== "PTR" then return .nil
  return v~v

/* ------------------------------------------------------ the databases */
/* Made from a text, one thing a line; # begins a remark.                       */
/*   DBD SCHOOL                     a database; its segments stand under it     */
/*   SEGM COURSE 30                 the root, 30 bytes long                     */
/*   KEY CRSNO 1,4                  its sequence field: column 1, 4 long        */
/*   FIELD TITLE 5,20               a field that an SSA may name                */
/*   SEGM CLASS 12 COURSE           a segment under COURSE                      */
/*   KEY CLNO 1,2 MULTIPLE          a key that may come twice                   */
/*   RULES FIRST                    where a segment without a unique key goes:  */
/*                                  FIRST, LAST (when nothing is said), HERE    */
/*   RULEOF CLASS FIRST             the same, said behind the LOADs             */
/*   IOPCB                          a PCB for CHKP and ROLB                     */
/*   PCB SCHOOL A 20                a PCB of a database with its PROCOPT, and   */
/*                                  KEYLEN where it is more than the keys need  */
/*   ALTPCB TERM02                  a PCB for messages to another terminal;     */
/*                                  without a name it waits for a CHNG          */
/*   MSG TERM01 STOCK 0815          a message from a terminal for the program,  */
/*                                  which begins with the transaction code      */
/*   MSEG more of it                its next segment                            */
/*   LOAD COURSE 0001ALGEBRA        a segment in hierarchical order: it goes    */
/*                                  under the segment above that was last       */
/*   LOADX CLASS F0F1...            the same in hexadecimal                     */
::class PlDliDatabases public
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"
::attribute problem
::attribute pcbs
::attribute dbds
::attribute messages  -- what waits for the program: directories of LTERM and SEGMENTS
::attribute psb       -- under CICS: the PSB that EXEC DLI SCHD has scheduled, or ""
::attribute kept      -- .true while a program that EXEC CICS LINK called runs: it goes on with the positions of its caller
::attribute replies   -- what was sent and is past its sync point: (terminal, the texts of the segments)
::method init
  expose problem pcbs dbds source code
  use arg source = ""
  code = .nil
  self~restart

/* The text is in the code of this machine. Where records are EBCDIC (--ebcdic) what the text says of them   */
/* must be too, and then the keys have the order of EBCDIC, letters before digits. Everything begins anew.    */
::method inRecordsOf
  expose code
  use arg dialect
  code = .nil
  if dialect~ebcdicRecords then code = dialect
  self~restart

/* everything as the text has it */
::method restart
  expose problem pcbs dbds source code messages psb kept
  problem = ""
  psb = ""
  kept = .false
  messages = .array~new
  pcbs = .array~new
  dbds = .directory~new
  db = .nil
  sg = .nil
  last = .nil
  n = 0
  do line over source~makeArray("0A"x)
    n = n + 1
    line = line~strip("L")
    if line~strip == "" | line~left(1) == "#" then iterate
    parse var line key rest
    key = key~upper
    w1 = rest~word(1)~upper
    select
      when key == "DBD" then do
        db = .directory~new
        db~name = w1
        db~types = .array~new
        db~roots = .array~new
        dbds[w1] = db
        sg = .nil
      end
      when key == "SEGM" then do
        if db == .nil then return self~bad(n, "SEGM stands behind a DBD")
        sg = .directory~new
        sg~name = w1
        sg~bytes = rest~word(2)
        if \sg~bytes~datatype("W") then return self~bad(n, "SEGM name length [parent]")
        sg~parent = .nil
        sg~level = 1
        sg~kids = .array~new
        sg~key = .nil
        sg~multiple = .false
        sg~rule = "LAST"
        sg~fields = .directory~new
        if rest~words > 2 then do
          do t over db~types
            if t~name == rest~word(3)~upper then sg~parent = t
          end
          if sg~parent == .nil then return self~bad(n, "the parent" rest~word(3) "is not there")
          sg~level = sg~parent~level + 1
          sg~parent~kids~append(sg)
        end
        else if db~types~items > 0 then return self~bad(n, "a second root: every other segment names its parent")
        db~types~append(sg)
      end
      when key == "KEY" | key == "FIELD" then do
        if sg == .nil then return self~bad(n, key "stands behind a SEGM")
        parse value rest~word(2) with from "," size
        if \from~datatype("W") | \size~datatype("W") then return self~bad(n, key "name start,length")
        if from + size - 1 > sg~bytes then return self~bad(n, w1 "goes over the end of" sg~name)
        sg~fields[w1] = .array~of(from, size)
        if key == "KEY" then do
          sg~key = w1
          sg~multiple = (rest~word(3)~upper == "MULTIPLE")
        end
      end
      when key == "RULES" then do
        if sg == .nil | "FIRST LAST HERE"~wordPos(w1) = 0 then return self~bad(n, "RULES FIRST, LAST or HERE behind a SEGM")
        sg~rule = w1
      end
      when key == "RULEOF" then do
        /* RULES for a segment that is there already: what was loaded stays in its order */
        t = self~typeOf(db, w1)
        if t == .nil | "FIRST LAST HERE"~wordPos(rest~word(2)~upper) = 0 then return self~bad(n, "RULEOF segment FIRST, LAST or HERE")
        t~rule = rest~word(2)~upper
      end
      when key == "MSG" then do
        parse var rest . text
        if w1 == "" | text~strip == "" then return self~bad(n, "MSG terminal text")
        m = .directory~new
        m~lterm = w1
        m~segments = .array~of(text~strip("T"))
        messages~append(m)
      end
      when key == "MSEG" then do
        if messages~items = 0 then return self~bad(n, "MSEG stands behind a MSG")
        messages~lastItem~segments~append(rest~strip("T"))
      end
      when key == "IOPCB" | key == "PCB" | key == "ALTPCB" then do
        p = .directory~new
        p~isAlt = (key == "ALTPCB")
        p~lterm = (key == "ALTPCB")~?(w1, "LTERM001")
        p~fixed = (w1 \== "")
        p~message = .nil
        p~number = 0
        p~out = .nil
        p~isIo = (key == "IOPCB")
        p~dbname = (key == "ALTPCB")~?("ALTPCB", "IOPCB")
        p~db = .nil
        p~procopt = ""
        p~segments = 0
        p~keylen = 0
        if key == "PCB" then do
          p~db = dbds[w1]
          if p~db == .nil then return self~bad(n, "the database" w1 "is not there")
          p~dbname = w1
          p~procopt = rest~word(2)~upper
          if p~procopt == "" then p~procopt = "A"
          p~segments = p~db~types~items
          do t over p~db~types
            k = 0
            s = t
            do while s \== .nil
              if s~key \== .nil then k = k + s~fields[s~key][2]
              s = s~parent
            end
            p~keylen = max(p~keylen, k)
          end
          /* KEYLEN of the PSB may be more than the longest key */
          k = rest~word(3)
          if k \== "" then do
            if \k~datatype("W") then return self~bad(n, "PCB database procopt keylen")
            if k < p~keylen then return self~bad(n, "the longest key of" w1 "has" p~keylen "bytes, and the PCB" k)
            p~keylen = k
          end
        end
        pcbs~append(p)
      end
      when key == "LOAD" | key == "LOADX" then do
        if db == .nil then return self~bad(n, "LOAD stands behind a DBD")
        t = self~typeOf(db, w1)
        if t == .nil then return self~bad(n, "the segment" w1 "is not there")
        parse var rest . data
        if key == "LOADX" then do
          if \data~datatype("X") then return self~bad(n, "LOADX takes hexadecimal digits")
          data = data~space(0)~x2c
        end
        if data~length > t~bytes then return self~bad(n, w1 "has" t~bytes "bytes, and" data~length "are given")
        above = .nil
        if t~parent \== .nil then do
          above = last
          do while above \== .nil
            if above~type == t~parent then leave
            above = above~up
          end
          if above == .nil then return self~bad(n, w1 "has no" t~parent~name "above it")
        end
        if code \== .nil & key == "LOADX" then data = data~left(t~bytes, "40"x)
        data = data~left(t~bytes)
        if code \== .nil & key == "LOAD" then data = code~toRecord(data)
        last = self~newNode(t, data, above)
        if self~insert(db, last, .nil) == "II" then return self~bad(n, w1 "with this key is there already")
      end
      otherwise return self~bad(n, "'"key"' is not known")
    end
  end
  if pcbs~items = 0 then return self~bad(n, "there is no PCB")
  if messages~items > 0 then do
    io = .false
    do p over pcbs
      if p~isIo then io = .true
    end
    if \io then return self~bad(n, "a program with messages has an IOPCB")
  end
  self~begin
  self~commit

::method bad
  expose problem
  use arg n, what
  problem = "line" n":" what
  return ""

/* the PCBs as a program finds them when it starts */
::method begin
  expose pcbs replies waiting taken psb kept
  if kept then return
  psb = ""
  replies = .array~new
  waiting = .array~new     -- replies that wait for the sync point
  taken = 0                -- how many messages the program has got
  do p over pcbs
    p~message = .nil
    p~number = 0
    p~out = .nil
    if p~isAlt & \p~fixed then p~lterm = ""
    p~status = "  "
    p~level = 0
    p~segname = ""
    p~key = ""
    p~cur = .nil         -- the segment behind which the position is; .nil: the beginning
    p~found = .nil       -- the lowest segment that fitted in the last call, for the command codes U and V
    p~parentage = .nil
    p~held = .nil        -- the segments of the last Get Hold call
  end

::method typeOf
  use arg db, name
  do t over db~types
    if t~name == name then return t
  end
  return .nil

::method newNode
  use arg type, data, up
  x = .directory~new
  x~type = type
  x~data = data
  x~up = up
  x~below = .directory~new
  do k over type~kids
    x~below[k~name] = .array~new
  end
  x~gone = .false
  x~before = .nil
  return x

::method keyOf
  use arg x
  t = x~type
  if t~key == .nil then return ""
  return x~data~substr(t~fields[t~key][1], t~fields[t~key][2])

::method twins
  use arg db, type, up
  if up == .nil then return db~roots
  return up~below[type~name]

/* into its twins by the key or the rule; here is the twin of the position for HERE */
::method insert
  use arg db, x, here, how = ""
  t = x~type
  tw = self~twins(db, t, x~up)
  rule = t~rule
  if how \== "" then rule = how
  at = 0
  if t~key \== .nil then do
    k = self~keyOf(x)
    low = 0
    high = 0
    do i = 1 to tw~items
      if self~keyOf(tw[i]) << k then low = i
      if self~keyOf(tw[i]) <<= k then high = i
    end
    if high > low & \t~multiple then return "II"
    at = high
    if rule == "FIRST" then at = low
    if rule == "HERE" then do
      at = low
      do i = low + 1 to high
        if tw[i] == here then at = i - 1
      end
    end
  end
  else select
    when rule == "FIRST" then at = 0
    when rule == "LAST" then at = tw~items
    otherwise do i = 1 to tw~items
      if tw[i] == here then at = i - 1
    end
  end
  if at = 0 then tw~insert(x, .nil)
  else tw~insert(x, at)
  return ""

/* all the segments in hierarchical order */
::method ordered
  use arg db
  out = .array~new
  do x over db~roots
    self~walk(x, out)
  end
  return out
::method walk
  use arg x, out
  out~append(x)
  do k over x~type~kids
    do y over x~below[k~name]
      self~walk(y, out)
    end
  end

::method within
  use arg x, top
  do while x \== .nil
    if x == top then return .true
    x = x~up
  end
  return .false

::method atLevel
  use arg x, n
  do while x \== .nil
    if x~type~level = n then return x
    x = x~up
  end
  return .nil

/* ---- syncpoints */
::method commit
  expose dbds saved
  saved = .directory~new
  do nm over dbds~allIndexes
    a = .array~new
    do x over dbds[nm]~roots
      a~append(self~copyNode(x, .nil))
    end
    saved[nm] = a
  end
::method copyNode
  use arg x, up
  c = self~newNode(x~type, x~data, up)
  do k over x~type~kids
    do y over x~below[k~name]
      c~below[k~name]~append(self~copyNode(y, c))
    end
  end
  return c
::method rollback
  expose dbds saved pcbs
  do nm over dbds~allIndexes
    dbds[nm]~roots = saved[nm]
  end
  self~commit
  self~forget
::method forget
  expose pcbs
  do p over pcbs
    p~cur = .nil
    p~found = .nil
    p~parentage = .nil
    p~held = .nil
  end

/* ---- one call. The answer: DATA for the I/O area or .nil; or a text that says what is refused */
::method call
  expose pcbs messages
  use arg func, p, data, ssas, dialect
  r = .directory~new
  r~data = .nil
  p~status = "  "
  if p~isAlt | (p~isIo & "GU GN ISRT PURG CHNG"~wordPos(func) > 0) then return self~message(func, p, data, ssas, dialect, r)
  if p~isIo then do
    /* IMS: a basic CHKP of a program that gets messages brings the next one, as GU does */
    if messages~items > 0 & func == "CHKP" then return self~message("GU", p, data, ssas, dialect, r)
    select
      when func == "CHKP" | func == "SYNC" then do
        self~commit
        self~forget
      end
      when func == "ROLB" then do
        self~rollback
        self~unsent
        p~out = .nil
      end
      when func == "XRST" then nop
      otherwise return "only GU, GN, ISRT, PURG, CHKP, SYNC, ROLB and XRST are supported on the I/O PCB"
    end
    return r
  end
  hold = .false
  if "GHU GHN GHNP"~wordPos(func) > 0 then do
    hold = .true
    func = "G" || func~substr(3)
  end
  if "GU GN GNP ISRT REPL DLET"~wordPos(func) = 0 then do
    if "CHKP SYNC ROLB XRST ROLL"~wordPos(func) > 0 then return func "needs the I/O PCB"
    p~status = "AD"
    return r
  end
  need = word("G G G I R D", "GU GN GNP ISRT REPL DLET"~wordPos(func))
  if p~procopt~pos("A") = 0 & p~procopt~pos(need) = 0 & \(need == "I" & p~procopt~pos("L") > 0) then do
    p~status = "AM"
    return r
  end
  list = .array~new
  do b over ssas
    s = self~ssa(p~db, dialect, b)
    if s~isA(.String) then do
      if s~length = 2 then do
        p~status = s
        return r
      end
      return s
    end
    list~append(s)
  end
  do i = 1 to list~items
    lower = .nil
    if i > 1 then lower = list[i - 1]~type
    if lower \== .nil then if \self~under(list[i]~type, lower) then do
      p~status = "AC"
      return r
    end
  end
  select
    when func == "ISRT" then self~isrt(p, data, list, r)
    when func == "REPL" | func == "DLET" then self~change(func, p, data, list, r)
    otherwise self~get(func, p, list, hold, r)
  end
  return r

/* ---- messages: GU, GN and ISRT on the I/O PCB, ISRT, PURG and CHNG on an alternate one */
::method message
  expose messages taken waiting
  use arg func, p, data, ssas, dialect, r
  if messages~items = 0 & p~isIo then return func "on the I/O PCB: there are no messages here. MSG terminal text in the text of --dli gives one"
  select
    when func == "GU" & p~isIo then do
      /* a sync point: what was changed stays, what was written is sent (transactions with MODE=SNGL) */
      self~sent
      self~commit
      self~forget
      r~newMessage = 1
      if taken >= messages~items then do
        p~status = "QC"
        p~message = .nil
        return r
      end
      taken = taken + 1
      p~message = messages[taken]
      p~lterm = p~message~lterm
      p~number = taken
      p~turn = 1
      r~data = self~packed(p~message~segments[1], dialect)
    end
    when func == "GN" & p~isIo then do
      if p~message == .nil then p~status = "QE"
      else if p~turn >= p~message~segments~items then p~status = "QD"
      else do
        p~turn = p~turn + 1
        r~data = self~packed(p~message~segments[p~turn], dialect)
      end
    end
    when func == "ISRT" | func == "PURG" then do
      if p~isIo & p~message == .nil then return func "on the I/O PCB before a GU has brought a message: there is no terminal to answer"
      if p~lterm == "" then do
        p~status = "A3"
        return r
      end
      if func == "PURG" then p~out = .nil
      if func == "PURG" & data == "" then return r
      if data == "" then do
        p~status = "QH"
        return r
      end
      if p~out == .nil then do
        p~out = .array~of(p~lterm, .array~new)
        waiting~append(p~out)
      end
      p~out[2]~append(data)
    end
    when func == "CHNG" & p~isAlt then do
      if p~fixed then p~status = "A2"
      else do
        if p~out \== .nil then return "CHNG while a message to" p~lterm "is not ended: PURG ends it"
        p~lterm = data~left(8)~strip~upper
      end
    end
    otherwise p~status = "AD"
  end
  return r

/* a segment as PLITDLI gives it: LLLL, two bytes less than it has, ZZ and the text */
::method packed
  use arg text, dialect
  long = (text~length + 4)~d2c(4)
  if dialect~byteOrder == "LITTLE" then long = long~reverse
  return long || "0000"x || dialect~toRecord(text)

/* the sync point sends what was written; ROLB, and a program that goes wrong, do away with it */
::method sent
  expose waiting replies pcbs
  replies~appendAll(waiting)
  self~unsent
::method unsent
  expose waiting pcbs
  waiting = .array~new
  do p over pcbs
    p~out = .nil
  end

::method under
  use arg type, above
  t = type~parent
  do while t \== .nil
    if t == above then return .true
    t = t~parent
  end
  return .false

/* an SSA taken apart, or a status, or a text */
::method ssa
  use arg db, dialect, bytes
  t = dialect~fromRecord(bytes)
  if t~length < 9 then return "an SSA has" t~length "byte(s), and it has 9 or more"
  s = .directory~new
  s~type = self~typeOf(db, t~left(8)~strip)
  if s~type == .nil then return "AC"
  s~codes = ""
  s~terms = .array~new      -- groups joined by OR, each of (field, operator, value) joined by AND
  i = 9
  if t~subchar(9) == "*" then do
    i = 10
    do while " ("~pos(t~subchar(i)) = 0 & i <= t~length
      c = t~subchar(i)
      if c \== "-" then s~codes = s~codes || c
      if "DFLNPQUV-"~pos(c) = 0 then return "the command code" c "is not supported"
      i = i + 1
    end
  end
  if t~subchar(i) == " " | i > t~length then return s
  if t~subchar(i) \== "(" then return "AJ"
  i = i + 1
  group = .array~new
  do forever
    nm = t~substr(i, 8)~strip
    fd = s~type~fields[nm]
    if fd == .nil then return "AK"
    op = t~substr(i + 8, 2)
    o = self~operator(op)
    if o == "" then return "AJ"
    v = bytes~substr(i + 10, fd[2])
    if i + 10 + fd[2] > t~length then return "AJ"
    group~append(.array~of(nm, o, v, fd))
    i = i + 10 + fd[2]
    c = t~subchar(i)
    i = i + 1
    select
      when c == ")" then do
        s~terms~append(group)
        return s
      end
      when c == "*" | c == "&" then nop
      when c == "+" | c == "|" then do
        s~terms~append(group)
        group = .array~new
      end
      otherwise return "AJ"
    end
  end

::method operator
  use arg op
  op = op~strip~translate("^", "AC"x)
  select
    when op == "=" | op == "EQ" then return "="
    when op == ">=" | op == "=>" | op == "GE" then return ">="
    when op == "<=" | op == "=<" | op == "LE" then return "<="
    when op == ">" | op == "GT" then return ">"
    when op == "<" | op == "LT" then return "<"
    when op == "^=" | op == "=^" | op == "NE" then return "^="
    otherwise return ""
  end

::method fits
  use arg x, s
  if s~terms~items = 0 then return .true
  do group over s~terms
    ok = .true
    do q over group
      v = x~data~substr(q[4][1], q[4][2])
      select case q[2]
        when "=" then y = (v == q[3])
        when ">=" then y = (v >>= q[3])
        when "<=" then y = (v <<= q[3])
        when ">" then y = (v >> q[3])
        when "<" then y = (v << q[3])
        otherwise y = (v \== q[3])
      end
      if \y then ok = .false
    end
    if ok then return .true
  end
  return .false

/* .true: the SSA asks for keys up to a highest one, and the search can stop behind it */
::method bounded
  use arg s
  if s~terms~items \= 1 then return .false
  do q over s~terms[1]
    if q[1] == s~type~key & "= <= <"~wordPos(q[2]) > 0 then return .true
  end
  return .false

/* where the position is now: a segment that was deleted gives place to the one before it */
::method place
  use arg p
  do while p~cur \== .nil
    if \p~cur~gone then leave
    p~cur = p~cur~before
  end
  return p~cur

::method tell
  use arg p, x
  p~level = 0
  p~segname = ""
  p~key = ""
  if x == .nil then return
  p~level = x~type~level
  p~segname = x~type~name
  do while x \== .nil
    p~key = self~keyOf(x) || p~key
    x = x~up
  end

::method get
  use arg func, p, list, hold, r
  p~held = .nil
  all = self~ordered(p~db)
  self~numbers(all)
  cur = self~place(p)
  from = 1
  if func \== "GU" & cur \== .nil then from = cur~no + 1
  top = .nil
  if func == "GNP" then do
    top = p~parentage
    if top \== .nil then if top~gone then top = .nil
    if top == .nil then do
      p~status = "GP"
      self~tell(p, .nil)
      return
    end
    if list~items > 0 then if \self~under(list[list~items]~type, top~type) then do
      p~status = "GP"
      return
    end
  end
  if top \== .nil then from = max(from, top~no + 1)
  at = p~found
  if at \== .nil then if at~gone then at = .nil
  if at == .nil then at = cur
  /* F of a GN or GNP goes back to the first twin below the parent of the position */
  stay = .directory~new
  do s over list
    lv = s~type~level
    if s~codes~pos("F") > 0 & func \== "GU" then do
      if lv > 1 then do
        up = self~atLevel(cur, lv - 1)
        if up == .nil then iterate
        from = all~index(up) + 1
        stay[lv - 1] = up
      end
      else from = 1
    end
    if s~terms~items = 0 & func \== "GU" then do
      /* U holds the segment of this level, V those above it too; one of another type on that level holds nothing */
      do k = 1 to lv
        if s~codes~pos("V") = 0 & (k < lv | s~codes~pos("U") = 0) then iterate
        y = self~atLevel(at, k)
        if y == .nil then iterate
        if y~type == s~type | self~under(s~type, y~type) then stay[k] = y
      end
    end
  end
  /* After a call that found nothing the position can be behind the segments U and V name: it goes back to them */
  low = .nil
  do k over stay~allIndexes
    if low == .nil then low = stay[k]
    else if stay[k]~type~level > low~type~level then low = stay[k]
  end
  if low \== .nil then if from > low~till + 1 then from = low~no + 1
  hit = .nil
  do i = from to all~items
    x = all[i]
    if top \== .nil then if i > top~till then leave
    if list~items > 0 then do
      if x~type \== list[list~items]~type then iterate
      if \self~chain(p~db, x, list) then iterate
      ok = .true
      do k over stay~allIndexes
        if self~atLevel(x, k) \== stay[k] then ok = .false
      end
      if \ok then iterate
    end
    hit = x
    leave
  end
  if hit == .nil then do
    self~miss(func, p, list, all, from, top, stay, r)
    return
  end
  if list~items = 0 & func \== "GU" & cur \== .nil then do
    if hit~type~level < cur~type~level then p~status = "GA"
    else if hit~type~level = cur~type~level & hit~type \== cur~type then p~status = "GK"
  end
  p~cur = hit
  p~found = hit
  path = .array~of(hit)
  out = hit~data
  do j = list~items - 1 to 1 by -1
    if list[j]~codes~pos("D") = 0 then iterate
    up = self~atLevel(hit, list[j]~type~level)
    path~insert(up, .nil)
    out = up~data || out
  end
  if func \== "GNP" then do
    p~parentage = hit
    do s over list
      if s~codes~pos("P") > 0 then p~parentage = self~atLevel(hit, s~type~level)
    end
  end
  if hold then p~held = path
  self~tell(p, hit)
  r~data = out

/* the segment and those above it fit their SSAs */
::method chain
  use arg db, x, list
  do s over list
    y = self~atLevel(x, s~type~level)
    if \self~fits(y, s) then return .false
    first = (s~codes~pos("F") > 0)
    last = (s~codes~pos("L") > 0)
    if first | last then do
      want = .nil
      do w over self~twins(db, y~type, y~up)
        if self~fits(w, s) then do
          want = w
          if first then leave
        end
      end
      if want \== y then return .false
    end
  end
  return .true

/* each segment its number in the hierarchical order, and that of the last segment below it */
::method numbers
  use arg all
  do i = 1 to all~items
    all[i]~no = i
    all[i]~till = i
  end
  do i = all~items to 1 by -1
    u = all[i]~up
    if u \== .nil then u~till = max(u~till, all[i]~till)
  end

/* Nothing was found: GE or GB. The position goes behind the last segment that the search looked at.  */
::method miss
  use arg func, p, list, all, from, top, stay, r
  if func == "GNP" & list~items > 0 then do s over list
    /* an SSA for the parent or above it is a question about what is there: no search, no new position */
    if s~type~level > top~type~level then leave
    if \self~fits(self~atLevel(top, s~type~level), s) then do
      p~status = "GE"
      return
    end
  end
  if func \== "GNP" then p~parentage = .nil
  o = self~seek(p~db, list, top, from, stay)
  data = ""
  if o~deep \== .nil then do s over list
    if s~codes~pos("D") = 0 | s~type~level > o~deep~type~level then iterate
    data = data || self~atLevel(o~deep, s~type~level)~data
  end
  if data \== "" then r~data = data
  if func == "GN" & data == "" then do
    stops = (stay[1] \== .nil)
    if list~items > 0 then if list[1]~type~level = 1 then if self~bounded(list[1]) then stops = .true
    if \stops then do
      p~status = "GB"
      p~cur = .nil
      p~found = .nil
      self~tell(p, .nil)
      return
    end
  end
  p~status = "GE"
  self~arrive(p, all, o, from)
  if o~deep == .nil then p~found = top
  self~tell(p, p~found)

::method arrive
  use arg p, all, o, from
  n = max(o~no, from - 1)
  p~cur = .nil
  if n > 0 then p~cur = all[n]
  p~found = o~deep

/* How far a search without success comes, as IBM's examples have it: where the key is the only one that */
/* can fit, the search ends in the level below; otherwise it goes on with the next twins, and ends       */
/* behind the last of them and its dependents. NO is where it ends, DEEP the last segment that fitted.   */
::method seek
  use arg db, list, top, from, stay
  o = .directory~new
  o~deep = .nil
  o~no = 0
  if list~items = 0 then do
    if top \== .nil then o~no = top~till
    return o
  end
  steps = .array~new
  t = list[list~items]~type
  do while t \== .nil
    if top \== .nil then if t~level <= top~type~level then leave
    e = .directory~new
    e~type = t
    e~ssa = .nil
    do s over list
      if s~type == t then e~ssa = s
    end
    steps~insert(e, .nil)
    t = t~parent
  end
  o~no = self~descend(db, steps, 1, top, from, stay, o)
  return o
::method descend
  use arg db, steps, i, up, from, stay, o
  t = steps[i]~type
  s = steps[i]~ssa
  /* where its twins stand, or would stand */
  n = 0
  if up \== .nil then do
    n = up~no
    do k over up~type~kids
      if k == t then leave
      tw = up~below[k~name]
      if tw~items > 0 then n = tw[tw~items]~till
    end
  end
  only = (stay[t~level] \== .nil)
  do w over self~twins(db, t, up)
    if s \== .nil then if self~bounded(s) then if self~keyOf(w) >> self~highest(s) then leave
    if only then if w \== stay[t~level] then iterate
    n = w~till
    if w~till < from - 1 | (i = steps~items & w~no < from) then iterate
    if s \== .nil then do
      if \self~chain(db, w, .array~of(s)) then iterate
      o~deep = w
    end
    if i = steps~items then iterate
    m = self~descend(db, steps, i + 1, w, from, stay, o)
    if only then return m
    if s \== .nil then if self~single(s) then return m
  end
  return n

/* .true: no second twin can fit this SSA */
::method single
  use arg s
  if s~codes~pos("F") > 0 | s~codes~pos("L") > 0 then return .true
  if s~terms~items \= 1 | s~type~multiple then return .false
  do q over s~terms[1]
    if q[1] == s~type~key & q[2] == "=" then return .true
  end
  return .false

::method highest
  use arg s
  h = .nil
  do q over s~terms[1]
    if q[1] == s~type~key & "= <= <"~wordPos(q[2]) > 0 then do
      if h == .nil then h = q[3]
      else if h >> q[3] then h = q[3]
    end
  end
  return h

::method isrt
  use arg p, data, list, r
  p~held = .nil
  cur = self~place(p)
  if list~items = 0 then do
    p~status = "AH"
    return
  end
  last = list[list~items]
  if last~terms~items > 0 then do
    p~status = "AJ"
    return
  end
  /* D: a path of segments goes in, from that level down */
  above = .array~new
  from = list~items
  do j = 1 to list~items
    if list[j]~codes~pos("D") > 0 then do
      from = j
      leave
    end
  end
  do j = from to list~items
    if list[j]~terms~items > 0 then do
      p~status = "AJ"
      return
    end
    if j > from then if list[j]~type~parent \== list[j - 1]~type then do
      p~status = "AC"
      return
    end
  end
  up = .nil
  parent = list[from]~type~parent
  if parent \== .nil then do
    if from = 1 then do
      /* no parent is named: that of the position */
      up = self~atLevel(cur, parent~level)
      if up \== .nil then if up~type \== parent then up = .nil
    end
    else do
      above = list~section(1, from - 1)
      do x over self~ordered(p~db)
        if x~type == parent then if self~chain(p~db, x, above) then do
          /* levels that are not named are those of the position */
          ok = .true
          do k = 1 to above[1]~type~level - 1
            if self~atLevel(x, k) \== self~atLevel(cur, k) then ok = .false
          end
          if \ok | above[above~items]~type \== parent then iterate
          up = x
          leave
        end
      end
    end
    if up == .nil then do
      p~status = "GE"
      if above~items = 0 then return
      all = self~ordered(p~db)
      self~numbers(all)
      stay = .directory~new
      do k = 1 to above[1]~type~level - 1
        if self~atLevel(cur, k) == .nil then return
        stay[k] = self~atLevel(cur, k)
      end
      o = self~seek(p~db, above, .nil, 1, stay)
      self~arrive(p, all, o, 1)
      self~tell(p, p~found)
      return
    end
  end
  off = 1
  do j = from to list~items
    t = list[j]~type
    part = data~substr(off, min(t~bytes, max(0, data~length - off + 1)))
    if part~length < t~bytes then do
      r~data = .nil
      p~status = "AB"
      return
    end
    off = off + t~bytes
    x = self~newNode(t, part, up)
    how = ""
    if list[j]~codes~pos("F") > 0 then how = "FIRST"
    if list[j]~codes~pos("L") > 0 then how = "LAST"
    here = self~atLevel(cur, t~level)
    if self~insert(p~db, x, here, how) == "II" then do
      p~status = "II"
      self~tell(p, up)
      return
    end
    up = x
  end
  p~cur = up
  p~found = up
  self~tell(p, up)

::method change
  use arg func, p, data, list, r
  /* IBM: several REPL and DLET calls may follow a Get Hold, as long as no other call for this PCB comes between */
  path = p~held
  if path \== .nil then do x over path
    if x~gone then path = .nil
  end
  if path == .nil then do
    p~status = "DJ"
    return
  end
  do s over list
    if s~terms~items > 0 then do
      p~status = "AJ"
      return
    end
    found = .false
    do x over path
      if x~type == s~type then found = .true
    end
    if \found then do
      p~status = "DJ"
      return
    end
  end
  off = 1
  do x over path
    part = data~substr(off, x~type~bytes)
    off = off + x~type~bytes
    k = x~type~key
    if k \== .nil then if part~substr(x~type~fields[k][1], x~type~fields[k][2]) \== self~keyOf(x) then do
      p~status = "DA"
      return
    end
  end
  if func == "REPL" then do
    off = 1
    do x over path
      keep = .false
      do s over list
        if s~type == x~type & s~codes~pos("N") > 0 then keep = .true
      end
      if \keep then x~data = data~substr(off, x~type~bytes)
      off = off + x~type~bytes
    end
    return
  end
  x = path[path~items]
  if list~items > 0 then do y over path
    if y~type == list[1]~type then x = y
  end
  all = self~ordered(p~db)
  i = all~index(x)
  before = .nil
  if i > 1 then before = all[i - 1]
  lost = .array~new
  self~walk(x, lost)
  do y over lost
    y~gone = .true
    y~before = before
  end
  tw = self~twins(p~db, x~type, x~up)
  tw~delete(tw~index(x))

/* the contents, for people: a line for each segment */
::method dump
  expose dbds code
  out = .array~new
  do nm over dbds~allIndexes~sort
    out~append("DBD" nm)
    do x over self~ordered(dbds[nm])
      data = x~data
      if code \== .nil then data = code~fromRecord(data)
      out~append("  "~copies(x~type~level) || x~type~name data~strip("T"))
    end
  end
  return out

::method meaning
  use arg st
  select case st
    when "AB" then return "the I/O area is missing or too short"
    when "A2" then return "CHNG takes an alternate PCB without a terminal of its own"
    when "A3" then return "the alternate PCB has no terminal yet: CHNG gives it one"
    when "QE" then return "GN before a GU has brought a message"
    when "QH" then return "a message segment without a text"
    when "AC" then return "the SSAs are not in the order of the hierarchy, or a segment is not in the database"
    when "AD" then return "the function is not known"
    when "AH" then return "ISRT needs an SSA"
    when "AJ" then return "the form of an SSA is wrong for this call"
    when "AK" then return "the field that an SSA names is not defined for the segment"
    when "AM" then return "the processing option of the PCB does not allow this call"
    when "DA" then return "the key of the segment was changed in the I/O area"
    when "DJ" then return "no Get Hold call stands before it"
    when "TC" then return "EXEC DLI SCHD while a PSB is scheduled"
    when "TG" then return "EXEC DLI TERM while no PSB is scheduled"
    when "TH" then return "no PSB is scheduled: EXEC DLI SCHD stands before the first command"
    when "GP" then return "there is no parent for GNP: no GU or GN that found something stands before it, or the segment is not below it"
    otherwise return "see the IMS manuals"
  end

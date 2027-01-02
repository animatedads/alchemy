/* PlSql.cls - EXEC SQL in a PL/I program: what stands in the source is read  */
/* here, and what it asks is put to a database that the host gives, or to a   */
/* file of prepared answers.                                                  */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.6).                           */
/*                                                                            */
/* A DB2 precompiler turns EXEC SQL into DECLAREs and CALLs. Here the         */
/* statement stays what it is. The host variables are looked up when it runs, */
/* ? stands for each in the text, and the host is asked:                      */
/*     answer = sqlHost~sql(text, values, info)                               */
/* text    the statement with ? for each host variable, without INTO          */
/* values  the values, as text; .nil is NULL                                  */
/* info    a directory: VERB, LITERAL (the text with the values written in),  */
/*         TYPES (PL/I types of the values), LINE, CURSOR, POSITION and ROW   */
/*         (the last two for WHERE CURRENT OF)                                */
/* answer  a directory: CODE (the SQLCODE), ROWS (an array of arrays of text  */
/*         or .nil), and if there is a reason STATE, MESSAGE, COUNT, WARN     */
/* Cursors, NULL, truncation, WHENEVER and the SQLCA are kept here.           */
::options digits 80 novalue error
::requires "PlRuntime.cls"

/* ------------------------------------------------ reading: for PlParser */
::class PlSqlReader public mixinclass Object
::method module_version
  return "0.110"
::method module_lastChanged
  return "2027-01-01"
::attribute sqlCursors unguarded     -- name of a cursor: its statement
::attribute whenever unguarded       -- SQLERROR, SQLWARNING, NOT FOUND: the label in force, in the order of the source
::attribute sqlCa unguarded          -- the members of the SQLCA as references

::method sqlStart
  self~sqlCursors = .directory~new
  self~whenever = .directory~new
  self~sqlCa = .nil

/* one statement, from the text between EXEC SQL and the semicolon */
::method sqlStmt
  use arg text
  text = text~strip
  up = text~space(1)~upper
  verb = up~word(1)
  if verb == "" then self~fail("EXEC SQL with no statement")
  select
    when verb == "WHENEVER" then return self~sqlWhenever(up)
    when up~wordPos("DECLARE SECTION") = 2 & (verb == "BEGIN" | verb == "END") then return self~node("NULL")
    when verb == "DECLARE" & wordPos(up~word(3), "TABLE STATEMENT VARIABLE") > 0 then return self~node("NULL")
    otherwise nop
  end
  n = self~node("EXEC")
  n~lang = "SQL"
  n~verb = verb
  n~into = .array~new
  n~inputs = .array~new
  parsed = self~sqlScan(text)
  sql = parsed[1]
  masked = parsed[2]
  refs = parsed[3]
  n~handlers = self~whenever~copy
  if self~sqlCa == .nil then do
    self~sqlCa = .directory~new
    do nm over .array~of("SQLCODE", "SQLSTATE", "SQLERRM", "SQLERRD(3)", "SQLWARN0", "SQLWARN1", "SQLWARN3")
      self~sqlCa[nm] = self~sqlRef(nm)
    end
  end
  n~ca = self~sqlCa
  /* INTO of SELECT, VALUES and FETCH */
  if "SELECT WITH VALUES FETCH"~wordPos(verb) > 0 then do
    at = masked~pos(" INTO ")
    if at > 0 then do
      e = at + 6
      do while e <= masked~length & ("01"x || ", ")~pos(masked~subchar(e)) > 0
        e = e + 1
      end
      first = masked~left(at)~countStr("01"x) + 1
      count = masked~substr(at, e - at)~countStr("01"x)
      if count = 0 then self~fail("EXEC SQL" verb": INTO is followed by no host variable")
      do i = 1 to refs~items
        if i >= first & i < first + count then n~into~append(refs[i])
        else n~inputs~append(refs[i])
      end
      sql = sql~left(at) || sql~substr(e)
      refs = n~inputs
    end
    else if verb == "FETCH" then self~fail("EXEC SQL FETCH needs INTO and host variables")
  end
  n~inputs = refs
  n~sql = sql~strip
  words = sql~changeStr("01"x, " ? ")~space(1)~upper
  select
    when verb == "DECLARE" & words~wordPos("CURSOR") > 0 & words~wordPos("FOR") > 0 then do
      c = .directory~new
      c~line = n~line
      c~name = words~word(2)
      c~hold = (words~pos("WITH HOLD") > 0 & words~pos("WITH HOLD") < words~pos(" FOR "))
      k = masked~pos(" FOR ")
      c~sql = sql~substr(k + 5)~strip
      c~inputs = refs
      c~statement = ""
      if c~sql~words = 1 then c~statement = c~sql~upper
      if self~sqlCursors[c~name] \== .nil then self~fail("the cursor" c~name "is declared already in line" self~sqlCursors[c~name]~line)
      self~sqlCursors[c~name] = c
      return self~node("NULL")
    end
    when verb == "OPEN" | verb == "CLOSE" then n~cursor = words~word(2)
    when verb == "FETCH" then do
      w = 2
      if words~word(w) == "NEXT" then w = w + 1
      if words~word(w) == "FROM" then w = w + 1
      n~cursor = words~word(w)
      if wordPos(n~cursor, "PRIOR FIRST LAST ABSOLUTE RELATIVE CURRENT INSENSITIVE SENSITIVE BEFORE AFTER ROWSET") > 0 then,
        self~fail("EXEC SQL FETCH" n~cursor": only the next row is there")
    end
    when verb == "PREPARE" then do
      n~name = words~word(2)
      if refs~items \= 1 | words~wordPos("FROM") = 0 then self~fail("EXEC SQL PREPARE is taken as PREPARE name FROM :variable")
    end
    when verb == "EXECUTE" then do
      n~name = words~word(2)
      if n~name == "IMMEDIATE" & refs~items \= 1 then self~fail("EXEC SQL EXECUTE IMMEDIATE is taken with one host variable")
    end
    when verb == "SET" & words~word(2) == "?" then self~fail("EXEC SQL SET :variable is not supported: write SELECT ... INTO")
    when verb == "DESCRIBE" | verb == "ALLOCATE" | verb == "ASSOCIATE" then self~fail("EXEC SQL" verb "is not supported")
    when verb == "CALL" then self~fail("EXEC SQL CALL of a stored procedure is not supported")
    otherwise do
      k = words~wordPos("CURRENT OF")
      if k > 0 then n~cursor = words~word(k + 2)
    end
  end
  return n

/* (text with 01x for each host variable, the same in upper case with the strings blanked, the host variables) */
::method sqlScan
  use arg text
  start = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_#@$"
  more = start || "0123456789"
  out = ""
  mask = ""
  refs = .array~new
  i = 1
  do while i <= text~length
    c = text~subchar(i)
    if c == "'" | c == '"' then do
      e = text~pos(c, i + 1)
      if e = 0 then self~fail("a string in EXEC SQL is opened and never closed")
      out = out || text~substr(i, e - i + 1)
      mask = mask || c || copies("x", e - i - 1) || c
      i = e + 1
      iterate
    end
    j = i + 1
    if c == ":" then do while text~subchar(j) == " "
      j = j + 1
    end
    if c \== ":" | start~pos(text~subchar(j)) = 0 then do
      if c == "0A"x | c == "0D"x | c == "09"x then c = " "
      out = out || c
      mask = mask || c~upper
      i = i + 1
      iterate
    end
    name = ""
    do while j <= text~length
      c = text~subchar(j)
      if c == "-" & text~subchar(j + 1) == ">" then do
        name = name || "->"
        j = j + 2
        iterate
      end
      if c == "." then if start~pos(text~subchar(j + 1)) = 0 then leave
      if more~pos(c) = 0 & c \== "." then leave
      name = name || c
      j = j + 1
    end
    i = j
    /* :VALUE:INDICATOR, with INDICATOR between them if the program likes */
    rest = text~substr(i)~strip("L")
    isInd = .false
    if refs~items > 0 then if out~strip("T")~right(1) == "01"x then isInd = .true
    if out~space(1)~upper~right(10) == " INDICATOR" then if out~space(1)~left(out~space(1)~length - 10)~right(1) == "01"x then do
      isInd = .true
      k = out~upper~lastPos("INDICATOR")
      out = out~left(k - 1)
      mask = mask~left(k - 1)
    end
    r = self~sqlRef(name)
    if isInd then do
      last = refs[refs~items]
      if last~sqlInd \== .nil then self~fail("the host variable" last~sqlName "has two indicators")
      last~sqlInd = r
      iterate
    end
    r~sqlName = name~upper
    refs~append(r)
    out = out || "01"x
    mask = mask || "01"x
  end
  return .array~of(out, mask, refs)

/* a PL/I reference that is given as text */
::method sqlRef
  use arg text
  at = self~node("X")~line
  sub = self~class~new("0A"x~copies(at - 1) || text, .nil, self~dialect)
  n = sub~reference
  n~line = at
  return n

/* WHENEVER holds for the statements after it in the source, not in the run */
::method sqlWhenever
  use arg up
  what = up~word(2)
  rest = up~subWord(3)
  if what == "NOT" then do
    what = "NOT FOUND"
    rest = up~subWord(4)
  end
  if "SQLERROR SQLWARNING"~wordPos(what) = 0 & what \== "NOT FOUND" then self~fail("EXEC SQL WHENEVER is followed by SQLERROR, SQLWARNING or NOT FOUND, not by" what)
  select
    when rest == "CONTINUE" then self~whenever~remove(what)
    when rest~word(1) == "GOTO" & rest~words = 2 then self~whenever[what] = self~sqlRef(rest~word(2)~strip("L", ":"))
    when rest~subWord(1, 2) == "GO TO" & rest~words = 3 then self~whenever[what] = self~sqlRef(rest~word(3)~strip("L", ":"))
    otherwise self~fail("EXEC SQL WHENEVER" what "ends with CONTINUE or GO TO a label, not with" rest)
  end
  return self~node("NULL")

/* ------------------------------------------------- running: for PlEngine */
::class PlSql public mixinclass Object
::method module_version
  return "0.110"
::method module_lastChanged
  return "2027-01-01"
::attribute sqlHost unguarded        -- who answers; .nil: nobody
::attribute sqlCursors unguarded     -- the cursors the source declares
::attribute sqlOpen unguarded        -- those that are open: ROWS and AT
::attribute sqlPrepared unguarded    -- statements made by PREPARE
::attribute sqlLog unguarded         -- what was asked: (line, text, SQLCODE, rows)

::method sqlBegin
  use arg cursors
  self~sqlCursors = cursors
  self~sqlOpen = .directory~new
  self~sqlPrepared = .directory~new
  self~sqlLog = .array~new

::method sqlExec
  use arg s, f
  if self~sqlHost == .nil then self~refuse("SQL", "EXEC SQL" s~verb": this program needs a database, and none was given. pl1.rex --sql FILE answers from a file of prepared answers; a program that uses the engine sets sqlHost")
  r = self~sqlRun(s, f)
  self~sqlTell(s, r, f)
  what = ""
  if r~code < 0 then what = "SQLERROR"
  else if r~code = 100 then what = "NOT FOUND"
  else if r~code > 0 | r~warn \== "" then what = "SQLWARNING"
  if what == "" then return .nil
  target = s~handlers[what]
  if target == .nil then do
    if what == "SQLERROR" then self~note("SQL_FAILED", "EXEC SQL" s~verb "failed with SQLCODE" r~code || (r~message == "")~?("", " (" || r~message || ")") || ", and no WHENEVER SQLERROR GO TO is in force: the program goes on, and only its own test of SQLCODE can notice")
    return .nil
  end
  thing = self~labelOf(target, f, "GOTO", "WHENEVER" what "GO TO")
  return .PlJump~new("GOTO", thing~name, thing~frame, s~line)

/* an answer made here */
::method sqlSay
  use arg code, state, message = ""
  r = .directory~new
  r~code = code
  r~state = state
  r~message = message
  r~warn = ""
  r~count = 0
  r~rows = .array~new
  return r

/* EXEC CICS SYNCPOINT: the SQL work is made good or taken back with the rest */
::method sqlSync
  use arg back, s, f
  if self~sqlHost == .nil | self~sqlLog~items = 0 then return
  do nm over self~sqlOpen~allIndexes
    if back | \self~sqlOpen[nm]~hold then self~sqlOpen~remove(nm)
  end
  if \self~sqlTaskEnd(\back) & back then self~refuse("SQL_NO_ANSWER", "EXEC CICS SYNCPOINT ROLLBACK: the database that is given cannot take its work back")

/* a syncpoint for the database: .true when it answered. One that knows no COMMIT has published already */
::method sqlTaskEnd
  use arg good
  if self~sqlHost == .nil then return .true
  verb = good~?("COMMIT", "ROLLBACK")
  info = .directory~new
  info["VERB"] = verb
  info["LITERAL"] = verb
  info["TYPES"] = .array~new
  info["LINE"] = 0
  info["CURSOR"] = ""
  info["POSITION"] = 0
  info["ROW"] = .nil
  a = self~sqlHost~sql(verb, .array~new, info)
  self~sqlLog~append(.array~of(0, "(CICS)" verb, (a == .nil)~?("-", 0), 0))
  return (a \== .nil)

::method sqlRun
  use arg s, f
  verb = s~verb
  /* under CICS the work is ended by SYNCPOINT */
  if self~cicsHost \== .nil then do
    if verb == "COMMIT" then return self~sqlSay(-925, "2D521", "COMMIT is not allowed under CICS: EXEC CICS SYNCPOINT does it")
    if verb == "ROLLBACK" then return self~sqlSay(-926, "2D521", "ROLLBACK is not allowed under CICS: EXEC CICS SYNCPOINT ROLLBACK does it")
  end
  select
    when verb == "OPEN" then do
      c = self~sqlCursor(s~cursor)
      if self~sqlOpen[c~name] \== .nil then return self~sqlSay(-502, "24502", "the cursor" c~name "is open already")
      if c~statement == "" then r = self~sqlAsk("SELECT", c~sql, c~inputs, f, s, c~name)
      else do
        text = self~sqlPrepared[c~statement]
        if text == .nil then return self~sqlSay(-514, "26501", "the statement" c~statement "of cursor" c~name "has not been prepared")
        r = self~sqlAsk("SELECT", self~sqlMarks(text, s~inputs), s~inputs, f, s, c~name)
      end
      if r~code >= 0 then do
        o = .directory~new
        o~rows = r~rows
        o~place = 0
        o~hold = c~hold
        self~sqlOpen[c~name] = o
        if r~code = 100 then r~code = 0
      end
      r~count = 0
      return r
    end
    when verb == "FETCH" then do
      c = self~sqlCursor(s~cursor)
      o = self~sqlOpen[c~name]
      if o == .nil then return self~sqlSay(-501, "24501", "the cursor" c~name "is not open")
      if o~place >= o~rows~items then do
        o~place = o~rows~items + 1
        return self~sqlSay(100, "02000")
      end
      o~place = o~place + 1
      r = self~sqlSay(0, "00000")
      self~sqlGive(s~into, o~rows[o~place], f, r)
      if r~code = 0 then r~count = 1
      return r
    end
    when verb == "CLOSE" then do
      c = self~sqlCursor(s~cursor)
      if self~sqlOpen[c~name] == .nil then return self~sqlSay(-501, "24501", "the cursor" c~name "is not open")
      self~sqlOpen~remove(c~name)
      return self~sqlSay(0, "00000")
    end
    when verb == "PREPARE" then do
      self~sqlPrepared[s~name] = self~sqlText(s~inputs[1], f)
      return self~sqlSay(0, "00000")
    end
    when verb == "EXECUTE" then do
      if s~name == "IMMEDIATE" then return self~sqlAsk("", self~sqlText(s~inputs[1], f), .array~new, f, s, "")
      text = self~sqlPrepared[s~name]
      if text == .nil then return self~sqlSay(-514, "26501", "the statement" s~name "has not been prepared")
      return self~sqlAsk("", self~sqlMarks(text, s~inputs), s~inputs, f, s, "")
    end
    when verb == "COMMIT" | verb == "ROLLBACK" then do
      r = self~sqlAsk(verb, s~sql, s~inputs, f, s, "")
      if r~code >= 0 then do nm over self~sqlOpen~allIndexes
        if verb == "ROLLBACK" | \self~sqlOpen[nm]~hold then self~sqlOpen~remove(nm)
      end
      return r
    end
    otherwise do
      cname = ""
      if s~cursor \== .nil then do
        cname = self~sqlCursor(s~cursor)~name
        o = self~sqlOpen[cname]
        if o == .nil then return self~sqlSay(-507, "24501", "WHERE CURRENT OF" cname": the cursor is not open")
        if o~place < 1 | o~place > o~rows~items then return self~sqlSay(-508, "24504", "WHERE CURRENT OF" cname": the cursor stands on no row")
      end
      do ref over s~into
        done = self~sqlPlaces(ref, f)
      end
      r = self~sqlAsk(verb, s~sql, s~inputs, f, s, cname)
      if s~into~items = 0 then return r
      if r~code < 0 then return r
      if r~rows~items = 0 then do
        r~code = 100
        r~state = "02000"
        return r
      end
      if r~rows~items > 1 then return self~sqlSay(-811, "21000", "SELECT INTO found" r~rows~items "rows; it takes one")
      self~sqlGive(s~into, r~rows[1], f, r)
      return r
    end
  end

::method sqlCursor
  use arg name
  c = self~sqlCursors[name]
  if c == .nil then self~refuse("SQL", "the cursor" name "is not declared: EXEC SQL DECLARE" name "CURSOR FOR ... is missing")
  return c

/* ? in a prepared statement becomes the mark of a host variable */
::method sqlMarks
  use arg text, inputs
  out = ""
  q = ""
  n = 0
  do c over text~makeArray("")
    if q \== "" then do
      if c == q then q = ""
    end
    else if c == "'" | c == '"' then q = c
    else if c == "?" then do
      c = "01"x
      n = n + 1
    end
    out = out || c
  end
  if n \= inputs~items then self~refuse("SQL", "the prepared statement has" n "?, and USING gives" inputs~items "host variable(s):" text)
  return out

/* the single variables a host variable stands for: a structure is its members */
::method sqlPlaces
  use arg ref, f
  name = ref~parts[1]~name
  if ref~ptr == .nil then if self~lookupAny(f, name) == .nil then if self~findMemberPath(f, name) == .nil then self~refuse("SQL", "the host variable :" || ref~sqlName "is not declared")
  st = self~resolveRef(ref, f)
  lv = .array~new
  if st~isA(.PlArray) then self~refuse("SQL", "the host variable :" || ref~sqlName "is an array; a row goes to single variables or a structure")
  self~leaves(st, lv)
  do one over lv
    if \one~t~isArith & "CHAR BIT PIC"~wordPos(one~t~kind) = 0 then self~refuse("SQL", "the host variable :" || ref~sqlName "is" one~t~text": SQL has no such type")
  end
  return lv

::method sqlIndicators
  use arg ref, f
  lv = .array~new
  if ref~sqlInd \== .nil then self~leaves(self~resolveRef(ref~sqlInd, f), lv)
  return lv

::method sqlText
  use arg ref, f
  return self~toChar(self~load(self~sqlPlaces(ref, f)[1]))~strip

::method sqlAsk
  use arg verb, sql, inputs, f, s, cursor
  values = .array~new
  types = .array~new
  text = ""
  literal = ""
  left = sql
  do ref over inputs
    k = left~pos("01"x)
    part = left~left(k - 1)
    left = left~substr(k + 1)
    text = text || part
    literal = literal || part
    places = self~sqlPlaces(ref, f)
    inds = self~sqlIndicators(ref, f)
    do i = 1 to places~items
      one = places[i]
      v = .nil
      null = .false
      if inds~hasIndex(i) then null = (self~load(inds[i])~v < 0)
      if \null then do
        val = self~load(one)
        if self~sqlNumeric(one~t) then v = self~plain(self~arithOf(val)~v)
        else v = self~toChar(val)
      end
      if i > 1 then do
        text = text", "
        literal = literal", "
      end
      text = text"?"
      select
        when null then literal = literal"NULL"
        when self~sqlNumeric(one~t) then literal = literal || v
        otherwise literal = literal || "'" || v~changeStr("'", "''") || "'"
      end
      types~append(one~t~text)
      values~append(v)
    end
  end
  text = text || left
  literal = literal || left
  if verb == "" then verb = text~word(1)~upper
  info = .directory~new
  info["VERB"] = verb
  info["LITERAL"] = literal~space(1)
  info["TYPES"] = types
  info["LINE"] = s~line
  info["CURSOR"] = cursor
  info["POSITION"] = 0
  info["ROW"] = .nil
  if cursor \== "" then if self~sqlOpen[cursor] \== .nil then do
    o = self~sqlOpen[cursor]
    info["POSITION"] = o~place
    info["ROW"] = o~rows[o~place]
  end
  a = self~sqlHost~sql(text, values, info)
  if a == .nil then self~refuse("SQL_NO_ANSWER", "the database that is given has no answer to" info["LITERAL"])
  r = self~sqlSay(0, "")
  do k over .array~of("CODE", "STATE", "MESSAGE", "COUNT", "ROWS", "WARN")
    if a[k] \== .nil then r[k] = a[k]
  end
  if \r~code~datatype("W") then self~refuse("SQL", "the host answered with the SQLCODE '"r~code"', which is no whole number")
  self~sqlLog~append(.array~of(s~line, info["LITERAL"], r~code, r~rows~items))
  return r

::method sqlNumeric
  use arg t
  if t~kind == "PIC" then return t~pic~numeric
  return t~isArith

/* a row into the host variables */
::method sqlGive
  use arg refs, row, f, r
  places = .array~new
  inds = .array~new
  names = .array~new
  do ref over refs
    lv = self~sqlPlaces(ref, f)
    iv = self~sqlIndicators(ref, f)
    do i = 1 to lv~items
      places~append(lv[i])
      names~append(ref~sqlName)
      if iv~hasIndex(i) then inds[places~items] = iv[i]
    end
  end
  columns = row~items
  if places~items > columns then self~refuse("SQL", "INTO names" places~items "variable(s) and the row has" columns "column(s)")
  if places~items < columns then r~warn = r~warn || "3"
  small = .PlType~fixed("BIN", 15, 0)
  do i = 1 to places~items
    st = places[i]
    v = row[i]
    t = st~t
    if v == .nil then do
      if inds[i] == .nil then do
        r~code = -305
        r~state = "22002"
        r~message = "the value for :" || names[i] "is NULL and it has no indicator variable"
        return
      end
      self~store(inds[i], .PlVal~new(-1, small))
      iterate
    end
    mark = 0
    if self~sqlNumeric(t) then do
      if \v~datatype("N") then do
        r~code = -303
        r~state = "22001"
        r~message = "the value '"v"' for :" || names[i] "is no number"
        return
      end
      big = .false
      if t~kind == "FIXED" then big = (v~abs~trunc >= (t~base == "BIN")~?(2, 10) ** (t~p - t~q))
      if big then do
        r~code = -304
        r~state = "22003"
        r~message = "the value" v "does not fit :" || names[i]
        return
      end
    end
    else if v~length > t~len then do
      r~warn = r~warn || "1"
      mark = v~length
      v = v~left(t~len)
    end
    self~store(st, .PlVal~new(v, .PlType~char(v~length)))
    if inds[i] \== .nil then self~store(inds[i], .PlVal~new(mark, small))
  end

/* what the program can see of the answer: the SQLCA */
::method sqlTell
  use arg s, r, f
  if r~state == "" then select
    when r~code = 0 then r~state = "00000"
    when r~code = 100 then r~state = "02000"
    when r~code > 0 then r~state = "01000"
    otherwise r~state = "58000"
  end
  seen = self~sqlPut(s, f, "SQLCODE", r~code)
  if self~sqlPut(s, f, "SQLSTATE", r~state) then seen = .true
  if \seen then self~note("SQLCA_MISSING", "neither SQLCODE nor SQLSTATE is declared here (EXEC SQL INCLUDE SQLCA does it): the program cannot see how EXEC SQL" s~verb "ended")
  done = self~sqlPut(s, f, "SQLERRM", r~message~left(min(70, r~message~length)))
  done = self~sqlPut(s, f, "SQLERRD(3)", r~count)
  done = self~sqlPut(s, f, "SQLWARN0", (r~warn == "")~?(" ", "W"))
  done = self~sqlPut(s, f, "SQLWARN1", (r~warn~pos("1") = 0)~?(" ", "W"))
  done = self~sqlPut(s, f, "SQLWARN3", (r~warn~pos("3") = 0)~?(" ", "W"))

::method sqlPut
  use arg s, f, name, v
  ref = s~ca[name]
  nm = ref~parts[1]~name
  if self~lookupAny(f, nm) == .nil then if self~findMemberPath(f, nm) == .nil then return .false
  t = .PlType~char(v~length)
  if name == "SQLCODE" | name == "SQLERRD(3)" then t = .PlType~fixed("BIN", 31, 0)
  self~store(self~resolveRef(ref, f), .PlVal~new(v, t))
  return .true

/* ------------------------------------------------- a file of answers */
/* # a remark                                                           */
/* SQL SELECT NAME FROM STAFF    how the statement begins, its values   */
/*                               written in; blanks and case do not count */
/* CODE 0      STATE 00000      COUNT 1      MESSAGE text      WARN 1    */
/* ALWAYS                        the answer is given each time, not once  */
/* ROW 'ADAMS' | 12.50 | NULL                                            */
/* The first answer that fits and is not used up is given.               */
::class PlSqlAnswers public
::method module_version
  return "0.110"
::method module_lastChanged
  return "2027-01-01"
::attribute problem
::method init
  expose list problem
  use arg text
  self~read(text)

/* no answer is used up */
::method restart
  expose list
  do e over list
    e~used = .false
  end

::method read
  expose list problem
  use arg text
  list = .array~new
  problem = ""
  e = .nil
  n = 0
  do line over text~makeArray("0A"x)
    n = n + 1
    line = line~strip
    if line == "" | line~left(1) == "#" then iterate
    parse var line key rest
    key = key~upper
    rest = rest~strip
    if key == "SQL" then do
      e = .directory~new
      e~match = self~shape(rest)
      e~answer = .directory~new
      e~answer["CODE"] = 0
      e~answer["ROWS"] = .array~new
      e~always = .false
      e~used = .false
      list~append(e)
      iterate
    end
    if e == .nil then do
      problem = "line" n": an answer begins with SQL and the beginning of a statement"
      return
    end
    select
      when key == "CODE" | key == "STATE" | key == "COUNT" | key == "MESSAGE" | key == "WARN" then e~answer[key] = rest
      when key == "ALWAYS" then e~always = .true
      when key == "ROW" then do
        row = self~row(rest)
        if row == .nil then do
          problem = "line" n": a ROW is values with | between them: 'text', a number or NULL"
          return
        end
        e~answer["ROWS"]~append(row)
      end
      otherwise
        problem = "line" n": '"key"' is none of SQL, CODE, STATE, COUNT, MESSAGE, WARN, ALWAYS, ROW"
        return
    end
  end

::method shape
  use arg text
  do c over .array~of("(", ")", ",", "=", "<", ">", "*", "+", "-", "/")
    text = text~changeStr(c, " "c" ")
  end
  return text~space(1)~upper

::method row
  use arg text
  out = .array~new
  do while text \== ""
    text = text~strip
    if text~left(1) == "'" then do
      v = ""
      p = 2
      do forever
        k = text~pos("'", p)
        if k = 0 then return .nil
        v = v || text~substr(p, k - p)
        p = k + 1
        if text~subchar(p) \== "'" then leave
        v = v || "'"
        p = p + 1
      end
      text = text~substr(p)~strip
      if text \== "" & text~left(1) \== "|" then return .nil
      text = text~substr(2)
      out~append(v)
    end
    else do
      parse var text v "|" text
      v = v~strip
      if v~upper == "NULL" then out~append(.nil)
      else if v~datatype("N") then out~append(v)
      else return .nil
    end
  end
  return out

::method sql
  expose list
  use arg text, values, info
  q = self~shape(info["LITERAL"])
  do e over list
    if e~used then iterate
    if q~left(e~match~length) \== e~match then iterate
    if \e~always then e~used = .true
    return e~answer
  end
  return .nil

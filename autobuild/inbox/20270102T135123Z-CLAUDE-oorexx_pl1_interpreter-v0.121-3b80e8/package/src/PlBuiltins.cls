/* PlBuiltins.cls - built-in functions and pseudovariables of the Rexxmas    */
/* PL/I interpreter.                                                          */
/* Architecture: Tom Dyer. Code: Claude (Fable 5.2).                          */
::options digits 80 novalue error
::requires "PlRuntime.cls"
::requires "PlMaths.cls"

::class PlBuiltins public mixinclass Object
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"

::method builtinNames
  return "NULLO ABS ACOS ADD ADDR HANDLE ALL ALLOCATION ANY ASIN ATAN ATAND ATANH BINARY BIN BIT BOOL CEIL CHAR CHARACTER COPY COS COSD COSH DATE DATETIME DAYS DAYSTODATE DECIMAL DEC DIM DIMENSION DIVIDE ERF ERFC GAMMA LOGGAMMA",
         "EXP FIXED FLOAT FLOOR HBOUND HBOUNDACROSS LBOUNDACROSS HIGH INDEX LBOUND LEFT CENTER CENTRE CENTERLEFT CENTRELEFT CENTERRIGHT CENTRERIGHT LENGTH LINENO LOG LOG10 LOG2 LOW LOWERCASE MAX MAXLENGTH MIN MOD MULTIPLY NULL",
         "PLISHUTDN PLICOMMIT PLIROLLBACK PLIRCVMSG PLIIOFDB PLIOPNFDB ONCHAR ONCODE ONCOUNT ONFILE ONKEY DATAFIELD ONLOC ONSOURCE PAGENO PLIRETV PRECISION PREC POLY PROD REM REPEAT REVERSE RIGHT ROUND SEARCH SEARCHR SIGN SIN SIND SINH SQRT STG STORAGE STRING",
         "Y4DATE Y4JULIAN Y4YEAR RANK CHARVAL BYTE CURRENTSIZE CURRENTSTORAGE CSTG SIZE TIMESTAMP ONCONDCOND EDIT BETWEEN HEX IAND IEOR INDEXR INLIST INOT IOR MAXVAL MINVAL",
         "BINARYVALUE BINVALUE ORDINALNAME ORDINALPRED ORDINALSUCC VALID COLLATE COUNT INARRAY IFTHENELSE OMITTED PRESENT UNALLOCATED SQUEEZE COLLAPSE REPLACE PROCEDURENAME PROCNAME MAINNAME ONAREA AVAILABLEAREA",
         "COMPLEX CPLX REAL IMAG CONJG EMPTY OFFSET POINTER PTR SECS SECSTODATE SECSTODAYS DAYSTOSECS SUBSTR SUBTRACT SUM SYSNULL TALLY TAN TAND TANH TIME TRANSLATE TRIM TRUNC UNSPEC UPPERCASE VALIDDATE VERIFY VERIFYR WEEKDAY",
         "FIXEDBIN FIXEDDEC FLOATBIN FLOATDEC SIGNED UNSIGNED BETWEENLEFTEXCLUSIVE BETWEENRIGHTEXCLUSIVE ROUNDAWAYFROMZERO ROUNDTOEVEN ISLL ISRL LOWER2 RAISE2 MAXDATE MINDATE BINSEARCH ISMAIN SQRTF SAMEKEY",
         "REPATTERN UNHEX PACKAGENAME SOURCELINE HUGE TINY EPSILON PLACES RADIX MAXEXP MINEXP" self~laterNames

/* the stream that LINENO(f) and PAGENO(f) ask about; .nil for a file that is not an open PRINT file */
::method printStream
  use arg name, a
  if a~items = 0 then return self~sysprint
  fl = a[1]~v
  if \fl~isA(.PlFile) then self~refuse("TYPE", name "needs a file, and is given a value")
  if fl~name == "SYSPRINT" then return self~sysprint
  /* the file must be open and have the attribute PRINT (LR, LINENO and PAGENO) */
  if fl~isOpen \= 1 then self~refuse("ARGUMENTS", name "of file" fl~name", which is not open")
  out = fl~stream
  ok = out~isA(.PlOutStream)
  if ok then ok = (out~isPrint = 1)
  if \ok then self~refuse("ARGUMENTS", name "of file" fl~name", which is no PRINT file")
  return out

/* ---- dates ---- */
/* the Lilian day of a date YYYYMMDD: 15 October 1582 is day 1 */
::method lilian
  use arg ymd
  return date("B", ymd, "S") - date("B", "15821015", "S") + 1

/* the parts of a date pattern: YYYY MM DD DDD MMM (JAN) HH MI SS 999; any other character stands for itself */
::method patternParts
  use arg pattern
  /* Tables 65 and 66 of the manual: these and no others; MMM and Mmm are two things */
  known = "YYYYMMDD YYMMDD YYYY/MM/DD YY/MM/DD YYYYMMMDD YYMMMDD YYYYMmmDD YYMmmDD YYYYDDD YYDDD YYYYMM YYMM YYYYMMM YYMMM YYYYMmm YYMmm YYYY YY YYYYMMDDHHMISS999",
          "YYYY-MM-DD-HH.MI.SS.999999 YYYY-MM-DD_HH:MI:SS.999999 YYYY-MM-DDTHH:MI:SS.999999 MMDDYYYY MMDDYY MMMDDYYYY MMMDDYY MmmDDYYYY MmmDDYY MMYYYY MMYY MMMYYYY MMMYY MmmYYYY MmmYY",
          "DDMMYYYY DDMMYY DD/MM/YYYY DD/MM/YY DDMMMYYYY DDMMMYY DDMmmYYYY DDMmmYY DDDYYYY DDDYY YYYY-MM-DD YY-MM-DD MM/DD/YYYY MM/DD/YY DD.MM.YYYY DD.MM.YY",
          "ZY-ZM-ZD YY-ZM-ZD ZM/ZD/ZY ZM/ZD/YY ZD.ZM.ZY ZD.ZM.YY HHMISS HH:MI:SS HHMI HH:MI HH"
  pattern = pattern~strip("T")
  if known~wordPos(pattern~translate("_", " ")) = 0 then self~refuse("ARGUMENTS", "'"pattern"' is none of the date/time patterns (manual, Tables 65 and 66)")
  parts = .array~new
  do while pattern \== ""
    hit = pattern~left(1)
    do tok over .array~of("YYYY", "MMM", "Mmm", "DDD", "MM", "DD", "HH", "MI", "SS", "999999", "999", "YY", "ZY", "ZM", "ZD")
      if pattern~left(tok~length) == tok then do
        hit = tok
        leave
      end
    end
    parts~append(hit)
    pattern = pattern~substr(hit~length + 1)
  end
  return parts

/* a date read by a pattern: YYYYMMDD, or "" when the text is not such a date */
/* the first year of the hundred years that a year of two digits lies in: */
/* w itself when it is a year, the year of the clock and w when w is 0 or  */
/* less (a window that moves). Without w: the window of the flavour.       */
::method windowStart
  use arg w = .nil
  if w == .nil then w = self~dialect~dateWindow
  if w > 0 then return w
  return self~clock~left(4) + w

::method readDate
  use arg text, pattern, w = .nil
  self~yyStart = self~windowStart(w)
  self~secsOfDay = 0
  ymd = self~readDateParts(text, pattern)
  if ymd \== "" then if ymd < 15821015 then return ""
  return ymd

/* .true: the year of a date can be written with two digits and read again in the window */
::method inWindow
  use arg ymd, pattern, w
  if pattern~pos("YYYY") > 0 | (pattern~pos("YY") = 0 & pattern~pos("ZY") = 0) then return .true
  from = self~windowStart(w)
  return ymd~left(4) >= from & ymd~left(4) < from + 100

/* the manual has this under REPATTERN: a year outside the window raises ERROR */
::method yearFits
  use arg name, ymd, pattern, w
  if \self~inWindow(ymd, pattern, w) then self~raiseError(9, name": the year" ymd~left(4) "is outside the window that two digits stand for")

/* and it says nothing of DAYSTODATE and SECSTODATE: a note */
::method noteYear
  use arg name, days, pattern, w
  if days < 1 then return
  ymd = date("S", date("B", "15821015", "S") + days - 1, "B")
  if \self~inWindow(ymd, pattern, w) then self~note("YEAR_OUTSIDE_WINDOW", name "writes the year" ymd~left(4) "with two digits, and it is outside the window they stand for: read again it is another year")

::method readDateParts
  use arg text, pattern
  months = "JAN FEB MAR APR MAY JUN JUL AUG SEP OCT NOV DEC"
  y = ""
  m = ""
  d = ""
  ddd = ""
  hh = 0
  mi = 0
  ss = 0
  ms = 0
  do tok over self~patternParts(pattern)
    size = tok~length
    /* ZY, ZM, ZD: one digit or two */
    if tok~left(1) == "Z" then do
      if text~substr(2, 1)~verify("0123456789") > 0 then size = 1
      tok = tok~substr(2)~copies(2)
    end
    if text~length < size then return ""
    piece = text~left(size)
    text = text~substr(size + 1)
    select
      when tok == "MMM" | tok == "Mmm" then do
        /* the case of the letters must be that of the pattern */
        m = months~wordPos(piece~upper)
        if tok == "MMM" & piece \== piece~upper then return ""
        if tok == "Mmm" & piece \== piece~left(1)~upper || piece~substr(2)~lower then return ""
        if m = 0 then return ""
      end
      when "YYYY YY MM DD DDD HH MI SS 999 999999"~wordPos(tok) > 0 then do
        if \piece~dataType("W") | piece~verify("0123456789") > 0 then return ""
        if tok == "YYYY" then y = piece
        if tok == "YY" then do
          y = self~yyStart - self~yyStart // 100 + piece
          if y < self~yyStart then y = y + 100
        end
        if tok == "MM" then m = piece
        if tok == "DD" then d = piece
        if tok == "DDD" then ddd = piece
        if tok == "HH" then do
          if piece > 23 then return ""
          hh = piece
        end
        if tok == "MI" then do
          if piece > 59 then return ""
          mi = piece
        end
        if tok == "SS" then do
          if piece > 59 then return ""
          ss = piece
        end
        if tok == "999" then ms = piece
        if tok == "999999" then ms = piece / 1000
      end
      otherwise if piece \== tok then return ""
    end
  end
  if text~strip \== "" then return ""
  if y == "" then return ""
  if y < 1582 then return ""
  self~secsOfDay = hh * 3600 + mi * 60 + ss + ms / 1000
  leap = (y // 4 = 0 & y // 100 \= 0) | y // 400 = 0
  if ddd \== "" then do
    if ddd < 1 | ddd > 365 + leap then return ""
    return date("S", date("B", y"0101", "S") + ddd - 1, "B")
  end
  /* a day or a month that the pattern does not have is 1 (manual) */
  if m == "" then m = 1
  if d == "" then d = 1
  if m < 1 | m > 12 then return ""
  last = "31 28 31 30 31 30 31 31 30 31 30 31"~word(m)
  if m = 2 then last = last + leap
  if d < 1 | d > last then return ""
  return y || m~right(2, "0") || d~right(2, "0")

/* a Lilian day written by a pattern, at a time of day given in seconds */
::method writeDate
  use arg days, pattern, secs = 0
  if days < 1 then self~raiseError(9, "DAYSTODATE:" days "is not a day on or after 15 October 1582")
  ymd = date("S", date("B", "15821015", "S") + days - 1, "B")
  out = ""
  do tok over self~patternParts(pattern)
    select
      when tok == "YYYY" then out = out || ymd~left(4)
      when tok == "YY" then out = out || ymd~substr(3, 2)
      when tok == "MM" then out = out || ymd~substr(5, 2)
      when tok == "DD" then out = out || ymd~substr(7, 2)
      when tok == "MMM" then out = out || "JAN FEB MAR APR MAY JUN JUL AUG SEP OCT NOV DEC"~word(ymd~substr(5, 2))
      when tok == "Mmm" then out = out || "Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec"~word(ymd~substr(5, 2))
      when tok == "ZY" then out = out || ymd~substr(4 - (ymd~substr(3, 1) \== "0"), 1 + (ymd~substr(3, 1) \== "0"))
      when tok == "ZM" then out = out || ymd~substr(5, 2)~strip("L", "0")
      when tok == "ZD" then out = out || ymd~substr(7, 2)~strip("L", "0")
      when tok == "999999" then out = out || (((secs - secs % 1) * 1000000) % 1)~right(6, "0")
      when tok == "DDD" then out = out || (date("B", ymd, "S") - date("B", ymd~left(4)"0101", "S") + 1)~right(3, "0")
      when tok == "HH" then out = out || (secs % 3600)~right(2, "0")
      when tok == "MI" then out = out || ((secs % 60) // 60)~right(2, "0")
      when tok == "SS" then out = out || ((secs % 1) // 60)~right(2, "0")
      when tok == "999" then out = out || (((secs - secs % 1) * 1000) % 1)~right(3, "0")
      otherwise out = out || tok
    end
  end
  /* a pattern without zeros gives 8 characters all the same */
  if pattern~pos("Z") > 0 then out = out~left(8)
  return out

::method lengthGiven
  use arg name, v
  n = self~intOf(v)
  if n < 0 then self~refuse("ARGUMENTS", name "is given the length" n": a length is 0 or more")
  return n

::method isBuiltinName
  use arg name
  return self~nameTable~hasIndex(name)

/* every built-in name, looked up in one step: the value is 1 for those of PlAddress.cls, else 0 */
::method makeNameTable
  use arg flavour = ""
  t = .directory~new
  do w over self~builtinNames~makeArray(" ")
    t[w] = 0
  end
  do w over self~laterNames~makeArray(" ")
    t[w] = 1
  end
  if flavour == "f" then do
    t["COMPLETION"] = 0
    t["STATUS"] = 0
  end
  return t

::method isArgless
  use arg name
  return "ONTEXT ONACTUAL ONEXPECTED ONOPERATOR RANDOM ONLINE ONPROCEDURE ONPROC ONPACKAGE ONCONDID ONSUBCODE ONOFFSET UTCDATETIME UTCSECS UTCMICROSECS NULL NULLO SYSNULL EMPTY COLLATE MAINNAME ISMAIN PACKAGENAME SOURCELINE ONAREA ONCODE ONLOC ONSOURCE ONCHAR ONFILE ONKEY DATAFIELD DATE TIME DATETIME PLIRETV"~wordPos(name) > 0

/* .true: the argument is a reference to data, not an expression */
::method isVarRef
  use arg an, f
  if an~kind \== "REF" then return .false
  if an~ptr \== .nil then return .true
  nm = an~parts[1]~name
  thing = self~lookup(f, nm)
  if thing == .nil then return (self~findMemberPath(f, nm) \== .nil)
  return \(thing~isA(.PlEntry) | thing == "BUILTIN")

/* IOR and IEOR over two strings of bits of one length */
::method bitCombine
  use arg name, x, y
  o = .mutableBuffer~new
  do i = 1 to x~length
    a = x~subchar(i)
    b = y~subchar(i)
    if name == "IOR" then o~append((a | b))
    else if name == "IEOR" then o~append((a && b))
    else o~append((a & b))
  end
  return o~string

/* .true: ABS of one COMPLEX value */
::method takesComplex
  use arg name, a
  if name \== "ABS" then return .false
  if a~items \= 1 then return .false
  return a[1]~t~kind == "CPLX"

::method isPseudo
  use arg name
  if "SUBSTR ONSOURCE ONCHAR UNSPEC STRING REAL IMAG"~wordPos(name) > 0 then return .true
  return (name == "COMPLETION" | name == "STATUS") & self~dialect~name == "f"

/* LR, ROUND, under USAGE(ROUND(ANS)): sign(x) * b**(e-n) * floor(abs(x) * b**(n-e) + 1/2), b = 16 or 2, */
/* and e the exponent of x, whose fraction lies from 1/b up to 1                                        */
::method roundFloat
  use arg v, n
  numeric digits 40
  if v = 0 then return v
  b = (self~dialect~floatMax < 1E100)~?(16, 2)
  a = v~abs
  e = 0
  do while a >= 1
    a = a / b
    e = e + 1
  end
  do while a * b < 1
    a = a * b
    e = e - 1
  end
  r = ((v~abs * b ** (n - e)) + 0.5)~floor * b ** (e - n)
  return v~sign * r

/* ADDR(SUBSTR(C, i)): a place inside a string. The manual names variables only; programs for the later */
/* compilers write it, and it can mean one thing                                                        */
::method addrOfPart
  use arg given, f
  if self~dialect~name == "f" | self~dialect~subsetG then,
    self~refuse("FLAVOUR", "ADDR takes a variable, and SUBSTR is a function: in this flavour lay an array of CHARACTER(1) over the string and take ADDR of its element")
  if given == .nil then self~refuse("ARGUMENTS", "SUBSTR needs a string and a place")
  if given~items < 2 then self~refuse("ARGUMENTS", "SUBSTR needs a string and a place")
  if \self~isVarRef(given[1], f) then self~refuse("ARGUMENTS", "ADDR of SUBSTR needs a variable")
  st = self~resolveRef(given[1], f)
  if \st~isA(.PlVar) then self~refuse("ARGUMENTS", "ADDR of SUBSTR needs one CHARACTER variable")
  if st~t~kind \== "CHAR" then self~refuse("ARGUMENTS", "ADDR of SUBSTR needs a CHARACTER variable, and" st~name "is" st~t~text)
  i = self~intOf(self~ev(given[2], f))
  if i < 1 | i > st~t~len then self~refuse("STRING_RANGE", "ADDR(SUBSTR("st~name","i")) lies outside the string of" st~t~len)
  self~note("ADDR_OF_SUBSTR", "ADDR(SUBSTR("st~name","i")): the manual has ADDR of variables only. It is taken as the place of that character")
  self~addressTaken = .true
  skip = i - 1
  if st~t~varying = 1 then if st~t~varKind \== "Z" then skip = skip + st~t~extraBytes
  p = .PlVal~new(st, .PlType~other("PTR"))
  if skip = 0 then return p
  return self~movePointer(p, skip, "ADDR(SUBSTR)")

/* CALL of a built-in subroutine; .true when it was one */
::method builtinCall
  use arg name, argNodes, f
  argc = 0
  if argNodes \== .nil then argc = argNodes~items
  if "PLIRETC PLIDUMP PLIFILL PLIMOVE PLIOVER PLIFREE PLIDELETE QUICKSORT QUICKSORTX PLICOMMIT PLIROLLBACK PLIRCVMSG PLIIOFDB PLIOPNFDB"~wordPos(name) > 0 then do
    why = self~dialect~checkBuiltin(name, argc)
    if why \== "" then self~refuse("FLAVOUR", why)
  end
  select
    when name == "PLICOMMIT" then do
      /* the argument describes the boundary for the notify object of STRCMTCTL: nothing here reads it */
      if argc > 1 then self~refuse("ARGUMENTS", "PLICOMMIT takes one argument at most")
      if argc = 1 then self~toChar(self~scalar(self~ev(argNodes[1], f)))
      self~dbBoundary(.false)
      return .true
    end
    when name == "PLIROLLBACK" then do
      if argc > 0 then self~refuse("ARGUMENTS", "PLIROLLBACK has no arguments")
      self~dbBoundary(.true)
      return .true
    end
    when name == "PLIRCVMSG" then do
      if argc \= 3 then self~refuse("ARGUMENTS", "PLIRCVMSG takes three variables: the identifier of the message, its data and its reference key")
      if self~condStack~items > 0 then self~refuse("UNSUPPORTED", "PLIRCVMSG in an ON-unit asks for the message of OS/400 that raised the condition: no operating system is here to send one. ONCODE, ONFILE and ONKEY tell what happened")
      /* outside an ON-unit it gives blanks (manual p. 15-18) */
      do a over argNodes
        self~store(self~resolveRef(a, f), .PlVal~new("", .PlType~char(0)))
      end
      return .true
    end
    when name == "PLIIOFDB" | name == "PLIOPNFDB" then,
      self~refuse("UNSUPPORTED", name "copies a feedback area of OS/400: how it is laid out is in the manuals of the system, and no system is here to fill it")
    when name == "PLIRETC" then do
      if argc <> 1 then self~refuse("ARGUMENTS", "PLIRETC needs the return code")
      self~retcode = self~intOf(self~ev(argNodes[1], f))
      return .true
    end
    when (name~left(6) == "PLISRT" | name~left(6) == "IHESRT") & "A B C D"~wordPos(name~substr(7)) > 0 then do
      /* IHESRTA to IHESRTD are the names PL/I (F) had for the same four */
      if name~left(3) == "PLI" then do
        why = self~dialect~checkBuiltin(name, argc)
        if why \== "" then self~refuse("FLAVOUR", why)
      end
      self~sortCall(name, argNodes, f)
      return .true
    end
    when name == "PLIFILL" | name == "PLIMOVE" | name == "PLIOVER" then do
      self~bytesCall(name, argNodes, f)
      return .true
    end
    when name == "QUICKSORTX" then do
      self~sortX(argNodes, f)
      return .true
    end
    when name == "QUICKSORT" then do
      cells = self~lineOfCells(name, argNodes, f)
      held = .array~new
      do c over cells
        self~notConstant(c, "QUICKSORT would change it")
        held~append(self~load(c))
      end
      held~stableSortWith(.PlValueOrder~new(self))
      do i = 1 to cells~items
        self~store(cells[i], held[i])
      end
      return .true
    end
    when name == "PLIFREE" | name == "PLIDELETE" then do
      if argc \= 1 then self~refuse("ARGUMENTS", name "takes one" (name == "PLIFREE")~?("pointer", "handle"))
      v = self~scalar(self~ev(argNodes[1], f))
      if v~t~kind \== "PTR" then self~refuse("ARGUMENTS", name "takes a" (name == "PLIFREE")~?("POINTER", "HANDLE")", and is given" v~t~text)
      if name == "PLIDELETE" & v~t~handleOf == .nil then self~refuse("ARGUMENTS", "PLIDELETE takes a HANDLE, and is given a POINTER: PLIFREE(p) frees what a pointer shows")
      if v~v~isA(.String) then self~refuse("NULL_POINTER", name "is given a" v~t~text~lower~word(1) "that is NULL")
      if v~v~freed = 1 then self~refuse("USE_AFTER_FREE", name "is given a" v~t~text~lower~word(1) "to storage that has been freed")
      if self~heap[v~v] == .nil then self~refuse("FREE", name":" v~v~name "is not storage that the function ALLOCATE or NEW gave, from its start (LR)")
      self~markFreed(v~v)
      return .true
    end
    when name == "PLICKPT" | name == "PLICANC" then do
      self~note("CHECKPOINT", name": there are no checkpoints here; the program goes on with the return code 0")
      self~retcode = 0
      return .true
    end
    when name == "PLIREST" then self~refuse("UNSUPPORTED", "PLIREST starts the program again from its last checkpoint, and there are none here")
    /* the same for PL/I (F): Subroutine Library Program Logic Manual, GY28-6801, Object-Time Dump */
    when self~dialect~name == "f" & (name == "IHECKPT" | name == "IHECKPS") then do
      self~note("CHECKPOINT", name": there are no checkpoints here; the program goes on with the return code 0")
      self~retcode = 0
      return .true
    end
    when self~dialect~name == "f" & name == "IHESARC" then do
      if argc \= 1 then self~refuse("ARGUMENTS", "IHESARC needs the return code")
      self~retcode = self~intOf(self~ev(argNodes[1], f))
      return .true
    end
    when self~dialect~name == "f" & "IHEDUMC IHEDUMJ IHEDUMT IHEDUMP"~wordPos(name) > 0 then do
      stops = (name == "IHEDUMT" | name == "IHEDUMP")
      self~note("PLIDUMP", name "is called; the variables are in the result of the run, no dump is printed" || (stops)~?(". The program ends here, as" name "says", ""))
      if stops then self~xSTOP(.nil, f)
      return .true
    end
    when name == "PLIDUMP" then do
      self~note("PLIDUMP", "PLIDUMP is called; the variables are in the result of the run, no dump is printed")
      return .true
    end
    otherwise return .false
  end

/* the cells of the array that QUICKSORT and BINSEARCH take: one dimension, single values */
::method lineOfCells
  use arg name, argNodes, f
  if name == "QUICKSORT" then self~needArgs(name, argNodes, 1, 1)
  st = self~ev(argNodes[1], f)
  if \st~isA(.PlArray) then self~refuse("ARGUMENTS", name "takes an array")
  if st~dims~items \= 1 then self~refuse("ARGUMENTS", name "takes an array of one dimension")
  do c over st~cells
    if \c~isA(.PlVar) then self~refuse("ARGUMENTS", name "takes an array of single values, not of structures")
    if c~t~kind == "CPLX" then self~refuse("ARGUMENTS", name "takes no COMPLEX values: they have no order")
  end
  return st~cells

/* PLIFILL(to, byte, n), PLIMOVE(to, from, n), PLIOVER(to, from, n): bytes, with */
/* no conversion. The bytes are those that UNSPEC sees.                          */
::method bytesCall
  use arg name, argNodes, f
  self~needArgs(name, argNodes, 3, 3)
  n = self~intOf(self~ev(argNodes[3], f))
  to = self~rangeAt(name, argNodes[1], f, n, .true)
  if name == "PLIFILL" then do
    y = self~scalar(self~ev(argNodes[2], f))
    ok = (y~t~kind == "CHAR" & y~t~varying \= 1)
    if ok then ok = (y~v~length = 1)
    if \ok then self~refuse("ARGUMENTS", "the second argument of PLIFILL is a CHARACTER(1) value that is not VARYING")
    self~writeRange(name, to, self~dialect~toStorage(y~v)~copies(n))
    return
  end
  from = self~rangeAt(name, argNodes[2], f, n)
  if n = 0 then return
  if self~twoCodes then do
    raw = self~bothImages(from[1], name)
    a = from[2] + 1
    self~writeRange(name, to, raw[1]~substr(a, n), raw[2]~substr(a, n), .array~of(raw[3]~substr(a, n), raw[4]~substr(a, n)))
    return
  end
  raw = self~topBytes(from[1], name)
  self~writeRange(name, to, raw[1]~substr(from[2] + 1, n), raw[2]~substr(from[2] + 1, n))

/* the name of the procedure that a statement stands in */
::method procedureOf
  use arg f
  g = f
  do while g \== .nil
    if g~block~kind == "PROC" then return g~block~names[1]
    g = g~parent
  end
  return ""

/* SUBSTR(X, i, j) = ... of a string that has no value yet: these characters have one now */
::method partOfString
  use arg st, argNodes, val, f
  n = st~t~len
  i = self~intOf(self~ev(argNodes[2], f))
  j = n - i + 1
  if argNodes~items > 2 then j = self~intOf(self~ev(argNodes[3], f))
  r = self~rangeCheck("SUBSTR", n, i, j)
  if r[2] = 0 then return
  if st~t~kind == "BIT" then piece = self~toBit(val)~left(r[2], "0")
  else do
    piece = self~toChar(val)
    if piece~length > r[2] then if piece~substr(r[2] + 1)~strip \== "" then self~note("STRING_CUT", "'"piece"' is cut to the" r[2] "characters that SUBSTR names, and nothing is said")
    piece = piece~left(r[2])
  end
  h = st~holes
  if h == .nil then h = .array~of(" "~copies(n), "0"~copies(n))
  h[1] = h[1]~overlay(piece, r[1], r[2])
  h[2] = h[2]~overlay("1"~copies(r[2]), r[1], r[2])
  st~holes = h
  self~holesSeen = .true
  if h[2]~verify("1") > 0 then return
  st~holes = .nil
  self~store(st, .PlVal~new(h[1], st~t))

/* SUBSTR(X, i, j) where X has a value in those places only; .nil when this is not such a case */
::method partRead
  use arg argNodes, f
  if argNodes == .nil then return .nil
  if argNodes~items < 2 | argNodes~items > 3 then return .nil
  if \self~isVarRef(argNodes[1], f) then return .nil
  st = self~resolveRef(argNodes[1], f)
  if \st~isA(.PlVar) then return .nil
  if st~v \== .nil | st~bad \== .nil | \st~t~isString then return .nil
  if st~t~varying = 1 then return .nil
  n = st~t~len
  i = self~intOf(self~ev(argNodes[2], f))
  j = n - i + 1
  if argNodes~items = 3 then j = self~intOf(self~ev(argNodes[3], f))
  r = self~rangeCheck("SUBSTR", n, i, j)
  if st~holes == .nil then if r[2] > 0 then return .nil
  if r[2] > 0 then if st~holes[2]~substr(r[1], r[2])~verify("1") > 0 then return .nil
  s = ""
  if r[2] > 0 then s = st~holes[1]~substr(r[1], r[2])
  if st~t~kind == "BIT" then return .PlVal~new(s, .PlType~bit(s~length))
  return .PlVal~new(s, .PlType~char(s~length))

/* the type of an operand without evaluating it: a constant or a variable; .nil for the rest */
::method quietType
  use arg an, f
  k = an~kind
  if k == "PAREN" then return self~quietType(an~rhs, f)
  if k == "NUM" | k == "STR" | k == "BITC" then return self~ev(an, f)~t
  if k == "UN" then do
    if an~op == "-" & an~rhs~kind == "NUM" then return self~ev(an~rhs, f)~t
    return .nil
  end
  if \self~isVarRef(an, f) then return .nil
  st = self~resolveRef(an, f)
  if \st~isA(.PlVar) then return .nil
  return st~t

::method pseudo
  use arg name, argNodes, val, f
  if "SUBSTR STRING"~wordPos(name) > 0 then if argNodes~items > 0 then do
    an = argNodes[1]
    if an \== .nil then if an~kind \== "REF" then self~refuse("ARGUMENTS", name "as a target takes a variable: an expression or a constant cannot be stored into")
  end
  select
    when name == "COMPLETION" | name == "STATUS" then self~eventPseudo(name, argNodes, val, f)
    when name == "SUBSTR" then do
      if argNodes~items < 2 then self~refuse("ARGUMENTS", "SUBSTR as a target needs the string and a position")
      st = self~resolveRef(argNodes[1], f)
      if \st~isA(.PlVar) then self~refuse("TYPE", "SUBSTR as a target needs a string variable")
      if \st~t~isString then self~refuse("TYPE", "SUBSTR as a target needs a string variable;" st~name "is" st~t~text)
      if self~partSeen then if self~partString(st) then do
        /* some of its characters are not there or have no value: those written are all that matters */
        i = self~intOf(self~ev(argNodes[2], f))
        j = st~t~len - i + 1
        if argNodes~items > 2 then j = self~intOf(self~ev(argNodes[3], f))
        r = self~rangeCheck("SUBSTR", st~t~len, i, j)
        if r[2] > 0 then do
          p = self~placeOf(st)
          if p[2] + r[1] - 1 + r[2] > self~topSize(p[1]) then self~refuse("OVERLAY", "SUBSTR of" st~name "reaches behind the end of" p[1]~name)
          s = self~toChar(val)~left(r[2])
          s = self~dialect~toStorage(s)
          self~writeRange("SUBSTR", .array~of(p[1], p[2] + r[1] - 1), s)
        end
        return
      end
      if st~v == .nil & st~t~varying \= 1 then if st~bad == .nil & st~part == .nil & st~overlay == .nil & st~unionOf == .nil then do
        self~partOfString(st, argNodes, val, f)
        return
      end
      cur = self~load(st)~v
      i = self~intOf(self~ev(argNodes[2], f))
      j = cur~length - i + 1
      if argNodes~items > 2 then j = self~intOf(self~ev(argNodes[3], f))
      r = self~rangeCheck("SUBSTR", cur~length, i, j)
      i = r[1]
      j = r[2]
      if st~t~kind == "BIT" then piece = self~toBit(val)~left(j, "0")
      else do
        piece = self~toChar(val)
        if piece~length > j then if piece~substr(j + 1)~strip \== "" then self~note("STRING_CUT", "'"piece"' is cut to the" j "characters that SUBSTR names, and nothing is said")
        piece = piece~left(j)
      end
      new = cur~left(i - 1) || piece || cur~substr(i + j)
      if st~recAs \== .nil & j > 0 then if st~recAs[1] == cur then st~recAs = .array~of(new, st~recAs[2]~overlay(self~dialect~toRecord(piece), i), st~recAs[3]~overlay("0"~copies(j), i))
      self~store(st, .PlVal~new(new, st~t))
    end
    when name == "REAL" | name == "IMAG" then do
      if argNodes~items \= 1 then self~refuse("ARGUMENTS", name "as a target takes one COMPLEX variable")
      if argNodes[1]~kind \== "REF" then self~refuse("ARGUMENTS", name "as a target takes one COMPLEX variable")
      st = self~resolveRef(argNodes[1], f)
      if \st~isA(.PlVar) then self~refuse("TYPE", name "as a target takes a single COMPLEX variable")
      if st~t~kind \== "CPLX" then self~refuse("TYPE", name "as a target takes a COMPLEX variable;" st~name "is" st~t~text)
      pt = st~t~partType
      new = self~convert(val, pt)
      if st~v == .nil then do
        /* the one part has a value now; with the other the variable has */
        h = st~holes
        if h == .nil then h = .array~of(.nil, .nil)
        h[(name == "REAL")~?(1, 2)] = new
        st~holes = h
        if h[1] \== .nil & h[2] \== .nil then do
          st~holes = .nil
          self~store(st, self~cplxOf(h[1], h[2], pt))
        end
        return
      end
      if name == "REAL" then self~store(st, self~cplxOf(new, st~v~word(2), pt))
      else self~store(st, self~cplxOf(st~v~word(1), new, pt))
    end
    when name == "UNSPEC" then do
      if argNodes~items \= 1 then self~refuse("ARGUMENTS", "UNSPEC as a target takes one variable")
      if \self~isVarRef(argNodes[1], f) then self~refuse("ARGUMENTS", "UNSPEC as a target takes a variable: pseudovariables cannot be nested, and a constant has no bits to change")
      st = self~resolveRef(argNodes[1], f)
      if st~isA(.PlArray) then if self~unspecRule(st) then do
        do c over st~cells
          self~unspecStore(c, val)
        end
        return
      end
      if st~isA(.PlStruct) then self~unspecRule(st)
      self~unspecStore(st, val)
    end
    when name == "ONSOURCE" | name == "ONCHAR" then do
      info = self~condInfo
      if info == .nil then self~refuse("CONDITION", name "is assigned to outside an ON-unit")
      if info~onsource == .nil then self~refuse("CONDITION", name "is assigned to, and the condition" info~name "has no source string")
      new = self~toChar(val)
      if name == "ONCHAR" then do
        src = info~onsource
        at = src~pos(info~onchar)
        if info~oncharAt \== .nil then at = info~oncharAt
        if at = 0 then at = 1
        new = src~overlay(new~left(1), at)
      end
      else new = new~left(info~onsource~length)
      info~onsource = new
      info~fixed = 1
    end
    when name == "STRING" then do
      /* the characters go to the members one after another, each its own length */
      why = self~dialect~checkBuiltin("STRING", 1)
      if why \== "" then self~refuse("FLAVOUR", why)
      if argNodes~items \= 1 then self~refuse("ARGUMENTS", "STRING as a target takes one variable")
      st = self~resolveRef(argNodes[1], f)
      leaves = .array~new
      self~leaves(st, leaves)
      text = self~toChar(val)
      at = 1
      do v over leaves
        k = v~t~kind
        if k == "CHAR" then n = v~t~len
        else if k == "PIC" then n = v~t~pic~len
        else self~refuse("TYPE", "STRING as a target needs CHARACTER or PICTURE members;" v~name "is" v~t~text)
        piece = text~substr(at, n)
        at = at + n
        if k == "PIC" then do
          v~v = .nil
          v~bad = piece~c2x
          num = v~t~pic~value(piece)
          if num \== .nil then do
            v~v = num
            v~bad = .nil
          end
          if v~overlay \== .nil then self~flushOverlay(v~overlay, v)
        end
        else self~store(v, .PlVal~new(piece, .PlType~char(n)))
      end
    end
    otherwise self~refuse("UNSUPPORTED", name "as the target of an assignment is not supported")
  end

/* (start, length) of a substring, after STRINGRANGE has had its say */
::method rangeCheck
  use arg fn, len, i, j
  if i >= 1 & j >= 0 & i + j - 1 <= len then return .array~of(i, j)
  /* AS/400: a length below zero in a variable gives the null string (manual p. 15-23) */
  if self~dialect~subsetG & i >= 1 & i <= len + 1 & j < 0 then do
    self~note("SUBSTR_NEGATIVE", fn "from position" i "has the length" j": in this flavour that is the null string, in others an error")
    return .array~of(1, 0)
  end
  what = fn "from position" i "for" j "characters lies outside the string of" len
  if \self~isEnabled("STRINGRANGE") then,
    self~refuse("STRING_RANGE", what"; STRINGRANGE is not enabled, so the real program would read or write storage outside the string")
  self~raiseCond("STRINGRANGE", 350, what)
  a = max(i, 1)
  b = min(i + j - 1, len)
  if b < a then return .array~of(1, 0)
  return .array~of(a, b - a + 1)

/* may a search start at place n? Outside lo to hi STRINGRANGE is raised, and after */
/* a normal return the function gives 0; disabled, the real answer is not defined     */
::method startOk
  use arg fn, n, lo, hi
  if n >= lo & n <= hi then return .true
  what = fn": the starting place" n "is outside" lo "to" hi
  if \self~isEnabled("STRINGRANGE") then,
    self~refuse("STRING_RANGE", what"; STRINGRANGE is not enabled, so what the real program answers is not defined")
  self~raiseCond("STRINGRANGE", 350, what)
  return .false

::method needArgs
  use arg name, args, lo, hi
  n = 0
  if args \== .nil then n = args~items
  if n < lo | n > hi then do
    if lo = hi then self~refuse("ARGUMENTS", name "takes" lo "argument(s) and is given" n)
    self~refuse("ARGUMENTS", name "takes" lo "to" hi "arguments and is given" n)
  end

/* the common arithmetic type of some values, as + would see them */
::method commonArith
  use arg vals
  if self~dialect~subsetG then self~noFractionBesideBinary(vals)
  base = "DEC"
  flt = .false
  do v over vals
    if v~t~base == "BIN" then base = "BIN"
    if v~t~kind == "FLOAT" then flt = .true
  end
  if flt then do
    p = 1
    do v over vals
      p = max(p, self~floatPrec(v~t, base))
    end
    return .PlType~float(base, p)
  end
  ip = -99
  q = 0
  widest = 0
  do v over vals
    x = self~toBase(v, base)
    ip = max(ip, x[2] - x[3])
    q = max(q, x[3])
    widest = max(widest, x[2])
  end
  return .PlType~fixed(base, min(self~calcP(base, widest), ip + q), q)

::method asFloat
  use arg v
  t = .PlType~float(v~t~base, min(v~t~p, self~dialect~floatLimit(v~t~base)))
  return .PlVal~new(self~toFloat(v~v, t), t)

/* SC09-1156 p. 9-5: MAX, MIN, MOD and DIVIDE too take no decimal operand with a fraction beside a binary one */
::method noFractionBesideBinary
  use arg vals
  bin = .false
  part = .false
  do v over vals
    if v~t~kind \== "FIXED" then return
    if v~t~base == "BIN" then bin = .true
    else if v~t~q \= 0 then part = .true
  end
  if bin & part then,
    self~refuse("FLAVOUR", "a built-in function with a FIXED DECIMAL value that has a fraction and a FIXED BINARY one: in this flavour the scale factor must be zero (manual p. 9-5). Use DECIMAL(...) or BINARY(...) to say which arithmetic is meant")

/* LR, UNSPEC, and USAGE(UNSPEC(IBM | ANS)) in the Programming Guide. .true: an array goes element by element. */
::method unspecRule
  use arg st
  rule = self~dialect~unspecOfAggregates
  if rule == "ALL" then return .false
  if rule == "NONE" then self~refuse("FLAVOUR", "UNSPEC of" st~name": it takes a scalar variable in this flavour (manual p. 15-25). Name one member, or lay a CHARACTER variable over it with BASED and ADDR")
  if rule == "ANS" then do
    if self~layoutable(st) then if self~rawBytes(st)[3]~pos("P") > 0 then self~refuse("AGGREGATE", "UNSPEC of" st~name": USAGE(UNSPEC(ANS)) allows it only for an aggregate without padding bytes, and this one has them. HEX("st~name") shows the bytes")
    return .false
  end
  if st~isA(.PlArray) then if st~cells~items > 0 then if st~cells[1]~isA(.PlVar) then return .true
  self~refuse("AGGREGATE", "UNSPEC of the structure" st~name": the compiler option USAGE(UNSPEC(IBM)), which is the default, does not allow it. With *PROCESS USAGE(UNSPEC(ANS)); or --options 'USAGE(UNSPEC(ANS))' it is one string of bits, if there are no padding bytes; HEX("st~name") shows the bytes too")

/* UNSPEC(st) = val: the bits go in as they are */
::method unspecStore
  use arg st, val
  if st~isA(.PlVar) then if st~t~kind == "BIT" & st~t~varying \= 1 then do
    self~store(st, .PlVal~new(self~toBit(val)~left(st~t~len, "0"), st~t))
    return
  end
  if \self~layoutable(st) then self~refuse("OVERLAY", "UNSPEC of" st~name": only CHARACTER, PICTURE, FIXED, FLOAT, COMPLEX, POINTER and BIT of fixed length have their bytes modelled")
  n = self~sizeOf(st)
  bits = self~toBit(val)~left(n * 8, "0")
  bytes = bits~b2x~x2c
  if st~isA(.PlStruct) | st~isA(.PlArray) then self~padStore(st~name, self~rawBytes(st)[3], bytes)
  self~fillFrom(st, bytes, "1"~copies(n), 1, 1, n)
  self~flushStorage(st)

/* An operand as it is once it is in the base of the result: a decimal fraction that */
/* meets a binary operand becomes binary first, as with the infix operators.         */
/* commonArith has written the note when the value changes.                          */
::method inBase
  use arg x, t
  if t~kind \== "FIXED" | t~base \== "BIN" | x~t~base == "BIN" then return x
  return .PlVal~new(self~truncScale(x~v, "BIN", self~ceil332(x~t~q)), x~t)

::method fitType
  use arg v, t
  if t~kind == "FLOAT" then return .PlVal~new(self~toFloat(v, t), t)
  return .PlVal~new(self~fitFixed(v, t, "expr"), t)

/* The functions of a COMPLEX argument; formulas and principal values as in C28-8201-1, section G. */
/* The two parts, with 40 digits                                                                   */
::method complexMath
  use arg name, x, y, t
  numeric digits 40
  d = 40
  select case name
    when "EXP" then do
      e = rxCalcExp(x, d)
      return e * rxCalcCos(y, d, "R") e * rxCalcSin(y, d, "R")
    end
    when "LOG" then do
      if x = 0 & y = 0 then self~raiseError(self~mathCode("LOG", t), "LOG of zero")
      return rxCalcLog(x * x + y * y, d) / 2 self~angle(x, y)
    end
    when "SQRT" then do
      r = rxCalcSqrt(x * x + y * y, d)
      if r = 0 then return 0 0
      /* the larger part first: the other comes from it without a loss of digits */
      u = rxCalcSqrt((r + x~abs) / 2, d)
      w = y~abs / (2 * u)
      if x < 0 then parse value u w with w u
      if y < 0 then w = -w
      return u w
    end
    when "SIN" then return rxCalcSin(x, d, "R") * self~hyper(1, y) rxCalcCos(x, d, "R") * self~hyper(-1, y)
    when "COS" then return rxCalcCos(x, d, "R") * self~hyper(1, y) (-rxCalcSin(x, d, "R") * self~hyper(-1, y))
    when "SINH" then return self~hyper(-1, x) * rxCalcCos(y, d, "R") self~hyper(1, x) * rxCalcSin(y, d, "R")
    when "COSH" then return self~hyper(1, x) * rxCalcCos(y, d, "R") self~hyper(-1, x) * rxCalcSin(y, d, "R")
    when "TAN" then return self~complexQuotient(self~complexMath("SIN", x, y, t), self~complexMath("COS", x, y, t), name)
    when "TANH" then return self~complexQuotient(self~complexMath("SINH", x, y, t), self~complexMath("COSH", x, y, t), name)
    when "ATANH" then do
      if y = 0 & x~abs = 1 then self~raiseError(self~mathCode("ATANH", t), "ATANH of" x)
      parse value self~complexQuotient((1 + x) y, (1 - x) (-y), name) with a b
      parse value self~complexMath("LOG", a, b, t) with a b
      return a / 2 b / 2
    end
    when "ATAN" then do
      /* -I * ATANH(I * x) */
      if x = 0 & y~abs = 1 then self~raiseError(self~mathCode("ATAN", t), "ATAN of" y"I")
      parse value self~complexMath("ATANH", -y, x, t) with a b
      return b (-a)
    end
    otherwise self~refuse("ARGUMENTS", name "takes a real argument, and is given a COMPLEX one")
  end

/* sinh (sign -1) and cosh (sign 1); near zero sinh takes its series, where the difference would lose digits */
::method hyper
  use arg sign, x
  numeric digits 40
  if sign < 0 & x~abs < 0.5 then do
    term = x
    sum = x
    do k = 2 by 2 until term~abs < 1E-60
      term = term * x * x / (k * (k + 1))
      sum = sum + term
    end
    return sum
  end
  e = rxCalcExp(x, 40)
  return (e + sign / e) / 2

/* the angle of the point (x, y), above -pi and up to pi */
::method angle
  use arg x, y
  numeric digits 40
  quarter = rxCalcArcTan(1, 40, "R")
  select
    when x = 0 then return 2 * quarter * y~sign
    when x > 0 then return rxCalcArcTan(y / x, 40, "R")
    when y < 0 then return rxCalcArcTan(y / x, 40, "R") - 4 * quarter
    otherwise return rxCalcArcTan(y / x, 40, "R") + 4 * quarter
  end

::method complexQuotient
  use arg top, under, name
  numeric digits 40
  parse var top a b
  parse var under c d
  den = c * c + d * d
  if den = 0 then self~refuse("UNDEFINED", name "has no value there: the divisor is zero")
  return (a * c + b * d) / den (b * c - a * d) / den

::method math
  use arg name, x, t
  /* worked out with 40 digits and rounded once, to what the type holds */
  numeric digits 40
  d = 40
  pi2 = 1.57079632679489661923132169163975144209858469968755
  select
    when name == "SQRT" then do
      if x < 0 then self~raiseError(self~mathCode("SQRT", t), "SQRT of the negative number" self~plain(x))
      r = rxCalcSqrt(x, d)
    end
    when name == "EXP" then r = rxCalcExp(x, d)
    when name == "LOG" | name == "LOG10" | name == "LOG2" then do
      if x <= 0 then self~raiseError(self~mathCode("LOG", t), name "of" self~plain(x)", which is not above zero")
      if name == "LOG" then r = rxCalcLog(x, d)
      else if name == "LOG10" then r = rxCalcLog10(x, d)
      else r = rxCalcLog(x, d) / rxCalcLog(2, d)
    end
    when name == "SIN" then r = rxCalcSin(x, d, "R")
    when name == "COS" then r = rxCalcCos(x, d, "R")
    when name == "TAN" then r = rxCalcTan(x, d, "R")
    when name == "SIND" then r = rxCalcSin(x, d, "D")
    when name == "COSD" then r = rxCalcCos(x, d, "D")
    when name == "TAND" then r = rxCalcTan(x, d, "D")
    when name == "ATAN" then r = rxCalcArcTan(x, d, "R")
    when name == "ASIN" | name == "ACOS" then do
      if x~abs > 1 then self~raiseError(self~mathCode("ASIN", t), name "of" self~plain(x)", which is outside -1 to 1")
      /* near 1 and -1 by way of 1 - |x|, which is exact */
      if x~abs < 0.5 then do
        r = rxCalcArcTan(x / rxCalcSqrt(1 - x * x, d), d, "R")
        if name == "ACOS" then r = pi2 - r
      end
      else do
        r = 0
        if x~abs < 1 then r = 2 * rxCalcArcTan(rxCalcSqrt((1 - x~abs) / (1 + x~abs), d), d, "R")
        if name == "ACOS" then do
          if x < 0 then r = 2 * pi2 - r
        end
        else r = (pi2 - r) * x~sign
      end
    end
    when (name == "SINH" | name == "TANH") & x~abs < 0.1 then do
      /* the series: the difference of two numbers near 1 would lose the last digits */
      term = x
      r = x
      do k = 2 by 2 while term~abs > r~abs * 1E-41
        term = term * x * x / (k * (k + 1))
        r = r + term
      end
      if name == "TANH" then r = r / ((rxCalcExp(x, d) + rxCalcExp(-x, d)) / 2)
    end
    when name == "SINH" then r = (rxCalcExp(x, d) - rxCalcExp(-x, d)) / 2
    when name == "COSH" then r = (rxCalcExp(x, d) + rxCalcExp(-x, d)) / 2
    when name == "TANH" then do
      if x~abs > 50 then r = x~sign
      else r = (rxCalcExp(x, d) - rxCalcExp(-x, d)) / (rxCalcExp(x, d) + rxCalcExp(-x, d))
    end
    when name == "ATANH" then do
      if x~abs >= 1 then self~raiseError(self~mathCode("ATANH", t), "ATANH of" self~plain(x)", which is not inside -1 to 1")
      if x~abs < 0.1 then do
        term = x
        r = x
        do k = 3 by 2 while term~abs > r~abs * 1E-41
          term = term * x * x
          r = r + term / k
        end
      end
      else r = rxCalcLog((1 + x) / (1 - x), d) / 2
    end
    when name == "ERF" | name == "ERFC" then do
      if x~abs < 3 then do
        /* the series of erf */
        term = x
        r = x
        do k = 1 to 200 while term~abs > x~abs * 1E-41
          term = -term * x * x / k
          r = r + term / (2 * k + 1)
        end
        r = r * 2 / 1.77245385090551602729816748334114518279755
        if name == "ERFC" then r = 1 - r
      end
      else do
        /* the continued fraction of erfc */
        z = x~abs
        c = z
        do k = 120 to 1 by -1
          c = z + (k / 2) / c
        end
        r = 0
        if z < 100 then r = rxCalcExp(-z * z, d) / (c * 1.77245385090551602729816748334114518279755)
        if x < 0 then r = 2 - r
        if name == "ERF" then r = 1 - r
      end
    end
    when name == "GAMMA" | name == "LOGGAMMA" then do
      if x <= 0 then self~raiseError(self~mathCode("LOG", t), name "of" self~plain(x)", which is not above zero")
      /* move up to where Stirling's series is good, then come back */
      z = x
      low = 1
      do while z < 60
        low = low * z
        z = z + 1
      end
      u = 1 / (z * z)
      tail = (1/12 - u * (1/360 - u * (1/1260 - u * (1/1680 - u * (1/1188 - u * (691/360360 - u * (1/156 - u * (3617/122400 - u * (43867/244188 - u * 174611/125400))))))))) / z
      if name == "GAMMA" then do
        if x > 170 then self~raiseCond("OVERFLOW", 300, "GAMMA of" self~plain(x))
        r = rxCalcExp((z - 0.5) * rxCalcLog(z, d) - z + tail, d) * 2.50662827463100050241576528481104525300699 / low
        if x = x~trunc & x <= 23 then do
          r = 1
          do k = 2 to x - 1
            r = r * k
          end
        end
      end
      else do
        r = (z - 0.5) * rxCalcLog(z, d) - z + tail + 0.918938533204672741780329736405617639861397 - rxCalcLog(low, d)
        if x = 1 | x = 2 then r = 0
      end
    end
    otherwise r = rxCalcArcTan(x, d, "D")
  end
  if \r~datatype("N") then self~raiseError(1500, name "of" self~plain(x) "cannot be worked out")
  numeric digits self~storeDigits(t)
  return r / 1

/* the codes of the mathematical functions: for short, long and extended precision */
::method mathCode
  use arg name, t
  if self~dialect~subsetG then return 1201
  codes = .directory~new
  codes["SQRT"] = "1500 1501 1502"
  codes["LOG"] = "1504 1505 1503"
  codes["ATAN"] = "1510 1511 1521"
  codes["ATANH"] = "1514 1515 1522"
  codes["ASIN"] = "1518 1519 1520"
  d = self~storeDigits(t)
  return codes[name]~word((d = 7)~?(1, (d = 16)~?(2, 3)))

/* .true: a CHARACTER variable of fixed length of which only some bytes have a value, or lie inside its storage */
::method partString
  use arg st
  if \st~isA(.PlVar) then return .false
  if st~t~kind \== "CHAR" | st~t~varying = 1 then return .false
  if st~v \== .nil then return .false
  return (st~part \== .nil | self~bytesBeyond(st) > 0)

/* Characters that are no letters, digits or signs, in a program that has read records into CHARACTER variables: */
/* as characters they are turned from ASCII to EBCDIC, and as part of a number they should not be               */
::method noteCodes
  use arg name, st
  if \self~twoCodes | \st~isA(.PlVar) then return
  if st~t~kind \== "CHAR" | st~v == .nil then return
  if st~v~verify(xrange(" ", "~")) = 0 then return
  self~note("RECORD_CODES", name "of" st~name": it has bytes that are no printable characters, and this program has read records with ASCII text into CHARACTER variables. If they are part of a number in a record, this shows them as if they were ASCII characters turned into EBCDIC. With EBCDIC records (--ebcdic) there is no such doubt. A variable of the right type BASED on the record is right either way")
/* .true: what lies under this variable is a record in hand: its characters are in the code of the file */
::method inRecord
  use arg st
  link = st~overlay
  if link == .nil then return .false
  base = link[1]
  if \base~isA(.PlVar) then return .false
  return (base~recBytes \== .nil)

::method builtin
  use arg name, argNodes, f, n
  argc = 0
  if argNodes \== .nil then argc = argNodes~items
  /* A = A + SUM(B): inside an expression of arrays these take the whole array, not the element in hand */
  if self~elemAt > 0 then if "SUM PROD ANY ALL POLY STRING ALLCOMPARE BINSEARCH BINSEARCHX"~wordPos(name) > 0 then do
    at = self~elemAt
    count = self~elemCount
    dims = self~elemDims
    self~elemAt = 0
    r = self~builtin(name, argNodes, f, n)
    self~elemAt = at
    self~elemCount = count
    self~elemDims = dims
    return r
  end
  if self~holesSeen then if name == "SUBSTR" then do
    got = self~partRead(argNodes, f)
    if got \== .nil then return got
  end
  if self~partSeen then if name == "SUBSTR" & argc > 1 then if self~isVarRef(argNodes[1], f) then do
    st = self~resolveRef(argNodes[1], f)
    if self~partString(st) then do
      i = self~intOf(self~ev(argNodes[2], f))
      j = st~t~len - i + 1
      if argc > 2 then j = self~intOf(self~ev(argNodes[3], f))
      r = self~rangeCheck("SUBSTR", st~t~len, i, j)
      if r[2] = 0 then return .PlVal~new("", .PlType~char(0))
      if st~part \== .nil then if st~part[2]~substr(r[1], r[2])~pos("0") = 0 then do
        s = st~part[1]~substr(r[1], r[2])
        if self~inRecord(st) then s = self~dialect~fromRecord(s)
        else s = self~dialect~fromStorage(s)
        return .PlVal~new(s, .PlType~char(s~length))
      end
    end
  end
  /* the commonest take values only and are in every flavour: they go a short way */
  if argc = 0 | "SUBSTR INDEX MOD ABS MAX MIN DIVIDE TRUNC ROUND FLOOR CEIL DECIMAL FIXED FLOAT BINARY CHAR TRANSLATE VERIFY SIGN"~wordPos(name) = 0 | (argc > 2 & self~dialect~name \== "enterprise-zos") | self~dialect~subsetG then do
    why = self~dialect~checkBuiltin(name, argc)
    if why \== "" then self~refuse("FLAVOUR", why)
    if self~dialect~doubtBuiltin(name) then self~note("BUILTIN_DOUBTED", name "is taken as a built-in function; whether PL/I (F) has it is not known here, and no compiler has been asked yet")
    /* these take nothing: a value given to one of them is a mistake, not ignored */
    if argc > 0 then if "DATE TIME NULL NULLO SYSNULL EMPTY COLLATE MAINNAME ISMAIN PACKAGENAME SOURCELINE ONAREA PROCEDURENAME PROCNAME ONCODE ONLOC ONSOURCE ONCHAR ONFILE ONKEY DATAFIELD PLIRETV"~wordPos(name) > 0 then,
      self~refuse("ARGUMENTS", name "takes no argument and is given" argc)
    if name == "DIMENSION" then name = "DIM"
    if self~nameTable[name] == 1 then return self~laterBuiltin(name, argNodes, f, n)
    int31 = .PlType~fixed("BIN", self~dialect~intBits, 0)
  bif = .PlType~fixed("BIN", self~dialect~bifBits, 0)
    /* those that need the storage, not the value */
    select
      when name == "COMPLETION" | name == "STATUS" then return self~eventFunction(name, argNodes, f)
      when name == "ADDR" then do
        self~needArgs(name, argNodes, 1, 1)
        if argNodes[1]~kind \== "REF" then self~refuse("ARGUMENTS", "ADDR needs a variable")
        if argNodes[1]~parts[1]~name == "SUBSTR" & argNodes[1]~parts~items = 1 then if \self~isVarRef(argNodes[1], f) then return self~addrOfPart(argNodes[1]~parts[1]~args, f)
        st = self~resolveRef(argNodes[1], f)
        if st~isA(.PlEntry) | st~isA(.PlLabel) | st~isA(.PlFile) then self~refuse("ARGUMENTS", "ADDR needs a variable")
        self~notConstant(st, "ADDR of it is not modelled", .true)
        self~addressTaken = .true
        return .PlVal~new(st, .PlType~other("PTR"))
      end
      when name == "HANDLE" then do
        self~needArgs(name, argNodes, 1, 1)
        if argNodes[1]~kind \== "REF" then self~refuse("ARGUMENTS", "HANDLE needs a variable of a structure TYPE")
        st = self~resolveRef(argNodes[1], f)
        set = .nil
        if st~isA(.PlStruct) then set = st~structType
        if set == .nil then self~refuse("ARGUMENTS", "HANDLE needs a variable of a structure TYPE; ADDR gives a pointer to any other")
        self~notConstant(st, "HANDLE of it is not modelled", .true)
        self~addressTaken = .true
        return .PlVal~new(st, .PlType~handleTo(set))
      end
      when name == "VALID" then do
        self~needArgs(name, argNodes, 1, 1)
        if argNodes[1]~kind \== "REF" then self~refuse("ARGUMENTS", "VALID takes a variable with a PICTURE or FIXED DECIMAL")
        st = self~resolveRef(argNodes[1], f)
        if \st~isA(.PlVar) then self~refuse("ARGUMENTS", "VALID takes one PICTURE or FIXED DECIMAL variable")
        if st~t~kind \== "PIC" then if st~t~kind \== "FIXED" | st~t~base \== "DEC" then self~refuse("ARGUMENTS", "VALID takes a PICTURE or FIXED DECIMAL variable;" st~name "is" st~t~text)
        if st~bad \== .nil then return .PlVal~new(0, .PlType~bit(1))
        /* a value never set is refused as everywhere: what the bytes are is chance */
        self~load(st)
        return .PlVal~new(1, .PlType~bit(1))
      end
      when name == "OMITTED" | name == "PRESENT" then do
        self~needArgs(name, argNodes, 1, 1)
        an = argNodes[1]
        ok = (an~kind == "REF")
        if ok then ok = (an~ptr == .nil & an~parts~items = 1)
        if ok then ok = (an~parts[1]~args == .nil)
        if \ok then self~refuse("ARGUMENTS", name "takes the name of a parameter")
        pn = an~parts[1]~name
        g = f
        do while g \== .nil
          if g~vars~hasIndex(pn) then leave
          g = g~parent
        end
        ok = (g \== .nil)
        if ok then ok = (g~block~kind == "PROC")
        if ok then do
          list = g~block~params
          if g~altParams \== .nil then list = g~altParams
          ok = list~hasItem(pn)
        end
        if \ok then self~refuse("ARGUMENTS", name"("pn"):" pn "is not a parameter")
        d = g~block~declMap[pn]
        if d \== .nil then if d~byValue == 1 then self~refuse("ARGUMENTS", name"("pn"):" pn "is BYVALUE")
        gone = g~vars[pn]~isA(.PlOmitted)
        if name == "PRESENT" then gone = \gone
        return .PlVal~new((gone)~?(1, 0), .PlType~bit(1))
      end
      when "HUGE TINY EPSILON PLACES RADIX MAXEXP MINEXP"~wordPos(name) > 0 then do
        /* the tables of the manual, by the form that the flavour keeps FLOAT in */
        self~needArgs(name, argNodes, 1, 1)
        /* a constant, whatever the value: a variable need not have one yet */
        t = self~quietType(argNodes[1], f)
        if t == .nil then t = self~scalar(self~ev(argNodes[1], f))~t
        if t~kind \== "FLOAT" then self~refuse("ARGUMENTS", name "takes a FLOAT value, and is given" t~text)
        n = self~dialect~floatBytes(t)
        at = (n = 4)~?(1, (n = 8)~?(2, 3))
        hexa = (self~dialect~floatForm \== "IEEE")
        if hexa then do
          radix = 16
          places = "6 14 28"~word(at)
          high = 63
          low = "-64 -64 -50"~word(at)
        end
        else do
          radix = 2
          places = "24 53 113"~word(at)
          high = "128 1024 16384"~word(at)
          low = "-125 -1021 -16381"~word(at)
        end
        if at = 3 & \hexa then self~refuse("UNSUPPORTED", name "of extended FLOAT in the IEEE form: the machines differ, and which one is meant is not settled")
        whole = .PlType~fixed("BIN", 31, 0)
        select case name
          when "PLACES" then return .PlVal~new(places, whole)
          when "RADIX" then return .PlVal~new(radix, whole)
          when "MAXEXP" then return .PlVal~new(high, whole)
          when "MINEXP" then return .PlVal~new(low, whole)
          when "EPSILON" then r = radix ** (1 - places)
          when "HUGE" then r = (1 - radix ** (-places)) * radix ** high
          otherwise
            if hexa & at = 3 then self~refuse("UNSUPPORTED", "TINY of extended FLOAT: the least exponent in the manual is not that of the form")
            r = radix ** (low - 1)
        end
        return self~fitType(r, t)
      end
      when name == "BINSEARCH" then do
        self~needArgs(name, argNodes, 2, 4)
        cells = self~lineOfCells(name, argNodes, f)
        x = self~scalar(self~ev(argNodes[2], f))
        low = self~ev(argNodes[1], f)~dims[1][1]
        from = low
        if argc > 2 then from = self~intOf(self~ev(argNodes[3], f))
        many = cells~items + low - from
        if argc > 3 then many = self~intOf(self~ev(argNodes[4], f))
        if from < low | many < 0 | from - low + many > cells~items then,
          self~refuse("ARGUMENTS", "BINSEARCH of" many "elements from" from "on goes outside the array")
        r = 0
        last = .nil
        do i = from - low + 1 for many
          v = self~load(cells[i])
          /* in an array that is not in order the real search finds or misses by chance */
          if last \== .nil then if self~compare(">", last, v) then,
            self~refuse("ARGUMENTS", "BINSEARCH needs an array in ascending order, and element" (i + low - 1) "is less than the one before it")
          last = v
          if self~compare("=", v, x) then do
            if r > 0 then self~note("SEARCH_TWICE", "BINSEARCH: more than one element has the value; the first is given here, which of them the real function gives is not said")
            else r = i
          end
        end
        return .PlVal~new(r, int31)
      end
      when name == "SAMEKEY" then do
        self~needArgs(name, argNodes, 1, 1)
        x = self~scalar(self~ev(argNodes[1], f))
        if x~t~kind \== "FILE" then self~refuse("ARGUMENTS", "SAMEKEY takes a file")
        if x~v~isOpen = 1 & x~v~kind \== "RECORD" then self~refuse("ARGUMENTS", "SAMEKEY of file" x~v~name", which is no RECORD file")
        /* the keyed files here hold each key once, so no record is followed by another with its key */
        return .PlVal~new(0, .PlType~bit(1))
      end
      when name == "INARRAY" then do
        self~needArgs(name, argNodes, 2, 2)
        x = self~scalar(self~ev(argNodes[1], f))
        st = self~ev(argNodes[2], f)
        if \st~isA(.PlArray) then self~refuse("ARGUMENTS", "the second argument of INARRAY is an array")
        r = 0
        do c over st~cells
          if \c~isA(.PlVar) then self~refuse("ARGUMENTS", "INARRAY takes an array of single values, not of structures")
          if self~compare("=", x, self~load(c)) then do
            r = 1
            leave
          end
        end
        return .PlVal~new(r, .PlType~bit(1))
      end
      when name == "IFTHENELSE" then do
        self~needArgs(name, argNodes, 3, 3)
        yes = self~truth(self~ev(argNodes[1], f))
        if yes then do
          took = argNodes[2]
          left = argNodes[3]
        end
        else do
          took = argNodes[3]
          left = argNodes[2]
        end
        v = self~scalar(self~ev(took, f))
        t2 = self~quietType(left, f)
        if t2 == .nil then self~refuse("UNSUPPORTED", "IFTHENELSE: the operand not chosen is an expression. It is not evaluated, and the type of the result needs its type. Assign it to a variable first")
        if v~t~sig == t2~sig & v~t~varying \= 1 then return v
        kinds = v~t~kind t2~kind
        if kinds == "PTR PTR" then return v
        if (v~t~kind == "FIXED" | v~t~kind == "FLOAT") & (t2~kind == "FIXED" | t2~kind == "FLOAT") then do
          t = self~commonArith(.array~of(v, .PlVal~new(0, t2)))
          return .PlVal~new(self~convert(v, t), t)
        end
        if "CHAR BIT"~wordPos(v~t~kind) > 0 & "CHAR BIT"~wordPos(t2~kind) > 0 then do
          if v~t~varying = 1 | t2~varying = 1 then self~refuse("ARGUMENTS", "IFTHENELSE takes strings that are not VARYING")
          l = max(v~t~len, t2~len)
          if kinds == "BIT BIT" then t = .PlType~bit(l)
          else t = .PlType~char(l)
          return .PlVal~new(self~convert(v, t), t)
        end
        self~refuse("UNSUPPORTED", "IFTHENELSE of" v~t~text "and" t2~text "is not supported")
      end
      when name == "UNALLOCATED" then do
        self~needArgs(name, argNodes, 1, 1)
        v = self~scalar(self~ev(argNodes[1], f))
        if v~t~kind \== "PTR" then self~refuse("ARGUMENTS", "UNALLOCATED takes a POINTER")
        if v~v~isA(.String) then return .PlVal~new(1, .PlType~bit(1))
        if v~v~freed = 1 then return .PlVal~new(1, .PlType~bit(1))
        if v~v~origin == .nil | v~v~areaData \== .nil then self~refuse("UNSUPPORTED", "UNALLOCATED of a pointer to" v~v~name", which ALLOCATE did not make by itself: the function compares addresses rounded to doublewords, and there are none here")
        return .PlVal~new(0, .PlType~bit(1))
      end
      when name == "AVAILABLEAREA" then do
        self~needArgs(name, argNodes, 1, 1)
        area = self~areaNamed(argNodes[1], f)
        if area~gaps~items > 0 then self~refuse("UNSUPPORTED", "AVAILABLEAREA: the area has freed places inside it, and how they are joined is not modelled")
        return .PlVal~new(area~size - area~top, .PlType~fixed("BIN", 31, 0))
      end
      when name == "NULL" | name == "SYSNULL" | name == "NULLO" then return .PlVal~new((name == "SYSNULL")~?(self~sysNull, "NULL"), .PlType~nullPointer)
      when name == "EMPTY" then return .PlVal~new("EMPTY", .PlType~area(0))
      when name == "POINTER" | name == "PTR" then do
        self~needArgs(name, argNodes, 2, 2)
        o = self~scalar(self~ev(argNodes[1], f))
        if o~t~kind \== "OFFSET" then self~refuse("ARGUMENTS", name "takes an OFFSET and an AREA")
        t = .PlType~offsetOf(.nil, .nil, self~areaNamed(argNodes[2], f))
        return .PlVal~new(self~offsetTarget(.PlVal~new(o~v, t), name), .PlType~other("PTR"))
      end
      when name == "OFFSET" then do
        self~needArgs(name, argNodes, 2, 2)
        q = self~scalar(self~ev(argNodes[1], f))
        if q~t~kind \== "PTR" then self~refuse("ARGUMENTS", name "takes a POINTER and an AREA")
        t = .PlType~offsetOf(.nil, .nil, self~areaNamed(argNodes[2], f))
        return .PlVal~new(self~convert(q, t), t)
      end
      when name == "STORAGE" | name == "STG" | name == "SIZE" then do
        /* the bytes the variable takes, padding inside it counted: FIXED BINARY(31) */
        self~needArgs(name, argNodes, 1, 1)
        if argNodes[1]~kind \== "REF" then self~refuse("ARGUMENTS", name "needs a variable")
        st = .nil
        /* a BASED variable has a size whether its pointer is set or not */
        if argNodes[1]~ptr == .nil & argNodes[1]~parts~items = 1 then do
          thing = self~lookup(f, argNodes[1]~parts[1]~name)
          if thing \== .nil then if thing~isA(.PlBased) then st = self~alloc(thing~decl, thing~frame)
        end
        if st == .nil then st = self~resolveRef(argNodes[1], f)
        if st~isA(.PlEntry) | st~isA(.PlLabel) | st~isA(.PlFile) then self~refuse("ARGUMENTS", name "needs a variable")
        if \self~layoutable(st) then self~refuse("OVERLAY", name "of" st~name": only CHARACTER, PICTURE, FIXED, FLOAT, COMPLEX, POINTER and BIT of fixed length have their bytes modelled")
        /* padding in front of the first byte is not part of it */
        return .PlVal~new(self~sizeOf(st), .PlType~fixed("BIN", 31, 0))
      end
      when name == "CURRENTSIZE" | name == "CURRENTSTORAGE" | name == "CSTG" then do
        /* the bytes a WRITE would send: a VARYING string is its two bytes of   */
        /* length and the characters it now has; anything else is as STORAGE    */
        self~needArgs(name, argNodes, 1, 1)
        if argNodes[1]~kind \== "REF" then self~refuse("ARGUMENTS", name "needs a variable")
        st = self~resolveRef(argNodes[1], f)
        if st~isA(.PlEntry) | st~isA(.PlLabel) | st~isA(.PlFile) then self~refuse("ARGUMENTS", name "needs a variable")
        if \self~layoutable(st) then self~refuse("OVERLAY", name "of" st~name": only CHARACTER, PICTURE, FIXED, FLOAT, COMPLEX, POINTER and BIT of fixed length have their bytes modelled")
        if st~isA(.PlVar) then if st~t~varying = 1 & st~t~kind == "CHAR" then do
          if st~v == .nil then self~refuse("UNINITIALIZED", st~name "is used before it is given a value")
          return .PlVal~new(st~t~extraBytes + st~v~length, .PlType~fixed("BIN", 31, 0))
        end
        leaves = .array~new
        self~leaves(st, leaves)
        do v over leaves
          if v~t~varying = 1 then self~refuse("UNSUPPORTED", name "of" st~name": how much is sent of a structure with a VARYING member is not modelled")
        end
        return .PlVal~new(self~sizeOf(st), .PlType~fixed("BIN", 31, 0))
      end
      when name == "HBOUNDACROSS" | name == "LBOUNDACROSS" then do
        self~needArgs(name, argNodes, 1, 1)
        b = .nil
        if argNodes[1]~kind == "REF" then b = self~acrossOf(argNodes[1], f)
        if b == .nil then self~refuse("ARGUMENTS", name "needs a structure with DIMACROSS")
        st = self~resolveRef(argNodes[1], f)
        b = st~kids[st~names[1]]~dims[1]
        return .PlVal~new((name == "HBOUNDACROSS")~?(b[2], b[1]), .PlType~fixed("BIN", self~dialect~arrayBits, 0))
      end
      when name == "HBOUND" | name == "LBOUND" | name == "DIM" then do
        self~needArgs(name, argNodes, 1, 2)
        if argNodes[1]~kind \== "REF" then self~refuse("ARGUMENTS", name "needs an array")
        st = self~resolveRef(argNodes[1], f)
        if \st~isA(.PlArray) then self~refuse("ARGUMENTS", name "needs an array")
        d = 1
        if argNodes~items = 2 then d = self~intOf(self~ev(argNodes[2], f))
        if d < 1 | d > st~dims~items then self~refuse("ARGUMENTS", name": the array" st~name "has no dimension" d)
        b = st~dims[d]
        int31 = .PlType~fixed("BIN", self~dialect~arrayBits, 0)
        if name == "HBOUND" then return .PlVal~new(b[2], int31)
        if name == "LBOUND" then return .PlVal~new(b[1], int31)
        return .PlVal~new(b[2] - b[1] + 1, int31)
      end
      when name == "ANY" | name == "ALL" then do
        self~needArgs(name, argNodes, 1, 1)
        st = self~ev(argNodes[1], f)
        if \st~isA(.PlArray) then self~refuse("ARGUMENTS", name "needs an array")
        acc = .nil
        do c over st~cells
          v = self~toBit(self~load(c))
          if acc == .nil then acc = v
          else do
            w = max(acc~length, v~length)
            if name == "ANY" then acc = acc~left(w, "0")~bitOr(v~left(w, "0"))
            else acc = acc~left(w, "0")~bitAnd(v~left(w, "0"))
          end
        end
        return .PlVal~new(acc, .PlType~bit(acc~length))
      end
      when name == "SUM" | name == "PROD" then do
        self~needArgs(name, argNodes, 1, 1)
        if self~isVarRef(argNodes[1], f) then st = self~resolveRef(argNodes[1], f)
        else st = self~ev(argNodes[1], f)
        if \st~isA(.PlArray) then self~refuse("ARGUMENTS", name "needs an array")
        if st~cells~items > 0 then if \st~cells[1]~isA(.PlVar) then self~refuse("ARGUMENTS", name "needs an array of single values, and" st~name "is an array of structures")
        /* FIXED: the sum has the most digits there are and the scale factor of x, the product of    */
        /* whole numbers the most digits; the product of numbers with a fraction is FLOAT (LR, PROD) */
        acc = .nil
        do c over st~cells
          v = self~load(c)
          if v~t~kind \== "CPLX" then v = self~arithOf(v)
          /* PL/I (F) makes the elements floating-point, and the result is (C28-8201-1, section G, SUM, PROD) */
          if self~dialect~name == "f" then if v~t~kind == "FIXED" then v = self~asFloat(v)
          if acc == .nil then do
            acc = v
            if v~t~kind == "FIXED" then do
              if name == "SUM" then rt = .PlType~fixed(v~t~base, self~calcP(v~t~base, v~t~p), v~t~q)
              else if v~t~q = 0 then rt = .PlType~fixed(v~t~base, self~calcP(v~t~base, v~t~p), 0)
              else rt = .PlType~float(v~t~base, v~t~p)
            end
            else rt = v~t
            if rt~kind \== "CPLX" then total = v~v
            iterate
          end
          if rt~kind == "CPLX" then acc = self~binop((name == "SUM")~?("+", "*"), acc, v)
          else if name == "SUM" then total = total + v~v
          else total = total * v~v
          if rt~kind == "FIXED" then total = self~fitFixed(total, rt, "expr")
          else if rt~kind == "FLOAT" then total = self~toFloat(total, rt)
        end
        if rt~kind == "CPLX" then return acc
        if rt~kind == "FLOAT" then total = self~toFloat(total, rt)
        return .PlVal~new(total, rt)
      end
      when name == "POLY" then do
        self~needArgs(name, argNodes, 2, 2)
        if self~isVarRef(argNodes[1], f) then st = self~resolveRef(argNodes[1], f)
        else st = self~ev(argNodes[1], f)
        if \st~isA(.PlArray) then self~refuse("ARGUMENTS", "POLY needs an array")
        if st~dims~items \= 1 then self~refuse("ARGUMENTS", "POLY needs an array of one dimension")
        y = self~arithOf(self~scalar(self~ev(argNodes[2], f)))~v
        rt = .nil
        total = 0
        do k = st~cells~items to 1 by -1
          v = self~arithOf(self~load(st~cells[k]))
          if self~dialect~name == "f" then if v~t~kind == "FIXED" then v = self~asFloat(v)
          if v~t~kind \== "FLOAT" then self~refuse("ARGUMENTS", "POLY needs an array of FLOAT")
          if rt == .nil then rt = v~t
          total = self~toFloat(total * y + v~v, rt)
        end
        return .PlVal~new(total, rt)
      end
      when name == "ALLOCATION" then do
        self~needArgs(name, argNodes, 1, 1)
        if argNodes[1]~kind \== "REF" then self~refuse("ARGUMENTS", "ALLOCATION needs a CONTROLLED variable")
        thing = self~lookup(f, argNodes[1]~parts[1]~name)
        if thing == .nil then self~refuse("ARGUMENTS", "ALLOCATION needs a CONTROLLED variable")
        if \thing~isA(.PlCtl) then self~refuse("ARGUMENTS", "ALLOCATION needs a CONTROLLED variable")
        /* PL/I (F) answers '1'B or '0'B, the later compilers the number of generations (C28-8201-1, section G) */
        if self~dialect~name == "f" then return .PlVal~new((thing~stack~items > 0)~?("1", "0"), .PlType~bit(1))
        return .PlVal~new(thing~stack~items, int31)
      end
      when name == "STRING" then do
        self~needArgs(name, argNodes, 1, 1)
        x = self~ev(argNodes[1], f)
        if x~isA(.PlVal) then do
          if x~t~kind == "BIT" then return x
          s = self~toChar(x)
        end
        else do
          bits = .true
          vars = .array~new
          self~leaves(x, vars)
          s = ""
          do v over vars
            if \v~t~isString & v~t~kind \== "PIC" then self~refuse("ARGUMENTS", "STRING needs strings and pictures;" v~name "is" v~t~text)
            if v~t~kind \== "BIT" then bits = .false
            s = s || self~toChar(self~load(v))
          end
          if bits then return .PlVal~new(s, .PlType~bit(s~length))
        end
        return .PlVal~new(s, .PlType~char(s~length))
      end
      when name == "UNSPEC" then do
        self~needArgs(name, argNodes, 1, 1)
        an = argNodes[1]
        isVar = self~isVarRef(an, f)
        if \isVar then do
          /* UNSPEC of an expression: the bytes its value would have in storage */
          v = self~scalar(self~ev(an, f))
          if v~t~kind == "BIT" then return .PlVal~new(v~v, .PlType~bit(v~v~length))
          st = .PlVar~new(v~t, "the expression")
          st~v = v~v
        end
        else st = self~resolveRef(an, f)
        if st~isA(.PlArray) then if self~unspecRule(st) then do
          if self~elemAt = 0 then return self~arrayExpr(n, f, st)
          st = st~cells[self~elemAt]
        end
        if st~isA(.PlStruct) then self~unspecRule(st)
        if st~isA(.PlVar) then if st~t~kind == "BIT" & st~t~varying \= 1 then do
          own = self~load(st)
          return .PlVal~new(own~v, .PlType~bit(own~v~length))
        end
        if \self~layoutable(st) then self~refuse("OVERLAY", "UNSPEC of" st~name": only CHARACTER, PICTURE, FIXED, FLOAT, COMPLEX, POINTER and BIT of fixed length have their bytes modelled")
        bm = self~rawBytes(st)
        if bm[2]~pos("0") > 0 then self~refuse("UNINITIALIZED", st~name "is used before it is given a value")
        if self~recordRead then self~noteCodes(name, st)
        if bm[3]~pos("P") > 0 then self~notePadding("UNSPEC of" st~name)
        bits = bm[1]~c2x~x2b
        return .PlVal~new(bits, .PlType~bit(bits~length))
      end
      when name == "HEX" then do
        self~needArgs(name, argNodes, 1, 2)
        an = argNodes[1]
        if self~isVarRef(an, f) then st = self~resolveRef(an, f)
        else do
          v = self~scalar(self~ev(an, f))
          if v~t~kind == "BIT" then do
            /* the whole bytes a bit string takes, filled up with zeros on the right */
            bits = v~v~left((v~v~length + 7) % 8 * 8, "0")
            v = .PlVal~new(self~dialect~fromStorage(bits~b2x~x2c), .PlType~char(bits~length % 8))
          end
          st = .PlVar~new(v~t, "the expression")
          st~v = v~v
        end
        if \self~layoutable(st) then self~refuse("OVERLAY", "HEX of" st~name": only CHARACTER, PICTURE, FIXED, FLOAT, COMPLEX, POINTER and BIT have their bytes modelled")
        /* HEX is not the storage image: the manual has integers and pointers */
        /* "in bigendian form" whatever the machine; it says nothing of the rest */
        order = self~dialect~byteOrder
        if order == "LITTLE" then do
          leaves = .array~new
          self~leaves(st, leaves)
          do v over leaves
            if v~t~kind == "FLOAT" | v~t~varying = 1 | v~bad \== .nil then,
              self~refuse("UNSUPPORTED", "HEX of" v~name": the byte order HEX shows for" v~t~text "on this machine is not settled")
          end
          self~dialect~byteOrder = "BIG"
        end
        bm = self~rawBytes(st)
        self~dialect~byteOrder = order
        if bm[2]~pos("0") > 0 then self~refuse("UNINITIALIZED", st~name "is used before it is given a value")
        if self~recordRead then self~noteCodes(name, st)
        if bm[3]~pos("P") > 0 then self~notePadding("HEX of" st~name)
        h = bm[1]~c2x
        if self~dialect~hexCurrent then if st~isA(.PlVar) then if st~t~varying = 1 & st~t~kind == "CHAR" then,
          h = h~left(2 * (st~t~extraBytes + st~v~length))
        if argNodes~items = 2 then do
          z = self~toChar(self~scalar(self~ev(argNodes[2], f)))
          if z~length \= 1 then self~refuse("ARGUMENTS", "HEX: the second argument is one character")
          o = h~left(8)
          do i = 9 to h~length by 8
            o = o || z || h~substr(i, min(8, h~length - i + 1))
          end
          h = o
        end
        return .PlVal~new(h, .PlType~char(h~length))
      end
      when name == "MAXVAL" | name == "MINVAL" then do
        /* from the attributes of x alone: x may still be without a value */
        self~needArgs(name, argNodes, 1, 1)
        an = argNodes[1]
        if self~isVarRef(an, f) then do
          st = self~resolveRef(an, f)
          if \st~isA(.PlVar) then self~refuse("ARGUMENTS", name "needs one value, not an array or a structure")
          t = st~t
        end
        else t = self~scalar(self~ev(an, f))~t
        if t~kind == "PIC" then if t~pic~isFloat then t = .PlType~float("DEC", t~p)
        else if t~pic~numeric then t = .PlType~fixed("DEC", t~p, t~q)
        /* the table of the manual: MAXVAL(x) is HUGE(x), MINVAL(x) is -HUGE(x) */
        if t~kind == "FLOAT" then do
          big = self~builtin("HUGE", argNodes, f, n)
          if name == "MINVAL" then return .PlVal~new(-big~v, big~t)
          return big
        end
        if t~kind \== "FIXED" then self~refuse("TYPE", name "needs a REAL arithmetic value, and is given" t~text)
        numeric digits 80
        if t~base == "DEC" then do
          r = (10 ** t~p - 1) / 10 ** t~q
          if name == "MINVAL" then r = -r
        end
        else do
          if name == "MINVAL" then do
            r = -(2 ** t~p) / 2 ** t~q
            if t~unsigned == 1 then r = 0
          end
          else r = (2 ** t~p - 1) / 2 ** t~q
        end
        return .PlVal~new(r, t)
      end
      when name == "LENGTH" & argNodes \== .nil then do
        /* the length of a string that is not VARYING is known before it has a value */
        an = argNodes[1]
        /* and so is LENGTH(UNSPEC(X)) */
        if an \== .nil then if an~kind == "REF" then if an~parts[1]~name == "UNSPEC" & an~parts~items = 1 then if an~parts[1]~args \== .nil then if \self~isVarRef(an, f) then if an~parts[1]~args~items = 1 then if self~isVarRef(an~parts[1]~args[1], f) then do
          st = self~resolveRef(an~parts[1]~args[1], f)
          if st~isA(.PlVar) then if st~v == .nil & st~bad == .nil then if st~t~kind \== "BIT" then if self~layoutable(st) then return .PlVal~new(self~sizeOf(st) * 8, .PlType~fixed("BIN", self~dialect~bifBits, 0))
        end
        if argNodes~items = 1 then if an \== .nil then if an~kind == "REF" then if an~ptr == .nil & an~callArgs == .nil then do
          base = self~lookup(f, an~parts[1]~name)
          isData = .false
          if base == .nil then isData = (self~findMemberPath(f, an~parts[1]~name) \== .nil)
          else do cl over .array~of(.PlVar, .PlStruct, .PlArray, .PlCtl, .PlBased, .PlDefined)
            if base~isA(cl) then isData = .true
          end
          if isData then do
            st = self~resolveRef(an, f)
            if st~isA(.PlVar) then if (st~t~kind == "CHAR" | st~t~kind == "BIT") & st~t~varying \= 1 & st~v == .nil & st~bad == .nil & st~freed \= 1 then return .PlVal~new(st~t~len, .PlType~fixed("BIN", self~dialect~bifBits, 0))
          end
        end
      end
      when name == "MAXLENGTH" then do
        self~needArgs(name, argNodes, 1, 1)
        if argNodes[1]~kind \== "REF" then self~refuse("ARGUMENTS", "MAXLENGTH needs a string variable")
        st = self~resolveRef(argNodes[1], f)
        if \st~isA(.PlVar) then self~refuse("ARGUMENTS", "MAXLENGTH needs a string variable")
        return .PlVal~new(st~t~len, int31)
      end
      otherwise nop
    end
  end
  int31 = .PlType~fixed("BIN", self~dialect~intBits, 0)
  bif = .PlType~fixed("BIN", self~dialect~bifBits, 0)
  a = .array~new
  subset = self~dialect~subsetG
  if argNodes \== .nil then do an over argNodes
    v = self~ev(an, f)
    /* ABS(A) of an array is an array, worked out element by element (LR, Array expressions) */
    if v~isA(.PlArray) then if self~elemAt = 0 & n \== .nil then return self~arrayExpr(n, f, v)
    v = self~scalar(v)
    if subset then if v~isA(.PlVal) then if v~t~isString then if "ABS SIGN MAX MIN MOD DIVIDE TRUNC ROUND EXP LOG LOG2 LOG10 COS COSD COSH TAN TAND TANH ATAN ATAND ATANH ASIN ACOS"~wordPos(name) > 0 then,
      self~refuse("FLAVOUR", name "takes arithmetic values and pictures in this flavour, and is given" v~t~text "(manual, chapter 15). Use DECIMAL(...) or BINARY(...)")
    if subset then if v~isA(.PlVal) then if \v~t~isString & v~t~kind \== "PIC" then,
      if (a~items = 0 & "LENGTH SUBSTR VERIFY TRANSLATE INDEX"~wordPos(name) > 0) | (a~items = 1 & "INDEX VERIFY TRANSLATE"~wordPos(name) > 0) then,
      self~refuse("FLAVOUR", name "takes strings in this flavour, and is given" v~t~text "(manual, chapter 15). Use CHARACTER(...)")
    a~append(v)
  end
  if subset then if name == "INDEX" & a~items = 2 then if (a[1]~t~kind == "BIT") \= (a[2]~t~kind == "BIT") then,
    self~refuse("FLAVOUR", "INDEX of a bit string and a character string: both must be of one kind in this flavour (manual p. 15-12)")
  self~cur~line = n~line
  select
    /* ---- strings ---- */
    when name == "LENGTH" then do
      self~needArgs(name, a, 1, 1)
      if a[1]~t~kind == "BIT" then return .PlVal~new(a[1]~v~length, bif)
      return .PlVal~new(self~toChar(a[1])~length, bif)
    end
    when name == "SUBSTR" then do
      self~needArgs(name, a, 2, 3)
      isBit = (a[1]~t~kind == "BIT")
      if isBit then s = a[1]~v
      else s = self~toChar(a[1])
      i = self~intOf(a[2])
      j = s~length - i + 1
      if a~items = 3 then j = self~intOf(a[3])
      r = self~rangeCheck("SUBSTR", s~length, i, j)
      s = s~substr(r[1], r[2])
      if isBit then return .PlVal~new(s, .PlType~bit(s~length))
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when name == "INDEX" then do
      self~needArgs(name, a, 2, 3)
      s = self~toChar(a[1])
      sub = self~toChar(a[2])
      st = 1
      if a~items = 3 then st = self~intOf(a[3])
      if \self~startOk(name, st, 1, s~length + 1) then return .PlVal~new(0, bif)
      if sub == "" then return .PlVal~new(0, bif)
      return .PlVal~new(s~pos(sub, st), bif)
    end
    when name == "VERIFY" then do
      /* VERIFY(x, y, n): the first place in x, from n on, of a character not in y */
      self~needArgs(name, a, 2, 3)
      s = self~toChar(a[1])
      from = 1
      if a~items = 3 then from = self~intOf(a[3])
      if \self~startOk(name, from, 1, s~length + 1) then return .PlVal~new(0, bif)
      at = 0
      if from <= s~length then at = s~verify(self~toChar(a[2]), "N", from)
      return .PlVal~new(at, bif)
    end
    when name == "TALLY" then do
      /* how many times y stands in x; a place counted is not counted again */
      self~needArgs(name, a, 2, 2)
      s = self~toChar(a[1])
      y = self~toChar(a[2])
      count = 0
      if y \== "" then do
        at = s~pos(y)
        do while at > 0
          count = count + 1
          at = s~pos(y, at + y~length)
        end
      end
      return .PlVal~new(count, int31)
    end
    when name == "SEARCH" | name == "SEARCHR" | name == "VERIFYR" then do
      /* SEARCH(x, y, n): the first place in x, from n on, of a character that is in y.  */
      /* SEARCHR and VERIFYR go from n to the left; n is then the length of x if absent. */
      /* VERIFYR: the last place of a character that is not in y. 0 when there is none.  */
      self~needArgs(name, a, 2, 3)
      s = self~toChar(a[1])
      set = self~toChar(a[2])
      from = 1
      if name \== "SEARCH" then from = s~length
      if a~items = 3 then do
        from = self~intOf(a[3])
        last = s~length
        if name == "SEARCH" then last = last + 1
        if \self~startOk(name, from, (name == "SEARCH"), last) then return .PlVal~new(0, bif)
      end
      found = 0
      if name == "SEARCH" then do i = from to s~length while found = 0
        if set~pos(s~substr(i, 1)) > 0 then found = i
      end
      else do i = from to 1 by -1 while found = 0
        if (set~pos(s~substr(i, 1)) > 0) = (name == "SEARCHR") then found = i
      end
      return .PlVal~new(found, bif)
    end
    when name == "TRANSLATE" then do
      self~needArgs(name, a, 2, 3)
      s = self~toChar(a[1])
      to = self~toChar(a[2])
      if a~items = 3 then from = self~toChar(a[3])
      else do
        /* without the third argument: COLLATE(), all the characters in the order of this machine */
        from = .mutableBuffer~new
        do i = 0 to 255
          from~append(self~dialect~fromStorage(i~d2c))
        end
        from = from~string
      end
      s = s~translate(to~left(from~length), from)
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when name == "REPEAT" | name == "COPY" then do
      self~needArgs(name, a, 2, 2)
      k = self~intOf(a[2])
      /* REPEAT(x, n) is x and n copies more, x alone when n is not above zero */
      if name == "REPEAT" then k = max(0, k) + 1
      else if k < 0 then self~refuse("ARGUMENTS", "COPY of" k "copies: the number must not be negative")
      if a[1]~t~kind == "BIT" | (name == "REPEAT" & self~bitLike(a[1]~t)) then do
        s = self~toBit(a[1])~copies(k)
        return .PlVal~new(s, .PlType~bit(s~length))
      end
      s = self~toChar(a[1])~copies(k)
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when name == "TRIM" then do
      self~needArgs(name, a, 1, 3)
      s = self~toChar(a[1])
      lead = " "
      trail = " "
      if a~items > 1 then lead = self~toChar(a[2])
      if a~items > 2 then trail = self~toChar(a[3])
      if lead \== "" then s = s~strip("L", lead)
      if trail \== "" then s = s~strip("T", trail)
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when "LEFT RIGHT CENTER CENTRE CENTERLEFT CENTRELEFT CENTERRIGHT CENTRERIGHT"~wordPos(name) > 0 then do
      self~needArgs(name, a, 2, 3)
      k = self~intOf(a[2])
      if k < 0 then self~refuse("ARGUMENTS", name "is asked for" k "characters")
      fillCh = " "
      if a~items = 3 then do
        fillCh = self~toChar(a[3])
        if fillCh~length \= 1 then self~refuse("ARGUMENTS", "the third argument of" name "is the one character to fill with; it has" fillCh~length)
      end
      src = self~toChar(a[1])
      select
        when name == "LEFT" then s = src~left(k, fillCh)
        when name == "RIGHT" then s = src~right(k, fillCh)
        /* an odd space over goes to the right; for CENTERRIGHT to the left */
        when name~right(5) == "RIGHT" then s = src~reverse~center(k, fillCh)~reverse
        otherwise s = src~center(k, fillCh)
      end
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when name == "REVERSE" | name == "UPPERCASE" | name == "LOWERCASE" then do
      self~needArgs(name, a, 1, 1)
      s = self~toChar(a[1])
      if name == "REVERSE" then s = s~reverse
      else if name == "UPPERCASE" then s = s~upper
      else s = s~lower
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when name == "RANK" then do
      /* the place of a character in the collating order of this machine */
      self~needArgs(name, argNodes, 1, 1)
      v = self~scalar(self~ev(argNodes[1], f))
      why = "RANK needs a CHARACTER(1) value that is not VARYING"
      if v~t~kind \== "CHAR" then self~refuse("ARGUMENTS", why)
      if v~t~varying = 1 then self~refuse("ARGUMENTS", why)
      if v~v~length \= 1 then self~refuse("ARGUMENTS", why)
      return .PlVal~new(self~dialect~toStorage(v~v)~c2d, .PlType~fixed("BIN", 31, 0))
    end
    when name == "CHARVAL" | name == "BYTE" then do
      self~needArgs(name, argNodes, 1, 1)
      k = self~intOf(self~ev(argNodes[1], f))
      if k < 0 | k > 255 then self~refuse("ARGUMENTS", name": there is no character number" k"; they go from 0 to 255")
      return .PlVal~new(self~dialect~fromStorage(d2c(k)), .PlType~char(1, .false))
    end
    when name == "HIGH" | name == "LOW" then do
      self~needArgs(name, a, 1, 1)
      s = self~dialect~fromStorage((name == "HIGH")~?("FF"x, "00"x))~copies(self~lengthGiven(name, a[1]))
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when name == "CHAR" | name == "CHARACTER" then do
      self~needArgs(name, a, 1, 2)
      s = self~toChar(a[1])
      if a~items = 2 then s = s~left(self~lengthGiven(name, a[2]))
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when name == "BIT" then do
      self~needArgs(name, a, 1, 2)
      s = self~toBit(a[1])
      if a~items = 2 then s = s~left(self~lengthGiven(name, a[2]), "0")
      return .PlVal~new(s, .PlType~bit(s~length))
    end
    when name == "BETWEENLEFTEXCLUSIVE" | name == "BETWEENRIGHTEXCLUSIVE" then do
      self~needArgs(name, a, 3, 3)
      open = (name == "BETWEENLEFTEXCLUSIVE")
      r = self~compare(open~?("<", "<="), a[2], a[1]) & self~compare(open~?("<=", "<"), a[1], a[3])
      return .PlVal~new(r, .PlType~bit(1))
    end
    when name == "ISLL" | name == "ISRL" | name == "LOWER2" | name == "RAISE2" then do
      self~needArgs(name, a, 2, 2)
      if a[1]~t~kind == "FLOAT" then self~refuse("ARGUMENTS", name "shifts the bits of a whole FIXED BINARY value, and is given" a[1]~t~text)
      x = self~wholeBin(name, a[1])
      k = self~intOf(a[2])
      numeric digits 60
      p = x~t~p
      m1 = 31
      if p > 31 then m1 = 63
      r = p
      if name == "ISLL" | name == "RAISE2" then r = m1
      if k < 0 | k > ((name == "ISLL" | name == "RAISE2")~?(r, self~calcP("BIN", p))) then,
        self~refuse("ARGUMENTS", name "by" k "places: the result is undefined (manual)")
      select
        when name == "LOWER2" then do
          v = x~v / 2 ** k
          if v < 0 & v~trunc \= v then v = v~trunc - 1
          v = v~trunc
        end
        when name == "RAISE2" then do
          v = x~v * 2 ** k
          if v >= 2 ** r | v < -(2 ** r) then self~refuse("ARGUMENTS", "RAISE2(" || x~v || "," k || ") is too big for FIXED BINARY(" || r || "): the shift would lose bits")
        end
        otherwise
          /* the bits in the storage of the value: a halfword for precision 15 and less, the manual's examples have a word */
          w = m1 + 1
          v = x~v
          if v < 0 then v = v + 2 ** w
          if name == "ISLL" then v = (v * 2 ** k) // 2 ** w
          else do
            if x~v < 0 & p <= 15 & k > 0 then self~refuse("UNSUPPORTED", "ISRL of a negative FIXED BINARY("p"): whether a halfword or a word is shifted is not said")
            v = v % 2 ** k
          end
          if v >= 2 ** (w - 1) then v = v - 2 ** w
      end
      return .PlVal~new(v, .PlType~fixed("BIN", r, 0))
    end
    when name == "BETWEEN" then do
      self~needArgs(name, a, 3, 3)
      r = self~compare("<=", a[2], a[1]) & self~compare("<=", a[1], a[3])
      return .PlVal~new(r, .PlType~bit(1))
    end
    when name == "INLIST" then do
      self~needArgs(name, a, 2, 63)
      r = 0
      do i = 2 to a~items
        if self~compare("=", a[1], a[i]) then r = 1
      end
      return .PlVal~new(r, .PlType~bit(1))
    end
    when name == "IAND" | name == "IOR" | name == "IEOR" | name == "INOT" then do
      if name == "INOT" then self~needArgs(name, a, 1, 1)
      else if a~items < 2 then self~refuse("ARGUMENTS", name "takes two arguments or more")
      numeric digits 40
      p = 0
      word = ""
      do v over a
        if v~t~unsigned == 1 then self~refuse("UNSUPPORTED", name "of an UNSIGNED value: its result is UNSIGNED, which is not modelled here")
        if v~t~kind \== "FIXED" | v~t~q \= 0 then,
          self~refuse("UNSUPPORTED", name "is modelled for whole FIXED values only, and is given" v~t~text)
        b = self~toBase(v, "BIN")
        p = max(p, b[2])
        n = b[1]
        if n < 0 then n = n + 2 ** 64
        bits = n~d2x(16)~x2b
        if word == "" then word = bits
        else word = self~bitCombine(name, word, bits)
      end
      if name == "INOT" then r = -b[1] - 1
      else do
        r = word~b2x~x2d
        if r >= 2 ** 63 then r = r - 2 ** 64
      end
      return .PlVal~new(r, .PlType~fixed("BIN", p, 0))
    end
    when name == "INDEXR" then do
      self~needArgs(name, a, 2, 3)
      x = self~toChar(a[1])
      y = self~toChar(a[2])
      n = x~length
      if a~items = 3 then n = self~intOf(a[3])
      if \self~startOk(name, n, 0, x~length) then return .PlVal~new(0, .PlType~fixed("BIN", self~dialect~bifBits, 0))
      /* "from the right, beginning at n": the match may have to START at or before n, */
      /* or END there; answered only when the two readings give the same place        */
      startsBy = 0
      endsBy = 0
      if y \== "" & n > 0 then do
        endsBy = x~left(n)~lastPos(y)
        startsBy = x~left(min(x~length, n + y~length - 1))~lastPos(y)
        if a~items = 2 then startsBy = endsBy
      end
      if startsBy \= endsBy then self~refuse("UNSUPPORTED", "INDEXR with a starting place that falls inside an occurrence: whether it counts is not settled")
      return .PlVal~new(endsBy, .PlType~fixed("BIN", self~dialect~bifBits, 0))
    end
    when name == "BOOL" then do
      self~needArgs(name, a, 3, 3)
      x = self~toBit(a[1])
      y = self~toBit(a[2])
      z = self~toBit(a[3])~left(4, "0")
      l = max(x~length, y~length)
      x = x~left(l, "0")
      y = y~left(l, "0")
      s = ""
      do i = 1 to l
        s = s || z~subchar(x~subchar(i) * 2 + y~subchar(i) + 1)
      end
      return .PlVal~new(s, .PlType~bit(l))
    end
    /* ---- arithmetic ---- */
    when name == "COMPLEX" | name == "CPLX" then do
      self~needArgs(name, a, 2, 2)
      if a[1]~t~kind == "CPLX" | a[2]~t~kind == "CPLX" then self~refuse("ARGUMENTS", name "takes two REAL values")
      x = self~arithOf(a[1])
      y = self~arithOf(a[2])
      t = self~commonArith(.array~of(x, y))
      return self~cplxOf(self~convert(x, t), self~convert(y, t), t)
    end
    when name == "REAL" | name == "IMAG" | name == "CONJG" then do
      self~needArgs(name, a, 1, 1)
      x = self~realPart(a[1])
      y = self~imagPart(a[1])
      if name == "REAL" then return x
      if name == "IMAG" then return y
      return self~cplxOf(x~v, -y~v, x~t)
    end
    when self~takesComplex(name, a) then do
      x = a[1]~v~word(1)
      y = a[1]~v~word(2)
      t = a[1]~t~partType
      r = 0
      if x \= 0 | y \= 0 then r = rxCalcSqrt(x * x + y * y, 36)
      if t~kind == "FIXED" then do
        if t~p > 15 then self~refuse("UNSUPPORTED", "ABS of" a[1]~t~text": more digits than the square root is worked out with here")
        /* the root is kept to the digits of the result, cut and not rounded */
        t = .PlType~fixed(t~base, min(self~calcP(t~base, t~p), t~p + 1), t~q)
      end
      return self~fitType(r, t)
    end
    when name == "ABS" | name == "SIGN" | name == "CEIL" | name == "FLOOR" | name == "TRUNC" then do
      self~needArgs(name, a, 1, 1)
      x = self~arithOf(a[1])
      v = x~v
      t = x~t
      if name == "ABS" then return .PlVal~new(v~abs, t)
      if name == "SIGN" then return .PlVal~new(v~sign, .PlType~fixed("BIN", self~dialect~bifBits, 0))
      select
        when name == "TRUNC" then r = v~trunc
        when name == "FLOOR" then do
          r = v~trunc
          if r > v then r = r - 1
        end
        otherwise
          r = v~trunc
          if r < v then r = r + 1
      end
      if t~kind == "FLOAT" then return .PlVal~new(r, t)
      if self~dialect~subsetG & t~base == "BIN" then return .PlVal~new(r, t)
      return .PlVal~new(r, .PlType~fixed(t~base, min(self~calcP(t~base, t~p), max(t~p - t~q + 1, 1)), 0))
    end
    when name == "ROUNDAWAYFROMZERO" | name == "ROUNDTOEVEN" then do
      self~needArgs(name, a, 2, 2)
      x = self~arithOf(a[1])
      t = x~t
      if t~kind \== "FIXED" | t~base \== "DEC" then self~refuse("ARGUMENTS", name "takes FIXED DECIMAL (or decimal floating point, which is not modelled), and is given" t~text)
      k = self~intOf(a[2])
      v = x~v~abs * 10 ** k
      r = v~trunc
      if v - r > 0.5 then r = r + 1
      else if v - r = 0.5 then if name == "ROUNDAWAYFROMZERO" | r // 2 = 1 then r = r + 1
      r = r / 10 ** k
      if x~v < 0 then r = -r
      return self~fitType(r, .PlType~fixed("DEC", max(1, min(t~p - t~q + 1 + k, self~calcP("DEC", t~p))), k))
    end
    when name == "ROUND" then do
      self~needArgs(name, a, 2, 2)
      /* of a string PL/I (F) gives the string as it is (C28-8201-1, section G, ROUND) */
      if self~dialect~name == "f" then if a[1]~t~isString then return a[1]
      x = self~arithOf(a[1])
      k = self~intOf(a[2])
      t = x~t
      if self~dialect~subsetG then if t~kind \== "FIXED" | t~base \== "DEC" | t~q = 0 | k < 0 then,
        self~refuse("FLAVOUR", "ROUND takes a FIXED DECIMAL value or a picture with a fraction in this flavour, and a place that is not negative (manual p. 15-20)")
      if t~kind == "FLOAT" & self~dialect~roundAns then return self~fitType(self~roundFloat(x~v, k), t)
      if t~kind == "FLOAT" then do
        self~note("ROUND_FLOAT", "ROUND of a" t~text "value does not round: the compilers of IBM for System/360 and after give the value back, at most with its last bit turned on (LR, ROUND). To have" self~plain(x~v) "rounded, make it decimal first: ROUND(DECIMAL(x, p, q), n)")
        return x
      end
      if t~base == "DEC" then sc = 10 ** k
      else sc = 2 ** k
      r = ((x~v~abs * sc) + 0.5)~trunc / sc
      if x~v < 0 then r = -r
      if self~dialect~roundKeepsScale then return self~fitType(r, .PlType~fixed(t~base, min(t~p + 1, self~calcP(t~base, t~p)), t~q))
      return self~fitType(r, .PlType~fixed(t~base, max(1, min(t~p - t~q + 1 + k, self~calcP(t~base, t~p))), k))
    end
    when name == "MOD" | name == "REM" then do
      self~needArgs(name, a, 2, 2)
      x = self~arithOf(a[1])
      y = self~arithOf(a[2])
      own = self~dialect~subsetG            -- AS/400: the sign of y, and MOD(x, 0) is x (manual p. 15-14)
      if y~v = 0 & \own then self~raiseCond("ZERODIVIDE", 320, name "by zero")
      t = self~commonArith(.array~of(x, y))
      x = self~inBase(x, t)
      y = self~inBase(y, t)
      if y~v = 0 & \own then self~raiseCond("ZERODIVIDE", 320, name "by zero: the second argument becomes 0 as a binary number")
      if name == "MOD" then do
        /* the smallest number not below zero that x must lose to be a multiple of y, whatever the sign of y */
        by = y~v
        if \own then by = by~abs
        if by = 0 then r = x~v
        else do
          q = x~v / by
          k = q~trunc
          if k > q then k = k - 1
          r = x~v - by * k
        end
        if t~kind == "FIXED" then do
          yb = self~toBase(y, t~base)
          t = .PlType~fixed(t~base, min(self~calcP(t~base, t~p, yb[2]), yb[2] - yb[3] + t~q), t~q)
        end
      end
      else r = x~v - y~v * (x~v / y~v)~trunc
      return self~fitType(r, t)
    end
    when name == "MAX" | name == "MIN" then do
      if a~items < 2 then self~refuse("ARGUMENTS", name "takes two arguments or more")
      xs = .array~new
      do v over a
        xs~append(self~arithOf(v))
      end
      t = self~commonArith(xs)
      r = self~inBase(xs[1], t)~v
      do v over xs
        v = self~inBase(v, t)
        if name == "MAX" then r = max(r, v~v)
        else r = min(r, v~v)
      end
      return self~fitType(r, t)
    end
    when name == "ADD" | name == "SUBTRACT" | name == "MULTIPLY" | name == "DIVIDE" then do
      self~needArgs(name, a, 3, 4)
      x = self~arithOf(a[1])
      y = self~arithOf(a[2])
      p = self~intOf(a[3])
      q = 0
      if a~items = 4 then q = self~intOf(a[4])
      /* as for the infix operators: a decimal operand that meets a binary one becomes binary first */
      t = self~commonArith(.array~of(x, y))
      if self~dialect~subsetG then if t~kind == "FIXED" & t~base == "BIN" & q \= 0 then self~refuse("FLAVOUR", name": a binary result has the scale factor zero in this flavour (manual p. 15-10)")
      if t~kind == "FIXED" & t~base == "BIN" & x~t~base \== y~t~base then do
        x = self~inBase(x, t)
        y = self~inBase(y, t)
        mixed = .true
      end
      else mixed = .false
      select
        when name == "ADD" then r = x~v + y~v
        when name == "SUBTRACT" then r = x~v - y~v
        when name == "MULTIPLY" then r = x~v * y~v
        otherwise
          if y~v = 0 then self~raiseCond("ZERODIVIDE", 320, "DIVIDE by zero")
          r = x~v / y~v
      end
      if t~kind == "FLOAT" then return self~fitType(r, .PlType~float(t~base, p))
      if mixed & q > 0 then if self~truncScale(r, "BIN", q) \= r then,
        self~note("BINARY_SCALE", name"(x, y, "p", "q") of a decimal and a binary operand is FIXED BINARY("p","q"):" q "bits after the point, not" q "decimal digits, so" self~plain(r~format(, 6) * 1) "becomes" self~plain(self~truncScale(r, "BIN", q))". Write DECIMAL(...) round the binary operand when digits are meant")
      t = .PlType~fixed(t~base, p, q)
      return .PlVal~new(self~fitFixed(r, t, (self~dialect~givenRaisesFor~wordPos(name) > 0)~?("expr", "given")), t)
    end
    when name == "FIXEDBIN" | name == "FIXEDDEC" | name == "FLOATBIN" | name == "FLOATDEC" | name == "SIGNED" | name == "UNSIGNED" then do
      self~needArgs(name, a, 1, (name~left(5) == "FLOAT")~?(2, 3))
      base = "BIN"
      if name~right(3) == "DEC" then base = "DEC"
      x = self~arithOf(a[1])
      t = x~t
      mx = self~maxP(base)
      q = 0
      if a~items > 1 then do
        p = self~intOf(a[2])
        if a~items > 2 then q = self~intOf(a[3])
        top = mx
        if name == "UNSIGNED" then top = mx + 1
        if name~left(5) == "FLOAT" then top = self~dialect~floatLimit(base)
        if p < 1 | p > top then self~refuse("ARGUMENTS", name": the precision" p "is outside 1 to" top)
      end
      else select
        /* the table of the manual; M and N are the greatest precisions */
        when a[1]~t~kind == "BIT" then p = (base == "BIN" | name == "FLOATBIN")~?(self~maxP("BIN"), self~decDigits(self~maxP("BIN")))
        when a[1]~t~kind == "CHAR" then do
          p = self~maxP("DEC")
          if base == "BIN" then p = self~ceil332(p) + (name~left(5) \== "FLOAT")
        end
        when t~kind == "FLOAT" | name~left(5) == "FLOAT" then p = self~floatPrec(t, base)
        otherwise
          b = self~toBase(x, base)
          p = b[2]
          q = b[3]
      end
      if name~left(5) == "FLOAT" then return self~fitType(x~v, .PlType~float(base, p))
      if name \== "UNSIGNED" then return self~fitType(x~v, .PlType~fixed(base, min(p, mx), q))
      if q \= 0 then self~refuse("UNSUPPORTED", "UNSIGNED with a scaling factor is not modelled")
      if x~v < 0 then self~refuse("UNSUPPORTED", "UNSIGNED of" self~plain(x~v)": a negative value has no unsigned one, and what the compiler makes of it is not modelled")
      return self~fitType(x~v~trunc, .PlType~new("FIXED", "BIN", p, 0, 0, 0, .nil, 1))
    end
    when name == "FIXED" | name == "DECIMAL" | name == "DEC" | name == "BINARY" | name == "BIN" | name == "FLOAT" | name == "PRECISION" | name == "PREC" then do
      self~needArgs(name, a, 1, 3)
      if a[1]~t~kind == "CPLX" then do
        /* the mode of the result is that of x: each part by itself */
        parts = .array~new
        do v over .array~of(self~realPart(a[1]), self~imagPart(a[1]))
          nodes = .array~new
          do i = 1 to a~items
            one = .directory~new
            one~kind = "NUM"
            one~pv = (i = 1)~?(v, a[i])
            nodes~append(one)
          end
          parts~append(self~builtin(name, nodes, f, n))
        end
        return self~cplxOf(parts[1]~v, parts[2]~v, parts[1]~t)
      end
      x = self~arithOf(a[1])
      t = x~t
      base = t~base
      kind = t~kind
      if name == "DECIMAL" | name == "DEC" then base = "DEC"
      if name == "BINARY" | name == "BIN" then base = "BIN"
      if name == "FIXED" then kind = "FIXED"
      if name == "FLOAT" then kind = "FLOAT"
      if self~dialect~subsetG then do
        if a~items = 1 & (name == "FIXED" | name == "FLOAT") then self~refuse("FLAVOUR", name"(x) needs the precision in this flavour: "name"(x, p) (manual p. 15-11)")
        if a~items = 1 & kind == "FIXED" & base == "BIN" & t~base == "DEC" & t~q \= 0 then self~refuse("FLAVOUR", name"(x) of a decimal value with a fraction needs the precision in this flavour: "name"(x, p) (manual p. 15-8)")
        if kind == "FIXED" & base == "BIN" & a~items = 3 then if self~intOf(a[3]) \= 0 then self~refuse("FLAVOUR", name": a binary result has the scale factor zero in this flavour (manual p. 9-5)")
      end
      /* PL/I (F): without p the default precision, whatever x has (C28-8201-1, section G, FLOAT) */
      if a~items = 1 & name == "FLOAT" then if self~dialect~name == "f" then return self~fitType(x~v, .PlType~float(base, (base == "BIN")~?(21, 6)))
      if a~items = 1 then do
        if kind == "FLOAT" then do
          if t~kind == "FLOAT" then p = self~floatPrec(t, base)
          else p = (base == t~base)~?(t~p, self~floatPrec(t, base))
          return self~fitType(x~v, .PlType~float(base, p))
        end
        /* FIXED(x) has the default precision, whatever x has: FIXED(12.75) is 12 */
        if t~kind == "FLOAT" | name == "FIXED" then return self~fitType(x~v, .PlType~fixed(base, (base == "BIN")~?(15, 5), 0))
        xb = self~toBase(x, base)
        return .PlVal~new(xb[1], .PlType~fixed(base, xb[2], xb[3]))
      end
      p = self~intOf(a[2])
      q = 0
      if a~items = 3 then do
        q = self~intOf(a[3])
        kind = "FIXED"
      end
      if kind == "FLOAT" then do
        if p < 1 | p > self~dialect~floatLimit(base) then self~refuse("ARGUMENTS", name": the precision" p "is outside 1 to" self~dialect~floatLimit(base))
        return self~fitType(x~v, .PlType~float(base, p))
      end
      if p < 1 | p > self~maxP(base) then self~refuse("ARGUMENTS", name": the precision" p "is outside 1 to" self~maxP(base))
      return self~fitType(x~v, .PlType~fixed(base, p, q))
    end
    when name == "SQRTF" then return self~builtin("SQRT", argNodes, f, n)
    when "SQRT EXP LOG LOG10 LOG2 SIN COS TAN SIND COSD TAND ATAN ATAND ASIN ACOS SINH COSH TANH ATANH ERF ERFC GAMMA LOGGAMMA"~wordPos(name) > 0 then do
      if name~left(4) == "ATAN" & name \== "ATANH" then do
        self~needArgs(name, a, 1, 2)
        if a~items = 2 then do
          /* the angle of the point (y, x): all four quarters */
          x = self~arithOf(a[1])
          y = self~arithOf(a[2])
          t = self~commonArith(.array~of(x, y))
          p = max(self~floatPrec(x~t, t~base), self~floatPrec(y~t, t~base))
          t = .PlType~float(t~base, p)
          if x~v = 0 & y~v = 0 then self~raiseError(self~mathCode("ATAN", t), name "of 0 and 0")
          how = (name == "ATAN")~?("R", "D")
          numeric digits 40
          d = 40
          half = rxCalcArcTan(1, d, how) * 2
          select
            when y~v = 0 then r = half * x~v~sign
            when y~v > 0 then r = rxCalcArcTan(x~v / y~v, d, how)
            when x~v >= 0 then r = 2 * half + rxCalcArcTan(x~v / y~v, d, how)
            otherwise r = rxCalcArcTan(x~v / y~v, d, how) - 2 * half
          end
          return self~fitType(r, t)
        end
      end
      else self~needArgs(name, a, 1, 1)
      if a[1]~t~kind == "CPLX" then do
        pt = a[1]~t~partType
        if pt~kind == "FIXED" then pt = .PlType~float(pt~base, pt~p)
        parse value self~complexMath(name, a[1]~v~word(1), a[1]~v~word(2), pt) with re im
        return self~cplxOf(self~toFloat(re, pt), self~toFloat(im, pt), pt)
      end
      x = self~arithOf(a[1])
      t = x~t
      if t~kind == "FIXED" then t = .PlType~float(t~base, t~p)
      return self~fitType(self~math(name, x~v, t), t)
    end
    /* ---- conditions ---- */
    when name == "ONCODE" then do
      info = self~condInfo
      ot = .PlType~fixed("BIN", self~dialect~oncodeBits, 0)
      if info == .nil then return .PlVal~new(0, ot)
      return .PlVal~new(info~oncode, ot)
    end
    when name == "ONLOC" | name == "ONSOURCE" | name == "ONCHAR" | name == "ONFILE" | name == "ONKEY" | name == "DATAFIELD" then do
      info = self~condInfo
      s = ""
      if info \== .nil then do
        s = info[name]
        if s == .nil then s = ""
      end
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when name == "ONAREA" then do
      info = self~condInfo
      s = ""
      if info \== .nil then if info["ONAREA"] \== .nil then s = info["ONAREA"]
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when name == "BINARYVALUE" | name == "BINVALUE" | name~left(7) == "ORDINAL" then do
      self~needArgs(name, a, 1, 1)
      if a[1]~t~kind \== "ORD" then do
        if name~left(3) == "BIN" & a[1]~t~kind == "PTR" then do
          n = self~addressOf(a[1]~v)
          if n >= 2147483648 then n = n - 4294967296
          return .PlVal~new(n, .PlType~fixed("BIN", 31, 0))
        end
        if name~left(3) == "BIN" & a[1]~t~kind == "OFFSET" then self~refuse("UNSUPPORTED", name "of a" a[1]~t~text": there are no addresses here")
        self~refuse("ARGUMENTS", name "takes an ORDINAL, and is given" a[1]~t~text)
      end
      set = a[1]~t~ordSet
      if name~left(3) == "BIN" then return .PlVal~new(a[1]~v, .PlType~fixed("BIN", 31, 0))
      at = set~place(a[1]~v)
      if name == "ORDINALNAME" then return .PlVal~new(set~names[at], .PlType~char(set~names[at]~length))
      at = at + (name == "ORDINALSUCC")~?(1, -1)
      if at < 1 | at > set~names~items then self~refuse("UNDEFINED", name "of" set~names[set~place(a[1]~v)]", the" (at < 1)~?("first", "last") "member of" set~name": the manual gives no value for that")
      return .PlVal~new(set~values[at], a[1]~t)
    end
    when name == "COLLATE" then do
      s = .mutableBuffer~new
      do i = 0 to 255
        s~append(self~dialect~fromStorage(i~d2c))
      end
      return .PlVal~new(s~string, .PlType~char(256))
    end
    when name == "PROCEDURENAME" | name == "PROCNAME" | name == "MAINNAME" then do
      if name == "MAINNAME" then s = self~mainName
      else s = self~procedureOf(f)
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when name == "PACKAGENAME" then do
      g = f
      outer = ""
      do while g \== .nil
        if g~block~kind == "PROC" | g~block~kind == "PACKAGE" then outer = g~block~names[1]
        g = g~parent
      end
      return .PlVal~new(outer, .PlType~char(outer~length))
    end
    when name == "SOURCELINE" then return .PlVal~new(f~startLine, .PlType~fixed("BIN", 31, 0))
    when name == "UNHEX" then do
      self~needArgs(name, a, 1, 2)
      if a[1]~t~kind \== "CHAR" then self~refuse("ARGUMENTS", "UNHEX takes a CHARACTER value")
      h = a[1]~v
      if a~items = 2 then do
        z = self~toChar(a[2])
        if z~length \= 1 then self~refuse("ARGUMENTS", "UNHEX: the second argument is one character")
        t = ""
        do while h~length > 8
          if h~substr(9, 1) \== z then self~refuse("ARGUMENTS", "UNHEX: '"z"' does not stand after every 8 characters")
          t = t || h~left(8)
          h = h~substr(10)
        end
        h = t || h
      end
      bad = h~verify("0123456789ABCDEFabcdef")
      if bad > 0 then self~raiseCond("CONVERSION", 600, "UNHEX: '"h~substr(bad, 1)"' is no hexadecimal digit")
      if h~length // 2 = 1 then self~refuse("ARGUMENTS", "UNHEX of an odd number of digits:" h~length)
      r = self~dialect~fromStorage(h~x2c)
      return .PlVal~new(r, .PlType~char(r~length))
    end
    when name == "ISMAIN" then return .PlVal~new((self~procedureOf(f) == self~mainName)~?(1, 0), .PlType~bit(1))
    when name == "COUNT" then do
      self~needArgs(name, a, 1, 1)
      fl = a[1]~v
      if a[1]~t~kind \== "FILE" then self~refuse("ARGUMENTS", "COUNT takes a file")
      if fl~name == "SYSPRINT" then n = self~sysprint~count
      else if fl~name == "SYSIN" then n = self~sysin~count
      else if fl~isOpen \= 1 then n = 0
      else do
        st = fl~stream
        if st == .nil then self~refuse("FILE", "COUNT("fl~name"): the file is not a STREAM file")
        n = st~count
      end
      return .PlVal~new(n, bif)
    end
    when name == "SQUEEZE" | name == "COLLAPSE" then do
      self~needArgs(name, a, 2, 3)
      if a[1]~t~kind \== "CHAR" then self~refuse("ARGUMENTS", name "takes a CHARACTER string")
      ok = (a[2]~t~kind == "CHAR" & a[2]~t~varying \= 1)
      if ok then ok = (a[2]~v~length = 1)
      if \ok then self~refuse("ARGUMENTS", "the second argument of" name "is a CHARACTER(1) value that is not VARYING")
      s = a[1]~v
      c = a[2]~v
      n = 1
      if a~items = 3 then n = max(1, self~intOf(a[3]))
      if n <= s~length then do
        head = s~left(n - 1)
        tail = s~substr(n)
        /* the manual's text leaves what lies before n alone; its examples show it squeezed. Where the two differ nobody has judged */
        if head~pos(c || c) > 0 | (n > 1 & head~right(1) == c & tail~left(1) == c) then self~refuse("UNSUPPORTED", name "from position" n": characters to squeeze lie before it, and the text and the examples of the manual say different things about them")
        if name == "COLLAPSE" then do
          if n > 1 & tail~left(1) == c then self~refuse("UNSUPPORTED", "COLLAPSE from position" n", where one of the characters stands: whether it counts as leading the manual does not say")
          tail = tail~strip("B", c)
        end
        out = .mutableBuffer~new
        last = .false
        do i = 1 to tail~length
          same = (tail~subchar(i) == c)
          if \(same & last) then out~append(tail~subchar(i))
          last = same
        end
        s = head || out~string
      end
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when name == "REPLACE" then do
      self~needArgs(name, a, 3, 5)
      do i = 1 to 3
        if a[i]~t~kind \== "CHAR" then self~refuse("ARGUMENTS", "REPLACE takes three CHARACTER strings; argument" i "is" a[i]~t~text)
      end
      s = a[1]~v
      find = a[2]~v
      if find == "" then self~refuse("ARGUMENTS", "REPLACE looks for a string with nothing in it")
      n = 1
      times = 1
      if a~items > 3 then n = self~intOf(a[4])
      if a~items > 4 then times = self~intOf(a[5])
      if times < 0 then self~refuse("ARGUMENTS", "REPLACE" times "times: the number must not be negative")
      if n < 1 | n > s~length then do
        if self~isEnabled("STRINGRANGE") then self~raiseCond("STRINGRANGE", 350, "REPLACE from position" n "of a string of" s~length)
        s = ""
      end
      else do
        head = s~left(n - 1)
        tail = s~substr(n)
        if times = 0 then tail = tail~changeStr(find, a[3]~v)
        else tail = tail~changeStr(find, a[3]~v, times)
        s = head || tail
      end
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when name == "PLISHUTDN" then do
      /* AS/400: 127 when the job is being cancelled, which nobody does here */
      self~needArgs(name, a, 0, 0)
      return .PlVal~new(0, .PlType~fixed("BIN", 15, 0))
    end
    when name == "PLIRETV" then return .PlVal~new(self~retcode, int31)
    when name == "ONCONDCOND" then do
      self~needArgs(name, a, 0, 0)
      info = self~condInfo
      s = ""
      if info \== .nil then if info~name~left(9) == "CONDITION" then if info~onfile \== .nil then s = info~onfile
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when name == "TIMESTAMP" then do
      self~needArgs(name, a, 0, 0)
      c = self~clock
      s = c~substr(1, 4)"-"c~substr(5, 2)"-"c~substr(7, 2)"-"c~substr(9, 2)"."c~substr(11, 2)"."c~substr(13, 2)"."c~substr(15, 3)"000"
      return .PlVal~new(s, .PlType~char(26))
    end
    when name == "EDIT" then do
      self~needArgs(name, a, 2, 2)
      pic = .PlPic~new(self~toChar(a[2])~translate)
      if pic~problem \== "" then self~refuse("PICTURE", pic~problem)
      t = .PlType~picture(pic)
      s = self~toChar(.PlVal~new(self~convert(a[1], t), t))
      return .PlVal~new(s, .PlType~char(s~length))
    end
    /* ---- the clock: what the host set, the same on every run ---- */
    when name == "DATE" then do
      t = .PlType~char(6)
      if self~datesOn then do
        t = t~copy
        t~datePat = "YYMMDD"
      end
      return .PlVal~new(self~clock~substr(3, 6), t)
    end
    when name == "TIME" then return .PlVal~new(self~clock~substr(9, 9), .PlType~char(9))
    when name == "DATETIME" then do
      self~needArgs(name, a, 0, 1)
      if a~items = 0 then return .PlVal~new(self~clock, .PlType~char(17))
      c = self~clock
      secs = c~substr(9, 2) * 3600 + c~substr(11, 2) * 60 + c~substr(13, 2) + c~substr(15, 3) / 1000
      s = self~writeDate(self~lilian(c~left(8)), self~toChar(a[1]), secs)
      return .PlVal~new(s, .PlType~char(s~length))
    end
    /* ---- dates as numbers of days: day 1 is 15 October 1582 (Lilian) ---- */
    when name == "DAYS" then do
      self~needArgs(name, a, 0, 3)
      if a~items = 0 then return .PlVal~new(self~lilian(self~clock~left(8)), int31)
      pattern = "YYYYMMDDHHMISS999"
      if a~items >= 2 then pattern = self~toChar(a[2])
      w = .nil
      if a~items = 3 then w = self~intOf(a[3])
      ymd = self~readDate(self~toChar(a[1]), pattern, w)
      if ymd == "" then self~raiseError(9, "DAYS: '"self~toChar(a[1])"' is not a date in the pattern '"pattern"'")
      return .PlVal~new(self~lilian(ymd), int31)
    end
    /* ---- dates as numbers of seconds: 0 is the midnight that starts 14 October 1582 ---- */
    when name == "SECS" then do
      self~needArgs(name, a, 0, 3)
      if a~items = 0 then do
        ymd = self~readDate(self~clock, "YYYYMMDDHHMISS999")
        return .PlVal~new(self~lilian(ymd) * 86400 + self~secsOfDay, .PlType~float("BIN", 53))
      end
      pattern = "YYYYMMDDHHMISS999"
      if a~items >= 2 then pattern = self~toChar(a[2])
      w = .nil
      if a~items = 3 then w = self~intOf(a[3])
      ymd = self~readDate(self~toChar(a[1]), pattern, w)
      if ymd == "" then self~raiseError(9, "SECS: '"self~toChar(a[1])"' is not a date and time in the pattern '"pattern"'")
      return .PlVal~new(self~lilian(ymd) * 86400 + self~secsOfDay, .PlType~float("BIN", 53))
    end
    when name == "REPATTERN" then do
      self~needArgs(name, a, 3, 4)
      w = .nil
      if a~items = 4 then w = self~intOf(a[4])
      d = self~toChar(a[1])
      target = self~toChar(a[2])
      source = self~toChar(a[3])
      ymd = self~readDate(d, source, w)
      if ymd == "" then self~raiseError(9, "REPATTERN: '"d"' is not a date in the pattern '"source"'")
      self~yearFits(name, ymd, target, w)
      secs = self~secsOfDay
      s = self~writeDate(self~lilian(ymd), target, secs)
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when name == "SECSTODATE" then do
      self~needArgs(name, a, 1, 3)
      w = .nil
      if a~items = 3 then w = self~intOf(a[3])
      pattern = "YYYYMMDDHHMISS999"
      if a~items >= 2 then pattern = self~toChar(a[2])
      secs = self~arithOf(a[1])~v
      if secs < 86400 then self~raiseError(9, "SECSTODATE:" secs "seconds is not in a day on or after 15 October 1582")
      days = (secs / 86400)~trunc
      self~noteYear(name, days, pattern, w)
      s = self~writeDate(days, pattern, secs - days * 86400)
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when name == "SECSTODAYS" then do
      self~needArgs(name, a, 1, 1)
      return .PlVal~new((self~arithOf(a[1])~v / 86400)~trunc, int31)
    end
    when name == "DAYSTOSECS" then do
      self~needArgs(name, a, 1, 1)
      return .PlVal~new(self~intOf(a[1]) * 86400, .PlType~float("BIN", 53))
    end
    when name == "VALIDDATE" then do
      self~needArgs(name, a, 1, 3)
      pattern = "YYYYMMDDHHMISS999"
      if a~items >= 2 then pattern = self~toChar(a[2])
      w = .nil
      if a~items = 3 then w = self~intOf(a[3])
      return .PlVal~new((self~readDate(self~toChar(a[1]), pattern, w) \== "")~string, .PlType~bit(1))
    end
    when name == "Y4DATE" | name == "Y4JULIAN" | name == "Y4YEAR" then do
      /* a two-digit year gets its century from a window of a hundred years */
      self~needArgs(name, a, 1, 2)
      need = 6
      if name == "Y4JULIAN" then need = 5
      if name == "Y4YEAR" then need = 2
      d = self~toChar(a[1])
      /* more characters than the pattern takes must be blanks in front */
      if d~length > need then if d~left(d~length - need) = "" then d = d~right(need)
      if d~length \== need then self~refuse("ARGUMENTS", name "needs" need "characters and is given" d~length)
      if d~verify("0123456789") > 0 then self~refuse("ARGUMENTS", name": '"d"' is not all digits; what the real function makes of it is not modelled")
      w = .nil
      if a~items = 2 then w = self~intOf(a[2])
      from = self~windowStart(w)
      yy = d~left(2)
      century = from % 100
      if yy < from // 100 then century = century + 1
      s = century || yy~right(2, "0") || d~substr(3)
      return .PlVal~new(s, .PlType~char(s~length, .false))
    end
    when name == "MAXDATE" | name == "MINDATE" then do
      self~needArgs(name, a, 1, 1)
      s = ""
      late = (name == "MAXDATE")
      do tok over self~patternParts(self~toChar(a[1]))
        select
          when tok == "YYYY" then s = s || late~?("9999", "1582")
          when tok == "YY" | tok~left(1) == "Z" then self~refuse("UNSUPPORTED", name "of a pattern with a year of two digits: the window decides, and the manual does not say how")
          when tok == "MM" then s = s || late~?("12", "10")
          when tok == "MMM" then s = s || late~?("DEC", "OCT")
          when tok == "Mmm" then s = s || late~?("Dec", "Oct")
          when tok == "DD" then s = s || late~?("31", "14")
          when tok == "DDD" then s = s || late~?("365", "287")
          when tok == "HH" then s = s || late~?("23", "00")
          when tok == "MI" | tok == "SS" then s = s || late~?("59", "00")
          when tok~verify("9") = 0 then s = s || late~?(tok, "0"~copies(tok~length))
          otherwise s = s || tok
        end
      end
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when name == "WEEKDAY" then do
      /* 1 is Sunday, 7 is Saturday */
      self~needArgs(name, a, 0, 1)
      if a~items = 0 then d = self~lilian(self~clock~left(8))
      else d = self~intOf(a[1])
      return .PlVal~new((d + 4) // 7 + 1, int31)
    end
    when name == "DAYSTODATE" then do
      self~needArgs(name, a, 1, 3)
      w = .nil
      if a~items = 3 then w = self~intOf(a[3])
      pattern = "YYYYMMDDHHMISS999"
      if a~items >= 2 then pattern = self~toChar(a[2])
      self~noteYear(name, self~intOf(a[1]), pattern, w)
      s = self~writeDate(self~intOf(a[1]), pattern)
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when name == "LINENO" then do
      self~needArgs(name, a, 0, 1)
      out = self~printStream(name, a)
      if out == .nil then return .PlVal~new(0, bif)
      return .PlVal~new(out~lineNo, bif)
    end
    when name == "ONCOUNT" then do
      /* conditions that wait behind the one in hand: there is no tasking here, so none */
      self~needArgs(name, a, 0, 0)
      return .PlVal~new(0, bif)
    end
    when name == "PAGENO" then do
      self~needArgs(name, a, 0, 1)
      out = self~printStream(name, a)
      if out == .nil then return .PlVal~new(0, bif)
      return .PlVal~new(out~pageNo, bif)
    end
    otherwise self~refuse("UNSUPPORTED", "the built-in function" name "is not supported")
  end

/* a value as whole FIXED BINARY, for the shifts */
::method wholeBin
  use arg name, val
  x = self~arithOf(val)
  if x~t~unsigned == 1 then self~refuse("UNSUPPORTED", name "of an UNSIGNED value: its result is UNSIGNED, which is not modelled here")
  if x~t~kind == "FLOAT" then return self~fitType(x~v~trunc, .PlType~fixed("BIN", min(self~maxP("BIN"), self~floatPrec(x~t, "BIN")), 0))
  b = self~toBase(x, "BIN")
  return .PlVal~new(b[1]~trunc, .PlType~fixed("BIN", b[2], 0))

/* the order of values for QUICKSORT: that of a comparison in the program */
::class PlValueOrder public
::method init
  expose engine
  use arg engine
::method compare
  expose engine
  use arg a, b
  if engine~compare("<", a, b) then return -1
  if engine~compare(">", a, b) then return 1
  return 0

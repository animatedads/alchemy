/* PlStreamIO.cls - PUT, GET, OPEN, CLOSE, READ and WRITE of the Rexxmas      */
/* PL/I interpreter. No file of the host is touched: SYSIN is the input text  */
/* given to run, every other input file is a dataset the host put into        */
/* engine~datasets, and what the program writes comes back in the result.     */
/* Architecture: Tom Dyer. Code: Claude (Fable 5.2).                          */
::options digits 80 novalue error
::requires "PlRuntime.cls"

::class PlStreamIO public mixinclass Object
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"

/* ----------------------------------------------------------------- files */
::method fileFor
  use arg name, d = .nil
  files = self~files
  fl = files[name]
  if fl == .nil then do
    fl = .PlFile~new(name)
    files[name] = fl
    if name == "SYSPRINT" then do
      fl~stream = self~sysprint
      fl~kind = "STREAM"
      fl~mode = "OUTPUT"
      fl~isOpen = 1
    end
    if name == "SYSIN" then do
      fl~stream = self~sysin
      fl~kind = "STREAM"
      fl~mode = "INPUT"
      fl~isOpen = 1
    end
  end
  if d \== .nil then if d~fileAttrs \== .nil then do
    fl~declared = d~fileAttrs
    if d~env \== .nil then fl~env = d~env
    fl~attrs = d~fileAttrs
    /* DCL SYSIN FILE RECORD INPUT; DCL SYSPRINT FILE RECORD OUTPUT: files like any other, on the same data sets */
    if name == "SYSPRINT" | name == "SYSIN" then if fl~stream == self~sysprint | fl~stream == self~sysin then,
      do w over "RECORD UPDATE SEQUENTIAL SEQL DIRECT KEYED BUFFERED BUF UNBUFFERED UNBUF"~makeArray(" ")
      if (" "d~fileAttrs~upper" ")~pos(" "w" ") > 0 then do
        fl~stream = .nil
        fl~kind = ""
        fl~mode = ""
        fl~isOpen = 0
      end
    end
  end
  return fl

/* the input of the run as the records of SYSIN: cards of 80 columns, or as long as ENVIRONMENT or --lrecl says */
::method cards
  use arg fl
  n = self~lrecl
  if n == .nil then n = 80
  if fl~recLen > 0 then n = fl~recLen
  out = .array~new
  text = self~sysin~text
  if text == .nil then return out
  do line over text~makeArray("0A"x)
    line = line~strip("T", "0D"x)
    if line~length < n then line = line~left(n)
    out~append(self~dialect~toRecord(line))
  end
  return out

/* a record written to SYSPRINT is a line of the output. ENVIRONMENT(CTLASA): its first character moves the     */
/* paper before the line is printed; ENVIRONMENT(CTL360): its first byte is the command of the printer, which    */
/* moves the paper after the line                                                                              */
::method printRecord
  use arg fl, rec
  out = self~sysprint
  env = ""
  if fl~env \== .nil then env = fl~env~upper
  line = self~dialect~fromRecord(rec)
  before = 1
  after = 0
  select
    when env~pos("CTLASA") > 0 then do
      c = line~left(1)
      line = line~substr(2)
      at = "+ 0-1"~pos(c)
      if at > 0 then before = at - 1
      else self~note("CARRIAGE_CONTROL", "the first character '"c"' of a record of SYSPRINT is not one of + blank 0 - 1: it is taken as one line")
    end
    when env~pos("CTL360") > 0 then do
      c = rec~left(1)~c2x
      line = line~substr(2)
      before = 0
      at = "01 09 11 19 89 03 0B 13 1B 8B"~wordPos(c)
      if at = 0 then self~note("CARRIAGE_CONTROL", "the first byte '"c"'X of a record of SYSPRINT is no printer command that is known here: the line is printed with one line after it")
      if at = 0 then after = 1
      else after = (at - 1) // 5
      if at > 5 then line = ""
    end
    otherwise nop
  end
  if out~text == "" & before \= 4 then before = max(0, before - 1)
  out~started = 1
  if before = 4 then out~page
  else if before = 0 then do
    if out~col > 1 & line \== "" then out~skip(0)
  end
  else do before
    out~newline
  end
  out~linesize = max(out~linesize, line~length + 1)
  out~put(line)
  if after = 4 then out~page
  else do after
    out~newline
  end

/* two attributes of one file that contradict one another, "" when none do */
::method attributeClash
  use arg attrs
  a = attrs~upper~changeStr("SEQL", "SEQUENTIAL")~changeStr("UNBUF ", "UNBUFFERED ")
  record = "RECORD UPDATE SEQUENTIAL DIRECT KEYED BUFFERED BUF UNBUFFERED UNBUF"
  pairs = .array~of("INPUT", "OUTPUT UPDATE PRINT", "OUTPUT", "UPDATE", "SEQUENTIAL", "DIRECT", "STREAM", record, "PRINT", record)
  do i = 1 to pairs~items by 2
    if a~wordPos(pairs[i]) = 0 then iterate
    do w over pairs[i + 1]~makeArray(" ")
      if a~wordPos(w) > 0 then return pairs[i] "and" w
    end
  end
  return ""

/* KEY, KEYFROM and KEYTO need a KEYED file; DIRECT needs a key each time */
::method keyedRules
  use arg s, fl
  keyed = (fl~attrs~wordPos("KEYED") > 0 | fl~attrs~wordPos("DIRECT") > 0)
  if (s~keyE \== .nil | s~keyTo \== .nil | s~keyStar == 1) & \keyed then,
    self~raiseError(1009, s~kind "with a key on file" fl~name", which has not the attribute KEYED")
  if s~keyE == .nil & s~keyStar \== 1 & fl~attrs~wordPos("DIRECT") > 0 then,
    self~raiseError(1009, s~kind "without a key on file" fl~name", which is DIRECT")

/* what ENVIRONMENT says of the records: F(80), F(800,80), F RECSIZE(80),   */
/* V(104,100), VB BLKSIZE(..) RECSIZE(..), SCALARVARYING. In a V file the    */
/* length counts the four control bytes, which are not data.                 */
::method readEnvironment
  use arg fl
  fl~recLen = 0
  fl~recFixed = 0
  fl~scalarVar = 0
  fl~regional = 0
  if fl~env == .nil then return
  if self~dialect~subsetG then return
  parse value fl~env~upper~space(0) with "REGIONAL(" kindOf ")"
  if kindOf \== "" then fl~regional = kindOf
  t = fl~env~upper~changeStr("(", " ( ")~changeStr(")", " ) ")~changeStr(",", " ")~space
  if t~wordPos("SCALARVARYING") > 0 then fl~scalarVar = 1
  form = ""
  len = ""
  do i = 1 to t~words
    w = t~word(i)
    if "F FB FS FBS V VB VS VBS U"~wordPos(w) > 0 & form == "" then do
      form = w
      /* the old form: F(block, record) or F(block) */
      if t~word(i + 1) == "(" then do
        parse value t~subWord(i + 2) with inside ")"
        if inside~words = 2 then len = inside~word(2)
        else if inside~words = 1 then do
          len = inside~word(1)
          if form~left(1) == "V" & len~dataType("W") then len = len - 4
        end
      end
    end
    if w == "RECSIZE" & t~word(i + 1) == "(" & t~word(i + 3) == ")" then len = t~word(i + 2)
  end
  if form == "" | len == "" then return
  if \len~dataType("W") then do
    self~note("RECSIZE_UNKNOWN", "the record length of file" fl~name "is" len", which is not a number written in ENVIRONMENT: the length of its records is not checked")
    return
  end
  if form~left(1) == "V" then len = len - 4
  if len < 1 then self~refuse("FILE", "the ENVIRONMENT of file" fl~name "leaves no room for data in a record")
  fl~recLen = len
  fl~recFixed = (form~left(1) == "F")

/* a scalar VARYING character string that goes to or from a record by itself */
::method scalarVarying
  use arg fl, st
  if \st~isA(.PlVar) then return .false
  if st~t~kind \== "CHAR" then return .false
  if st~t~varying \= 1 then return .false
  /* AS/400 PL/I: READ sets the length from the record, and a longer variable is no fault (manual p. 11-18) */
  if self~dialect~readOptions then return .true
  return \self~dialect~subsetG

/* the bytes that WRITE and REWRITE transmit, made as long as the file wants them */
::method outRecord
  use arg fl, st
  self~recordVariable(st, "FROM", fl)
  if self~bitVarying(st) then do
    /* whole bytes, the bits from the left; the length prefix counts bits */
    v = self~load(st)~v
    rec = v || "0"~copies((8 - v~length // 8) // 8)
    if rec \== "" then rec = rec~b2x~x2c
    if fl~scalarVar = 1 then rec = self~binBytes(v~length, 2) || rec
    return self~fitRecord(fl, rec, st~name)
  end
  rec = self~image(st)
  if self~scalarVarying(fl, st) then do
    n = self~load(st)~v~length
    at = st~t~extraBytes
    /* of a VARYINGZ string the end mark is transmitted too, of the others the length only when SCALARVARYING asks for it */
    if st~t~varKind == "Z" then rec = rec~left(n + 1)
    else if fl~scalarVar = 1 then rec = rec~left(at + n)
    else rec = rec~substr(at + 1, n)
  end
  return self~fitRecord(fl, rec, st~name)

/* INTO and FROM name a variable: no function, label or file */
::method recordVariable
  use arg st, what, fl
  if st~isA(.PlEntry) | st~isA(.PlLabel) | st~isA(.PlFile) then self~refuse("TYPE", what "of a record statement on file" fl~name "takes a variable; what stands there is a procedure, a label or a file. Assign the value to a variable first")
  if self~dialect~name == "f" then self~recordInF(st, what)

/* PL/I (F): a record variable is a variable at level 1 without subscripts (C28-8201-1 p. 117, 322, 324) */
::method recordInF
  use arg st, what
  if st~isA(.PlVar) then if st~home \== .nil then,
    self~note("NOT_IN_F", st~name "is a part of an array or a structure: in PL/I (F)" what "takes a variable at level 1 without subscripts")

::method bitVarying
  use arg st
  if \st~isA(.PlVar) then return .false
  return st~t~kind == "BIT" & st~t~varying = 1 & \self~dialect~subsetG

::method fitRecord
  use arg fl, rec, what
  if fl~recLen = 0 | fl~hostMode = 1 | fl~db \== .nil then return rec
  if rec~length > fl~recLen then do
    extra = .directory~new
    extra~onfile = fl~name
    self~raiseCond("RECORD:"fl~name, 22, "a record of" rec~length "bytes is written from" what", and the records of the file hold" fl~recLen, extra)
    return rec~left(fl~recLen)
  end
  if rec~length < fl~recLen & fl~recFixed then do
    extra = .directory~new
    extra~onfile = fl~name
    self~raiseCond("RECORD:"fl~name, 21, "a record of" rec~length "bytes is written from" what", and every record of the file has" fl~recLen, extra)
    self~note("RECORD_FILLED", "a record of" rec~length "bytes goes to file" fl~name", whose records have" fl~recLen": the rest of the record is undefined; it is filled with blanks here")
    return rec || self~dialect~toRecord(" "~copies(fl~recLen - rec~length))
  end
  return rec

/* GET or PUT without FILE: where SYSIN or SYSPRINT is declared as something else, it is that name */
::method mustBeFile
  use arg name, kw, f
  thing = self~lookup(f, name)
  if thing == .nil | thing == "BUILTIN" then return
  if thing~isA(.PlVar) then if thing~t~kind == "FILE" then return
  if \thing~isA(.PlFile) then self~refuse("TYPE", kw "without FILE means FILE("name"), and" name "is declared here as something that is no file")

::method getFile
  use arg ref, f
  name = ref~parts[1]~name
  thing = self~lookupAny(f, name)
  if thing == .nil then return self~fileFor(name)
  if thing~isA(.PlVar) then thing = self~load(thing)~v
  if \thing~isA(.PlFile) then self~refuse("TYPE", name "is used as a file and is not one")
  return thing

/* the file cannot be opened. An OPEN statement tries all its files first and */
/* raises the conditions after that, from left to right: late collects them;   */
/* a file opened by GET, PUT or a record statement raises at once              */
::method notOpened
  use arg fl, code, what, late
  fl~attrs = fl~declared
  fl~title = fl~name
  fl~mode = ""
  fl~kind = ""
  if late \== .nil then late~append(.array~of(fl, code, what))
  else self~cannotOpen(fl, code, what)
  return .nil

/* the ON-unit for UNDEFINEDFILE came back: the statement goes on if it opened the file */
::method mustBeOpen
  use arg s, fl
  if fl~isOpen \= 1 then self~raiseError(1016, s~kind "on file" fl~name", which could not be opened; the ON UNDEFINEDFILE unit came back and had not opened it")

::method cannotOpen
  use arg fl, code, what
  extra = .directory~new
  extra~onfile = fl~name
  self~raiseCond("UNDEFINEDFILE:"fl~name, code, what, extra)

/* Two files open on one data set, and one of them writes: what the other sees depends */
/* on buffers, on the access method and on the share options of the data set. AS/400    */
/* data base files share their records (PlDataBase.cls); nothing else is guessed.       */
::method openTwice
  use arg fl
  at = fl~title~upper
  if at == "SYSPRINT" then return
  do nm over self~files~allIndexes
    o = self~files[nm]
    if o == fl | o~isOpen \= 1 then iterate
    if o~title~upper \== at then iterate
    if o~mode == "INPUT" & fl~mode == "INPUT" then iterate
    if self~dialect~readOptions & o~kind == "RECORD" & fl~kind == "RECORD" then iterate
    self~refuse("FILE", "file" fl~name "is opened for" fl~mode "on the data set" fl~title", and file" o~name "is open on it for" o~mode": what one of them sees of the other's records depends on buffers and on how the data set may be shared. Close the one before the other is opened")
  end

::method openFile
  use arg fl, mode, kind, late = .nil
  if fl~isOpen = 1 then return .nil
  attrs = fl~attrs
  if attrs~wordPos("INPUT") > 0 then mode = "INPUT"
  if attrs~wordPos("OUTPUT") > 0 | attrs~wordPos("PRINT") > 0 then mode = "OUTPUT"
  if attrs~wordPos("UPDATE") > 0 then mode = "UPDATE"
  if attrs~wordPos("RECORD") > 0 then kind = "RECORD"
  /* implied attributes (LR, Merged and implied attributes) */
  do w over "UPDATE SEQUENTIAL SEQL DIRECT KEYED BUFFERED BUF UNBUFFERED UNBUF"~makeArray(" ")
    if attrs~wordPos(w) > 0 then kind = "RECORD"
  end
  clash = self~attributeClash(attrs)
  if clash \== "" then do
    return self~notOpened(fl, 81, "file" fl~name "cannot be opened:" clash "are attributes that do not go together", late)
  end
  if attrs~wordPos("STREAM") > 0 | attrs~wordPos("PRINT") > 0 then kind = "STREAM"
  if fl~env \== .nil then do w over "BKWD ASCII BUFOFF TP COBOL"~makeArray(" ")
    if fl~env~upper~changeStr("(", " ( ")~space~wordPos(w) > 0 then self~refuse("UNSUPPORTED", "file" fl~name "is opened and has" w "in ENVIRONMENT: it changes which records are read, or how their bytes lie, and is not supported")
  end
  fl~mode = mode
  fl~kind = kind
  fl~readBuf = .nil
  if self~fileHost == .nil then self~openTwice(fl)
  if kind == "RECORD" then self~readEnvironment(fl)
  /* a host that wants to know: the attributes and the ENVIRONMENT text of the file */
  if self~fileHost \== .nil then if self~fileHost~hasMethod("describe") then,
    self~fileHost~describe(fl~name, fl~title, attrs~space, fl~env)
  if mode == "OUTPUT" then do
    if self~fileHost \== .nil then do
      ans = self~fileHost~open(fl~name, fl~title, mode, kind)
      if ans == .nil then do
        return self~notOpened(fl, 84, "file" fl~name "cannot be opened for output: the host has no file named" fl~title, late)
      end
      if ans == "RECORD-AT-A-TIME" & kind == "RECORD" then fl~hostMode = 1
    end
    if kind == "RECORD" & self~dialect~readOptions & fl~hostMode \= 1 & fl~title~upper \== "SYSPRINT" then do
      /* a data base file is not emptied by OUTPUT: WRITE adds to it (manual p. 8-7) */
      have = .nil
      if self~fileHost == .nil then have = self~dbGiven(fl)
      self~dbOpen(fl, have)
    end
    else if kind == "RECORD" then do
      fl~records = .array~new
      if fl~regional > 1 then self~regionOpen(fl, .nil)
    end
    else do
      if fl~title~upper == "SYSPRINT" & self~fileHost == .nil then do
        /* OPEN FILE(LIST) TITLE('SYSPRINT'): the output of the run */
        fl~stream = self~sysprint
        fl~isOpen = 1
        return .nil
      end
      fl~stream = .PlOutStream~new(fl~name, attrs~wordPos("PRINT") > 0)
      /* the record length is the line size; a PRINT file keeps one byte for the carriage control */
      self~readEnvironment(fl)
      if fl~recLen > 1 then fl~stream~linesize = fl~recLen - (attrs~wordPos("PRINT") > 0)
    end
    fl~isOpen = 1
    return .nil
  end
  host = self~fileHost
  if host \== .nil then ds = host~open(fl~name, fl~title, mode, kind)
  else do
    ds = self~written[fl~title]
    if ds == .nil & self~dialect~readOptions then ds = self~dbGiven(fl)
    if ds == .nil then ds = self~datasets[fl~title~upper]
    if ds == .nil then ds = self~datasets[fl~name]
  end
  /* the input of the run is the data set SYSIN, by the name of the file or by TITLE */
  if ds == .nil & fl~title~upper == "SYSIN" & mode == "INPUT" & self~sysin~text \== .nil then do
    if kind == "RECORD" then ds = self~cards(fl)
    else ds = self~sysin~text
  end
  if ds == .nil then do
    return self~notOpened(fl, 84, "file" fl~name "cannot be opened: the host gave the interpreter no dataset named" fl~title, late)
  end
  if kind == "RECORD" then do
    if ds == "RECORD-AT-A-TIME" then do
      fl~hostMode = 1
      ds = .array~new
    end
    else if ds~isA(.String) then ds = ds~makeArray("0A"x)
    if mode == "UPDATE" then ds = ds~copy
    if attrs~wordPos("BACKWARDS") > 0 then do
      /* the last record comes first */
      if mode \== "INPUT" then self~refuse("FILE", "file" fl~name "is BACKWARDS, which goes with SEQUENTIAL INPUT only")
      back = .array~new
      do i = ds~items to 1 by -1
        back~append(ds[i])
      end
      ds = back
    end
    fl~records = ds
    fl~next = 1
    fl~current = 0
    if fl~regional > 1 then self~regionOpen(fl, ds)
    if self~dialect~readOptions & fl~hostMode \= 1 then self~dbOpen(fl, ds)
  end
  else do
    if \ds~isA(.String) then ds = ds~makeString("L", "0A"x)
    fl~stream = .PlInStream~new(self~inputImage(ds))
  end
  fl~isOpen = 1
  return .nil

::method xOPEN
  use arg s, f
  late = .array~new
  do o over s~files
    fl = self~getFile(o~file, f)
    if o~title \== .nil & (fl~isOpen \= 1 | fl~name == "SYSPRINT") then do
      fl~title = self~toChar(self~scalar(self~ev(o~title, f)))~strip
      if self~dialect~readOptions then fl~title = self~dbTitle(fl~title)
      if self~dialect~name == "f" & fl~title~length > 8 then do
        self~note("TITLE_CUT", "TITLE('"fl~title"'): PL/I (F) takes the first eight characters as the name of the DD statement (C28-8201-1 p. 315)")
        fl~title = fl~title~left(8)
      end
    end
    if fl~name == "SYSPRINT" & fl~stream == self~sysprint then do
      /* SYSPRINT is there without an OPEN; an OPEN before anything is written gives its sizes */
      out = self~sysprint
      if out~started = 1 then do
        if o~linesize \== .nil | o~pagesize \== .nil then self~note("OPEN_IGNORED", "SYSPRINT is open already, by an OPEN or by the first PUT: OPEN with LINESIZE or PAGESIZE has no effect. CLOSE it first")
        iterate
      end
      out~start
      if o~linesize \== .nil then out~linesize = self~sizeGiven("LINESIZE", o~linesize, f)
      if o~pagesize \== .nil then out~pagesize = self~sizeGiven("PAGESIZE", o~pagesize, f)
      iterate
    end
    if fl~isOpen = 1 then iterate
    fl~attrs = (fl~declared o~attrs)~strip
    mode = "INPUT"
    kind = "STREAM"
    if fl~attrs~wordPos("OUTPUT") > 0 then mode = "OUTPUT"
    if fl~attrs~wordPos("KEYED") > 0 | fl~attrs~wordPos("DIRECT") > 0 | fl~attrs~wordPos("SEQUENTIAL") > 0 | fl~attrs~wordPos("SEQL") > 0 then kind = "RECORD"
    self~openFile(fl, mode, kind, late)
    if fl~isOpen = 1 then do
      /* LINESIZE belongs to STREAM OUTPUT, PAGESIZE to PRINT */
      if o~linesize \== .nil & \(fl~kind == "STREAM" & fl~mode == "OUTPUT") then self~refuse("FILE", "OPEN with LINESIZE of file" fl~name", which is not a STREAM OUTPUT file")
      if o~pagesize \== .nil & fl~attrs~wordPos("PRINT") = 0 then self~refuse("FILE", "OPEN with PAGESIZE of file" fl~name", which has not the attribute PRINT")
    end
    if fl~isOpen = 1 & fl~stream \== .nil then if fl~stream~isA(.PlOutStream) then do
      if o~linesize \== .nil then fl~stream~linesize = self~sizeGiven("LINESIZE", o~linesize, f)
      if o~pagesize \== .nil then fl~stream~pagesize = self~sizeGiven("PAGESIZE", o~pagesize, f)
    end
  end
  do bad over late
    self~cannotOpen(bad[1], bad[2], bad[3])
  end
  return .nil

::method sizeGiven
  use arg what, e, f
  n = self~intOf(self~ev(e, f))
  if n < 1 then self~refuse("FILE", what"("n"): it must be 1 or more")
  return n

::method xCLOSE
  use arg s, f
  list = .array~new
  do o over s~files
    /* CLOSE FILE(*): every file that is open */
    if o~every == 1 then do nm over self~files~allIndexes~sort
      list~append(self~files[nm])
    end
    else list~append(self~getFile(o~file, f))
  end
  do fl over list
      if fl~name == "SYSPRINT" & fl~stream == self~sysprint then do
      if self~sysprint~started = 1 then do
        self~sysprint~started = 0
        self~sysprint~closed = 1
      end
      iterate
    end
    if fl~name == "SYSIN" & fl~stream == self~sysin then iterate
    if self~condStack~items > 0 & fl~isOpen = 1 then if self~condStack~lastItem~cause == "ENDFILE:"fl~name then,
      self~note("CLOSE_IN_ENDFILE", "file" fl~name "is closed in its own ENDFILE unit: the manual says to close it after the unit has ended (LR, ENDFILE condition)")
    if self~condStack~items > 0 & fl~isOpen = 1 then do w over .array~of("KEY", "RECORD", "TRANSMIT")
      if self~condStack~lastItem~cause == w":"fl~name then self~note("CLOSE_IN_UNIT", "file" fl~name "is closed in its own ON-unit for" w": what a normal return does then is not laid down (LR," w "condition)")
    end
    if fl~isOpen = 1 then self~closeFile(fl, "")
  end
  return .nil

/* close a file: what was written is kept for the result and for a later    */
/* OPEN, and handed to the host. ended is "" at a CLOSE statement and the     */
/* outcome of the run when the file was still open at the end.                */
::method closeFile
  use arg fl, ended
  if fl~pending \== .nil then do
    if ended == "PAUSED" then fl~pending = .nil
    else self~flushLocate(fl)
  end
  data = .nil
  if fl~regional > 1 & fl~mode == "OUTPUT" & fl~kind == "RECORD" then self~regionFill(fl, fl~disk~per * fl~disk~tracks)
  if fl~db \== .nil then data = self~dbClose(fl)
  else if fl~mode == "OUTPUT" | fl~mode == "UPDATE" then do
    if fl~hostMode = 1 then data = .nil
    else if fl~kind == "RECORD" then data = fl~records
    else if fl~stream \== .nil then data = fl~stream~text
    if data \== .nil then if fl~title~upper \== "SYSPRINT" then self~written[fl~title] = data
  end
  if self~fileHost \== .nil then self~fileHost~close(fl~name, fl~title, fl~mode, fl~kind, data, ended)
  fl~isOpen = 0
  fl~records = .nil
  fl~db = .nil
  fl~stream = .nil
  fl~next = 1
  fl~mode = ""
  fl~kind = ""
  fl~current = 0
  fl~hostMode = 0
  fl~attrs = fl~declared
  /* TITLE of an OPEN holds until the CLOSE */
  if ended == "" then fl~title = fl~name
  self~endSeen~remove(fl~name)

/* the end of the file inside a data item, or in an X item: ERROR and not ENDFILE */
::method endInItem
  use arg name
  if name == "STRING" then self~endfile(name)
  else self~raiseError(1018, "the end of file" name "is reached inside a data item or an X item")

::method endfile
  use arg name
  /* GET STRING has no file and no ENDFILE: the ERROR condition, ONCODE 1002 */
  if name == "STRING" then do
    self~raiseError(1002, "the string of GET STRING ends before every item of the data list has a value")
    return
  end
  extra = .directory~new
  extra~onfile = name
  /* reading on after the end is allowed and raises ENDFILE each time; a loop that waits for something else never ends */
  if self~endSeen[name] == 1 then self~note("READ_PAST_END", "file" name "is read again after its end was reached: ENDFILE is raised each time")
  self~endSeen[name] = 1
  self~raiseCond("ENDFILE:"name, 70, "the end of file" name "is reached", extra)

/* GET and PUT without FILE mean SYSIN and SYSPRINT, which may be declared RECORD */
::method mustBeStream
  use arg name, what
  fl = self~files[name]
  if fl \== .nil then if fl~stream == .nil then self~raiseError(1009, what "without FILE means" name", which is declared as a RECORD file")

/* ---------------------------------------------------- record statements */
/* open a record file for a statement, if it is not open; .false when it could not be */
::method recordFile
  use arg s, f, mode
  fl = self~getFile(s~file, f)
  if fl~isOpen \= 1 then self~openFile(fl, mode, "RECORD")
  self~mustBeOpen(s, fl)
  if fl~kind \== "RECORD" then self~raiseError(1009, s~kind "on file" fl~name", which is a STREAM file")
  self~keyedRules(s, fl)
  if s~options \== .nil & fl~hostMode \= 1 then do
    /* AS/400 PL/I: POSITION and KEYSEARCH of READ say which record is meant, */
    /* and the interpreter can answer that for a file it holds itself         */
    if \(self~dialect~readOptions & s~kind == "READ") then,
      self~refuse("FILE", s~kind "with OPTIONS("s~options"): the options belong to the system that holds the file. They are handed to a file host that answers RECORD-AT-A-TIME; this file is not held that way")
  end
  return fl

/* OPTIONS of a READ on a file the interpreter holds: (POSITION, KEYSEARCH), .nil for one not written */
::method readOptions
  use arg s, fl
  pos = .nil
  ks = .nil
  nbr = 0
  rest = s~options~upper~translate(" ", ",")
  do while rest~strip \== ""
    rest = rest~strip
    parse var rest word "(" arg ")" tail
    if word~words > 1 | rest~pos("(") = 0 then do
      parse var rest word tail
      arg = ""
    end
    word = word~strip
    arg = arg~strip
    rest = tail
    select
      when word == "POSITION" then do
        if arg == "NXT" then arg = "NEXT"
        if arg == "PRV" then arg = "PREVIOUS"
        if "NEXT PREVIOUS FIRST LAST NXTUNQ PRVUNQ NXTEQL PRVEQL"~wordPos(arg) = 0 then self~refuse("FILE", "READ with POSITION("arg"): AS/400 PL/I has NEXT, PREVIOUS, FIRST, LAST, NXTUNQ, PRVUNQ, NXTEQL and PRVEQL (manual p. 11-12 and 11-13)")
        pos = arg
      end
      when word == "KEYSEARCH" then do
        if arg == "EQL" then arg = "EQUAL"
        if arg == "AFT" then arg = "AFTER"
        if arg == "BFR" then arg = "BEFORE"
        if "EQUAL AFTER BEFORE EQLAFT EQLBFR"~wordPos(arg) = 0 then self~refuse("FILE", "READ with KEYSEARCH("arg"): AS/400 PL/I has EQUAL, AFTER, BEFORE, EQLAFT and EQLBFR (manual p. 11-13)")
        ks = arg
      end
      when word == "NBRKEYFLDS" then do
        if \arg~dataType("W") then self~refuse("FLAVOUR", "READ with NBRKEYFLDS("arg"): an integer constant is asked for in AS/400 PL/I (manual p. 7-14)")
        if arg < 1 then self~refuse("FLAVOUR", "READ with NBRKEYFLDS("arg"): at least one field is asked for")
        nbr = arg~trunc
      end
      when "RECORD INDICATORS MODIFIED"~wordPos(word) > 0 then,
        self~refuse("FILE", "READ with OPTIONS("word"): record formats and indicators belong to the system that holds the file. They are handed to a file host that answers RECORD-AT-A-TIME; file" fl~name "is not held that way")
      otherwise self~refuse("FILE", "READ with OPTIONS("word"): AS/400 PL/I has no such option of READ (manual p. 11-12 to 11-14)")
    end
  end
  if s~keyE \== .nil & pos \== .nil then self~refuse("FLAVOUR", "READ with KEY and POSITION together: they are mutually exclusive in AS/400 PL/I (manual p. 11-12)")
  if s~keyE == .nil & ks \== .nil then self~refuse("FLAVOUR", "READ with KEYSEARCH and no KEY: KEYSEARCH is not allowed if KEY is not specified (manual p. 11-13)")
  return .array~of(pos, ks, nbr)

::method keySpec
  use arg fl
  sp = self~keySpecs[fl~title~upper]
  if sp == .nil then sp = self~keySpecs[fl~name]
  if sp == .nil then self~refuse("FILE", "file" fl~name "is used with a key, and the host has not said where the key lies in its records: e~keyed(name, start, length)")
  return sp

/* a key as text, as it lies in a record of the file */
::method keyBytes
  use arg fl, keyText
  if fl~hostMode = 1 & self~keySpecs[fl~title~upper] == .nil & self~keySpecs[fl~name] == .nil then return self~dialect~toRecord(keyText)
  return self~dialect~toRecord(keyText~left(self~keySpec(fl)[2]))

/* the index of the record with a key, 0 when there is none */
::method findKey
  use arg fl, keyText
  if fl~regional > 1 then return self~regionFind(fl, keyText)
  if fl~regional = 1 then do
    n = self~regionNumber(fl, keyText)
    if n < 0 then return 0
    if n < fl~records~items then return n + 1
    fl~keyFault = .array~of(56, "file" fl~name "has the regions 0 to" fl~records~items - 1 "and the key '"keyText"' names region" n)
    return 0
  end
  sp = self~keySpec(fl)
  want = self~keyBytes(fl, keyText)
  /* ENV(GENKEY): a key shorter than the keys of the file names a class of keys; */
  /* the first record whose key begins with it is the one                         */
  if fl~env \== .nil then if fl~env~upper~space~wordPos("GENKEY") > 0 then if keyText~length < sp[2] & keyText~length > 0 then do
    lead = self~dialect~toRecord(keyText)
    i = 0
    do r over fl~records
      i = i + 1
      if r~substr(sp[1], lead~length) == lead then return i
    end
    return 0
  end
  i = 0
  do r over fl~records
    i = i + 1
    if r~substr(sp[1], sp[2]) == want then return i
  end
  return 0

/* the region that a key names: its last eight characters, a number; blanks in front */
/* count as zeros and the first blank after a digit ends it. -1, with the reason in   */
/* keyFault, when there is no number                                                  */
::method regionNumber
  use arg fl, keyText
  n = keyText
  if n~length > 8 then n = n~right(8)
  n = n~word(1)
  if n == "" then n = 0
  if n~verify("0123456789") = 0 then return n~trunc
  fl~keyFault = .array~of(54, "the key '"keyText"' of file" fl~name "is not the number of a region")
  return -1

/* a dummy record: its first byte is all ones; what follows is chance in the real data set */
::method dummyRecord
  use arg fl, like
  n = fl~recLen
  if n = 0 then n = like~length
  return "FF"x || "00"x~copies(max(0, n - 1))

/* records of characters that are kept in the code of this machine: the first byte of a */
/* dummy record, read into a character, must be the character whose bits are all ones   */
::method dummyAsRead
  use arg rec, st
  if rec~left(1) \== "FF"x then return rec
  lv = .array~new
  self~leaves(st, lv)
  if lv~items = 0 then return rec
  if lv[1]~t~kind \== "CHAR" & lv[1]~t~kind \== "PIC" then return rec
  return self~dialect~toRecord(self~dialect~fromStorage("FF"x)) || rec~substr(2)

/* a record into its region. SEQUENTIAL OUTPUT goes upwards and fills the regions it */
/* passes over with dummy records; DIRECT OUTPUT and UPDATE replace what is there    */
::method writeRegion
  use arg fl, rec, keyText
  if keyText == .nil then self~raiseError(1009, "WRITE without KEYFROM on file" fl~name", which is REGIONAL(1): the region must be given")
  n = self~regionNumber(fl, keyText)
  if n > 16777215 then do
    fl~keyFault = .array~of(54, "the key '"keyText"' of file" fl~name "is larger than 16777215, the last region there can be")
    n = -1
  end
  have = fl~records~items
  if n >= 0 then do
    if fl~mode == "UPDATE" then do
      if n >= have then fl~keyFault = .array~of(56, "file" fl~name "has the regions 0 to" have - 1 "and the key '"keyText"' names region" n)
    end
    else if fl~attrs~wordPos("DIRECT") = 0 then do
      if n = have - 1 then fl~keyFault = .array~of(52, "region" n "of file" fl~name "has just been written")
      else if n < have then fl~keyFault = .array~of(53, "region" n "of file" fl~name "comes after region" have - 1": a SEQUENTIAL file is written in the order of its regions")
    end
  end
  if fl~keyFault \== .nil then do
    self~keyCond(fl, 0, "", keyText)
    return
  end
  if n > have + 2000000 then self~refuse("FILE", "region" n "of file" fl~name "would need more than 2000000 dummy records before it")
  do max(0, n - have)
    fl~records~append(self~dummyRecord(fl, rec))
  end
  fl~records[n + 1] = rec

::method keyCond
  use arg fl, oncode, what, keyText
  if fl~keyFault \== .nil then do
    oncode = fl~keyFault[1]
    what = fl~keyFault[2]
    fl~keyFault = .nil
  end
  extra = .directory~new
  extra~onfile = fl~name
  extra~onkey = keyText
  self~raiseCond("KEY:"fl~name, oncode, what, extra)

::method xREAD
  use arg s, f
  if s~event \== .nil then return self~startEvent(s, f)
  fl = self~recordFile(s, f, "INPUT")
  if fl == .nil then return .nil
  if fl~mode == "OUTPUT" then self~raiseError(1009, "READ on file" fl~name", which is open for OUTPUT")
  if s~setRef == .nil & s~into == .nil then do
    /* READ FILE(f); passes over one record, IGNORE(n) over n */
    n = 1
    if s~ignore \== .nil then n = self~intOf(self~scalar(self~ev(s~ignore, f)))
    if fl~hostMode = 1 then do
      do n while n > 0
        if self~fileHost~readNext(fl~name, s~options) == .nil then do
          self~endfile(fl~name)
          return .nil
        end
      end
      return .nil
    end
    if n < 1 then return .nil
    fl~readBuf = .nil
    if fl~regional > 1 then do n
      p = self~regionNext(fl, fl~next)
      if p = 0 then do
        fl~next = fl~records~items + 1
        self~endfile(fl~name)
        return .nil
      end
      fl~next = p + 1
      fl~current = p
    end
    if fl~regional > 1 then return .nil
    left = fl~records~items - fl~next + 1
    if left < n then do
      fl~next = fl~records~items + 1
      self~endfile(fl~name)
      return .nil
    end
    fl~next = fl~next + n
    fl~current = fl~next - 1
    return .nil
  end
  if fl~db \== .nil then do
    rec = self~dbRead(s, f, fl)
    if rec == .nil then return .nil
  end
  else if s~keyE \== .nil then do
    keyText = self~toChar(self~scalar(self~ev(s~keyE, f)))
    rec = .nil
    if fl~hostMode = 1 then rec = self~fileHost~readKey(fl~name, self~keyBytes(fl, keyText), s~options)
    else do
      idx = self~findKey(fl, keyText)
      if idx > 0 then do
        rec = fl~records[idx]
        fl~current = idx
        fl~next = idx + 1
      end
    end
    if rec == .nil then do
      self~keyCond(fl, 51, "no record of file" fl~name "has the key '"keyText"'", keyText)
      return .nil
    end
  end
  else do
    if fl~hostMode = 1 then do
      rec = self~fileHost~readNext(fl~name, s~options)
      /* the next record has another key (POSITION(NXTEQL), manual p. 7-18) */
      if rec \== .nil then if rec == "KEY" then do
        self~keyCond(fl, 51, "the next record of file" fl~name "has not the key that was asked for", "")
        return .nil
      end
    end
    else do
      rec = .nil
      p = fl~next
      if fl~regional > 1 then p = self~regionNext(fl, p)
      if p >= 1 & p <= fl~records~items then do
        rec = fl~records[p]
        fl~current = p
        fl~next = p + 1
      end
    end
    if rec == .nil then do
      self~endfile(fl~name)
      return .nil
    end
  end
  rec = self~regionData(fl, rec)
  if s~setRef \== .nil then do
    /* locate mode: the pointer is set to the record where it lies */
    buf = .PlVar~new(.PlType~char(rec~length), "the record of" fl~name)
    buf~recBytes = rec
    buf~v = ""
    fl~readBuf = buf
    self~store(self~resolveRef(s~setRef, f), .PlVal~new(buf, .PlType~other("PTR")))
    if s~keyTo \== .nil then self~refuse("UNSUPPORTED", "READ with SET and KEYTO together is not supported")
    return .nil
  end
  st = self~resolveRef(s~into, f)
  self~recordVariable(st, "INTO", fl)
  self~notConstant(st, "READ cannot store into it")
  if fl~regional = 1 then rec = self~dummyAsRead(rec, st)
  fl~readBuf = .nil
  if self~bitVarying(st) then do
    bits = rec~c2x~x2b
    if fl~scalarVar = 1 then do
      n = self~binValue(rec~left(2, "00"x))
      bits = bits~substr(17)
      if n >= 0 & n <= bits~length then bits = bits~left(n)
    end
    if bits~length > st~t~len then do
      extra = .directory~new
      extra~onfile = fl~name
      /* seven bits more than the string holds are only the filling of the last byte */
      if fl~scalarVar = 1 | bits~length > (st~t~len + 7) % 8 * 8 then,
        self~raiseCond("RECORD:"fl~name, 21, "a record of" rec~length "bytes is read into" st~name", which holds" st~t~len "bits", extra)
      bits = bits~left(st~t~len)
    end
    self~store(st, .PlVal~new(bits, .PlType~bit(bits~length)))
    self~keyToOf(s, f, fl, rec)
    return .nil
  end
  if self~sharesByte(st) then self~refuse("RECORD", st~name "shares a byte with its neighbours and cannot be a record: an unaligned bit string is no record variable (LR, INTO option). Read the whole structure, or declare it ALIGNED")
  need = self~sizeOf(st)
  if self~scalarVarying(fl, st) then if st~t~varKind == "Z" then do
    /* the record brings its own end mark; one that has none is taken to its end */
    if rec~length < need then rec = rec || "00"x~copies(need - rec~length)
  end
  else do
    if fl~scalarVar = 0 then do
      /* the record is the string: its length is the length of the record */
      need = need - st~t~extraBytes
      if rec~length > need then do
        extra = .directory~new
        extra~onfile = fl~name
        self~raiseCond("RECORD:"fl~name, 21, "a record of" rec~length "bytes is read into" st~name", which holds" need, extra)
      end
      n = min(rec~length, need)
      rec = self~binBytes(n, st~t~extraBytes) || rec~left(n)
    end
    rec = rec || "00"x~copies(max(0, self~sizeOf(st) - rec~length))
    if self~sharesByte(st) then self~refuse("RECORD", st~name "shares a byte with its neighbours and cannot be a record: an unaligned bit string is no record variable (LR, INTO option). Read the whole structure, or declare it ALIGNED")
  need = self~sizeOf(st)
  end
  if rec~length > need then do
    extra = .directory~new
    extra~onfile = fl~name
    self~raiseCond("RECORD:"fl~name, 21, "a record of" rec~length "bytes is read into" st~name", which holds" need, extra)
  end
  if rec~length < need & self~dialect~shortRecordRaises then do
    extra = .directory~new
    extra~onfile = fl~name
    self~raiseCond("RECORD:"fl~name, 22, "a record of" rec~length "bytes is read into" st~name", which holds" need": the rest of the variable would be undefined", extra)
  end
  if rec~length < need then do
    self~note("RECORD_SHORT", "a record of" rec~length "bytes is read into" st~name", which holds" need": it is filled up with blanks, as a fixed-length dataset would have held them")
    rec = rec || self~dialect~toRecord(" "~copies(need - rec~length))
  end
  self~deserialize(st, "00"x~copies(self~leadPad(st)) || rec, 1)
  self~flushStorage(st)
  self~keyToOf(s, f, fl, rec)
  return .nil

/* KEYTO of a READ */
::method keyToOf
  use arg s, f, fl, rec
  if s~keyTo == .nil then return
  if fl~db \== .nil then do
    self~dbKeyTo(s, f, fl, rec)
    return
  end
  if fl~regional = 1 then do
    /* eight digits, padded or cut on the left; a VARYING variable gets the digits that count (LR, KEYTO) */
    st = self~resolveRef(s~keyTo, f)
    region = fl~current - 1
    if fl~hostMode = 1 then do
      /* the host holds the records and alone knows which region it gave */
      if \self~fileHost~hasMethod("regionOf") then self~refuse("FILE", "READ with KEYTO on file" fl~name", which is REGIONAL(1) and held by the host: the host has no method regionOf(name) that says which region it has just read")
      region = self~fileHost~regionOf(fl~name)
      if \region~dataType("W") then self~refuse("FILE", "the host answered '"region"' for the region just read of file" fl~name", which is not a number")
      region = region~trunc
    end
    k = region~right(8, "0")
    if st~isA(.PlVar) then if st~t~kind == "CHAR" then do
      if st~t~varying = 1 then k = region
      else k = k~right(st~t~len)
    end
    self~store(st, .PlVal~new(k~string, .PlType~char(k~length)))
    return
  end
  if fl~regional > 1 then k = self~dialect~fromRecord(fl~records[fl~current]~left(fl~disk~keyLen))
  else do
    sp = self~keySpec(fl)
    k = self~dialect~fromRecord(rec~substr(sp[1], sp[2]))
  end
  self~store(self~resolveRef(s~keyTo, f), .PlVal~new(k, .PlType~char(k~length)))

::method xWRITE
  use arg s, f
  if s~event \== .nil then return self~startEvent(s, f)
  fl = self~recordFile(s, f, "OUTPUT")
  if fl == .nil then return .nil
  if fl~mode == "INPUT" then self~raiseError(1009, "WRITE on file" fl~name", which is open for INPUT")
  if fl~db \== .nil then do
    self~dbWrite(s, f, fl)
    return .nil
  end
  self~flushLocate(fl)
  rec = self~outRecord(fl, self~resolveRef(s~into, f))
  keyText = .nil
  if s~keyE \== .nil then keyText = self~toChar(self~scalar(self~ev(s~keyE, f)))
  self~writeRecord(fl, rec, keyText, s~options)
  return .nil

/* LOCATE variable FILE(f): storage for the record is made and the pointer   */
/* set; the record goes to the file at the next LOCATE or WRITE on the file, */
/* or when the file is closed.                                               */
::method xLOCATE
  use arg s, f
  fl = self~recordFile(s, f, "OUTPUT")
  if fl == .nil then return .nil
  if fl~mode \== "OUTPUT" then self~raiseError(1009, "LOCATE on file" fl~name", which is not open for OUTPUT")
  self~flushLocate(fl)
  name = s~into~parts[1]~name
  thing = self~lookup(f, name)
  if thing == .nil then self~refuse("LOCATE", name "is not declared")
  if \thing~isA(.PlBased) then self~refuse("LOCATE", name "is not BASED: LOCATE builds the record in based storage")
  d = thing~decl
  st = self~alloc(d, thing~frame)
  st~origin = d
  if self~scalarVarying(fl, st) & fl~scalarVar = 0 then,
    self~refuse("LOCATE", name "is a VARYING string: LOCATE of one needs ENVIRONMENT(SCALARVARYING) on file" fl~name)
  pn = s~setRef
  pf = f
  if pn == .nil then do
    pn = d~basedRef
    pf = thing~frame
  end
  if pn == .nil then self~refuse("LOCATE", name "is BASED with no pointer named; write LOCATE" name "FILE(...) SET(pointer)")
  self~store(self~resolveRef(pn, pf), .PlVal~new(st, .PlType~other("PTR")))
  keyText = .nil
  if s~keyE \== .nil then keyText = self~toChar(self~scalar(self~ev(s~keyE, f)))
  fl~pending = .array~of(st, keyText)
  return .nil

/* write the record of the last LOCATE, if one waits */
::method flushLocate
  use arg fl
  pd = fl~pending
  if pd == .nil then return
  fl~pending = .nil
  self~writeRecord(fl, self~fitRecord(fl, self~image(pd[1]), pd[1]~name), pd[2], .nil)

::method writeRecord
  use arg fl, rec, keyText, options
  if fl~hostMode = 1 then do
    kb = .nil
    if keyText \== .nil then kb = self~keyBytes(fl, keyText)
    if self~fileHost~write(fl~name, rec, kb, options) \== .true then,
      self~keyCond(fl, 52, "file" fl~name "did not take the record" || (keyText == .nil)~?("", " with the key '"keyText"': the key is there already"), keyText)
    return .nil
  end
  if fl~regional > 1 then do
    self~regionWrite(fl, rec, keyText)
    return .nil
  end
  if fl~regional = 1 then do
    self~writeRegion(fl, rec, keyText)
    return .nil
  end
  if keyText == .nil & fl~mode \== "UPDATE" then do
    fl~records~append(rec)
    if fl~title~upper == "SYSPRINT" then self~printRecord(fl, rec)
    return .nil
  end
  if keyText == .nil then do
    if self~keySpecs[fl~title~upper] == .nil & self~keySpecs[fl~name] == .nil then,
      self~refuse("FILE", "WRITE on file" fl~name", which is open for SEQUENTIAL UPDATE and has no keys: a consecutive data set cannot be added to that way (LR, WRITE statement). REWRITE changes the record read last")
  end
  sp = self~keySpec(fl)
  rk = rec~substr(sp[1], sp[2])
  shown = self~dialect~fromRecord(rk)
  if keyText \== .nil then if self~keyBytes(fl, keyText) \== rk then,
    self~note("KEY_MISMATCH", "KEYFROM is '"keyText"' and the key field of the record holds '"shown"': the record is filed under what its key field holds")
  before = 0
  i = 0
  do r over fl~records
    i = i + 1
    k = r~substr(sp[1], sp[2])
    if k == rk then do
      self~keyCond(fl, 52, "file" fl~name "has a record with the key '"shown"' already", shown)
      return .nil
    end
    if self~dialect~collate(self~dialect~fromRecord(k)) << self~dialect~collate(shown) then before = i
  end
  if before = 0 then fl~records~insert(rec, .nil)
  else fl~records~insert(rec, before)
  if before < fl~next - 1 then fl~next = fl~next + 1
  return .nil

/* the record a REWRITE or DELETE means: by key, or the one read last */
::method target
  use arg s, f, fl
  if s~keyE \== .nil then do
    keyText = self~toChar(self~scalar(self~ev(s~keyE, f)))
    idx = self~findKey(fl, keyText)
    if idx = 0 then self~keyCond(fl, 51, "no record of file" fl~name "has the key '"keyText"'", keyText)
    return idx
  end
  if fl~current = 0 then self~raiseError(1007, s~kind "on file" fl~name "without KEY, and no record was read before it")
  return fl~current

::method xREWRITE
  use arg s, f
  if s~event \== .nil then return self~startEvent(s, f)
  fl = self~recordFile(s, f, "UPDATE")
  if fl == .nil then return .nil
  if fl~mode \== "UPDATE" then self~raiseError(1009, "REWRITE on file" fl~name", which is open for" fl~mode "and not for UPDATE")
  if fl~db \== .nil then do
    self~dbRewrite(s, f, fl)
    return .nil
  end
  if s~into == .nil then do
    /* no FROM: the record goes back as READ ... SET left it in storage; after READ ... INTO nothing changes */
    if fl~hostMode = 1 then self~refuse("FILE", "REWRITE without FROM on a file the host holds is not supported")
    idx = self~target(s, f, fl)
    if idx > 0 & fl~readBuf \== .nil then self~regionPut(fl, idx, self~fitRecord(fl, fl~readBuf~recBytes, "the storage of READ SET"))
    return .nil
  end
  rec = self~outRecord(fl, self~resolveRef(s~into, f))
  if fl~hostMode = 1 then do
    keyText = .nil
    kb = .nil
    if s~keyE \== .nil then do
      keyText = self~toChar(self~scalar(self~ev(s~keyE, f)))
      kb = self~keyBytes(fl, keyText)
    end
    if self~fileHost~rewrite(fl~name, rec, kb, s~options) \== .true then self~keyCond(fl, 51, "file" fl~name "has no such record to rewrite", keyText)
    return .nil
  end
  idx = self~target(s, f, fl)
  if idx > 0 then self~regionPut(fl, idx, rec)
  return .nil

::method xDELETE
  use arg s, f
  if s~event \== .nil then return self~startEvent(s, f)
  fl = self~recordFile(s, f, "UPDATE")
  if fl == .nil then return .nil
  if fl~mode \== "UPDATE" then self~raiseError(1009, "DELETE on file" fl~name", which is open for" fl~mode "and not for UPDATE")
  if fl~hostMode = 1 then do
    keyText = .nil
    kb = .nil
    if s~keyE \== .nil then do
      keyText = self~toChar(self~scalar(self~ev(s~keyE, f)))
      kb = self~keyBytes(fl, keyText)
    end
    if self~fileHost~delete(fl~name, kb, s~options) \== .true then self~keyCond(fl, 51, "file" fl~name "has no such record to delete", keyText)
    return .nil
  end
  if fl~db \== .nil then do
    self~dbDelete(s, f, fl)
    return .nil
  end
  if fl~regional > 1 & s~keyE == .nil then self~refuse("FILE", "DELETE without KEY on file" fl~name", which is REGIONAL("fl~regional"): a SEQUENTIAL file of this kind takes READ and REWRITE only (PL/I (F) Programmer's Guide)")
  idx = self~target(s, f, fl)
  if idx > 0 & fl~regional > 1 then do
    fl~records[idx] = self~regionDummy(fl)
    return .nil
  end
  if idx > 0 & fl~regional = 1 then do
    /* the region stays; what it holds becomes a dummy record */
    fl~records[idx] = self~dummyRecord(fl, fl~records[idx])
    return .nil
  end
  if idx > 0 then do
    fl~records~delete(idx)
    if idx < fl~next then fl~next = fl~next - 1
    fl~current = 0
  end
  return .nil

/* ------------------------------------------- records as bytes of storage */
/* The padding in front of the first value of a structure, when that value */
/* does not start on the structure's own start. It lies before the         */
/* structure and is no part of its size, its bytes or its records.         */
::method leadPad
  use arg st
  if st~isA(.PlVar) then return 0
  vars = .array~new
  self~leaves(st, vars)
  if vars~items = 0 then return 0
  return vars[1]~pad

::method sizeOf
  use arg st
  return self~recordSize(st) - self~leadPad(st) + self~partBytes(st)

/* Bit strings at the ends of st that share a byte with neighbours outside it: what the */
/* bytes touched by st are more, or less, than those of the runs that begin in it.       */
::method partBytes
  use arg st
  vars = .array~new
  self~leaves(st, vars)
  if vars~items = 0 then return 0
  more = 0
  a = vars[1]
  if a~bitRun \== .nil then do
    /* the run begins before st: count from its own byte to the end of the run */
    if a~bitRun[1] \== a then more = more + a~runSize - a~bitPos % 8
  end
  z = vars[vars~items]
  if z~bitRun \== .nil then if z~bitRun~lastItem \== z then more = more - (z~runSize - (z~bitPos + z~t~len + 7) % 8)
  return more

/* does st begin or end inside a byte that it shares with a variable outside it? */
::method sharesByte
  use arg st
  vars = .array~new
  self~leaves(st, vars)
  if vars~items = 0 then return .false
  a = vars[1]
  z = vars[vars~items]
  if a~bitRun \== .nil then if a~bitRun[1] \== a then return .true
  if z~bitRun \== .nil then if z~bitRun~lastItem \== z then return .true
  return .false

/* the bytes of st as they go into a record */
::method image
  use arg st
  if self~sharesByte(st) then self~refuse("RECORD", st~name "shares a byte with its neighbours and cannot be a record: an unaligned bit string is no record variable (LR, INTO option). Write or read the whole structure, or declare it ALIGNED")
  return self~serialize(st)~substr(self~leadPad(st) + 1)

::method recordSize
  use arg st
  if st~isA(.PlStruct) then if st~isUnion then return st~cell~pad + st~cell~t~len
  if st~isA(.PlArray) then do
    n = 0
    do c over st~cells
      if c~isA(.PlVar) then n = n + c~pad
      n = n + self~recordSize(c)
    end
    return n
  end
  if st~isA(.PlStruct) then do
    n = 0
    do k over st~names
      c = st~kids[k]
      if c~isA(.PlVar) then n = n + c~pad
      n = n + self~recordSize(c)
    end
    return n
  end
  t = st~t
  select
    when t~kind == "RAW" then return t~len
    when t~kind == "CHAR" then return t~len + t~extraBytes
    when t~kind == "PIC" then return t~len
    when t~kind == "FIXED" & t~base == "DEC" then return t~p % 2 + 1
    when t~kind == "FIXED" then return self~dialect~fixedBinBits(t~p - (t~unsigned == 1)) / 8
    when t~kind == "FLOAT" then do
      n = self~dialect~floatBytes(t)
      if n = 0 then self~refuse("RECORD_LAYOUT", st~name "is" t~text": extended floating point has no byte model")
      return n
    end
    when t~kind == "PTR" then return self~dialect~pointerBytes
    when t~kind == "OFFSET" then return 4
    /* the real part, and behind it the imaginary part, each as a variable of its type would be */
    when t~kind == "CPLX" then return 2 * self~recordSize(self~complexPart(st))
    when t~kind == "BIT" & st~bitRun \== .nil then do
      if st~bitRun[1] == st then return st~runSize
      return 0
    end
    otherwise self~refuse("RECORD_LAYOUT", st~name "is" t~text": its bytes in a record are not modelled (CHARACTER, PICTURE, FIXED DECIMAL, FIXED BINARY, FLOAT, COMPLEX, POINTER and BIT of fixed length are)")
  end

::method serialize
  use arg st
  if st~isA(.PlStruct) then if st~isUnion then return "00"x~copies(st~cell~pad) || self~serialize(st~cell)
  if st~isA(.PlVar) then if st~t~kind == "RAW" then do
    got = self~cellBytes(st)
    if got[2]~pos("0") > 0 then self~note("UNION_BYTES_UNSET", "a UNION is written out and" got[2]~countStr("0") "of its" got[2]~length "bytes were never given a value: they are zero here, and whatever lay in storage on the real machine")
    return got[1]
  end
  if st~isA(.PlArray) then do
    out = ""
    do c over st~cells
      if c~isA(.PlVar) then out = out || "00"x~copies(c~pad)
      out = out || self~serialize(c)
    end
    return out
  end
  if st~isA(.PlStruct) then do
    out = ""
    do k over st~names
      c = st~kids[k]
      if c~isA(.PlVar) then out = out || "00"x~copies(c~pad)
      out = out || self~serialize(c)
    end
    return out
  end
  n = self~recordSize(st)
  if st~t~kind == "BIT" then do
    if n = 0 then return ""
    do m over st~bitRun
      val = self~load(m)
    end
    return self~runImage(st)[1]
  end
  /* a record or a storage image takes the bytes as they are, good or bad */
  if st~bad \== .nil then return self~badBytes(st)
  val = self~load(st)
  t = st~t
  v = val~v
  /* what it was filled from, as long as nothing has been assigned: the sign F of a packed number, the characters of a */
  /* picture, a floating-point number as it was, and what lies behind the end of a VARYING string                      */
  if st~asIs \== .nil then if st~asIs[2] = v~identityHash then do
    if t~kind == "CHAR" then return self~binBytes(v~length, t~extraBytes) || self~encode(v || st~asIs[1])
    if t~kind == "PIC" then return self~encode(st~asIs[1])
    return st~asIs[1]
  end
  select
    when t~kind == "CHAR" then do
      if t~varKind == "Z" then return self~encode(v) || "00"x~copies(t~len + 1 - v~length)
      if t~varying = 1 then return self~binBytes(v~length, t~extraBytes) || self~encode(v~left(t~len))
      if st~recAs \== .nil then if \self~storageView then if st~recAs[1] == v then return st~recAs[2]
      return self~encode(v)
    end
    when t~kind == "PIC" then return self~encode(self~toChar(val))
    when t~kind == "FLOAT" then return self~floatBytesOf(v, n)
    when t~kind == "CPLX" then do
      part = self~complexPart(st)
      out = ""
      do w over v~makeArray(" ")
        part~v = w
        out = out || self~serialize(part)
      end
      return out
    end
    when t~kind == "OFFSET" then self~refuse("RECORD_LAYOUT", st~name "is an OFFSET: its bytes are not modelled, only its size")
    when t~kind == "PTR" then do
      if \self~storageView & \self~quietImage then self~note("POINTER_IN_RECORD", st~name "is a POINTER and goes into a record. An address means something only to the run that made it: a program that reads it back later has bytes, not a pointer")
      return self~binBytes(self~addressOf(v), n)
    end
    when t~base == "DEC" then do
      digs = (v~abs * 10 ** t~q)~trunc~right(2 * n - 1, "0")
      return (digs || (v < 0)~?("D", "C"))~x2c
    end
    otherwise return self~binBytes((v * 2 ** t~q)~trunc, n)
  end

/* --------------------------------------------- floating point as bytes */
/* Two forms: the hexadecimal form of System/360 (sign, a power of 16 in   */
/* excess 64, 6 or 14 hexadecimal digits of fraction) and the binary form  */
/* of IEEE 754 (sign, exponent, 23 or 52 bits of fraction).                */
::method floatBytesOf
  use arg v, n
  numeric digits 60
  if self~dialect~floatForm == "HEX" then do
    if v = 0 then return "00"x~copies(n)
    neg = (v < 0)
    m = v~abs
    e = 0
    do while m >= 1
      m = m / 16
      e = e + 1
    end
    do while m < 1 / 16
      m = m * 16
      e = e - 1
    end
    digs = 2 * n - 2
    f = (m * 16 ** digs + 0.5)~trunc
    if f >= 16 ** digs then do
      f = f / 16
      e = e + 1
    end
    ch = 64 + e
    if ch > 127 then self~raiseCond("OVERFLOW", 300, "the floating-point value" v "is beyond what" n "bytes can hold")
    if ch < 0 then return "00"x~copies(n)
    sign = 0
    if neg then sign = 128
    if n = 16 then do
      /* extended: two long numbers. The second has the next 14 digits and a  */
      /* characteristic 14 less; digs was 30 for it, 28 are there             */
      f = (m * 16 ** 28 + 0.5)~trunc
      if f >= 16 ** 28 then do
        f = f / 16
        ch = ch + 1
        if ch > 127 then self~raiseCond("OVERFLOW", 300, "the floating-point value" v "is beyond what" n "bytes can hold")
      end
      hi = f % 16 ** 14
      lo = f // 16 ** 14
      lowCh = (ch - 14) // 128
      if lowCh < 0 then lowCh = lowCh + 128
      return (sign + ch)~d2c || hi~d2x(14)~x2c || (sign + lowCh)~d2c || lo~d2x(14)~x2c
    end
    return (sign + ch)~d2c || f~d2x(digs)~x2c
  end
  /* IEEE 754 */
  if n = 4 then do
    ebits = 8
    fbits = 23
  end
  else do
    ebits = 11
    fbits = 52
  end
  bias = 2 ** (ebits - 1) - 1
  if v = 0 then b = "00"x~copies(n)
  else do
    neg = (v < 0)
    m = v~abs
    e = 0
    do while m >= 2
      m = m / 2
      e = e + 1
    end
    do while m < 1
      m = m * 2
      e = e - 1
    end
    f = ((m - 1) * 2 ** fbits + 0.5)~trunc
    if f >= 2 ** fbits then do
      f = 0
      e = e + 1
    end
    if e + bias >= 2 ** ebits - 1 then self~raiseCond("OVERFLOW", 300, "the floating-point value" v "is beyond what" n "bytes can hold")
    if e + bias <= 0 then b = "00"x~copies(n)
    else do
      whole = neg * 2 ** (ebits + fbits) + (e + bias) * 2 ** fbits + f
      b = whole~d2x(2 * n)~x2c
    end
  end
  if self~dialect~byteOrder == "LITTLE" then return b~reverse
  return b

/* the value of floating-point bytes, or .nil when they are no number */
::method floatValueOf
  use arg raw
  numeric digits 60
  n = raw~length
  if self~dialect~floatForm == "HEX" then do
    ch = raw~left(1)~c2d
    neg = (ch >= 128)
    if neg then ch = ch - 128
    if n = 16 then do
      f = raw~substr(2, 7)~c2x~x2d * 16 ** 14 + raw~substr(10, 7)~c2x~x2d
      if f = 0 then return 0
      v = f / 16 ** 28 * 16 ** (ch - 64)
      if neg then v = -v
      return v
    end
    f = raw~substr(2)~c2x~x2d
    if f = 0 then return 0
    v = f / 16 ** (2 * n - 2) * 16 ** (ch - 64)
    if neg then v = -v
    return v
  end
  if self~dialect~byteOrder == "LITTLE" then raw = raw~reverse
  if n = 4 then do
    ebits = 8
    fbits = 23
  end
  else do
    ebits = 11
    fbits = 52
  end
  whole = raw~c2x~x2d
  neg = (whole >= 2 ** (ebits + fbits))
  if neg then whole = whole - 2 ** (ebits + fbits)
  ex = whole % 2 ** fbits
  f = whole // 2 ** fbits
  if ex = 2 ** ebits - 1 then return .nil
  bias = 2 ** (ebits - 1) - 1
  if ex = 0 then v = f / 2 ** fbits * 2 ** (1 - bias)
  else v = (1 + f / 2 ** fbits) * 2 ** (ex - bias)
  if neg then v = -v
  return v

/* ------------------------------------------------------------ the sort */
/* CALL PLISRTA(sort, record, storage, code): the records of SORTIN come  */
/* out in SORTOUT in the order of the SORT FIELDS=(place, length, form,   */
/* A or D, ...) statement. PLISRTB takes the records from a function      */
/* (E15: it returns a record and calls PLIRETC(12), and PLIRETC(8) when   */
/* there are no more); PLISRTC gives each sorted record to a procedure    */
/* (E35); PLISRTD does both. Forms: CH, BI, ZD, PD, FI. Records with the  */
/* same fields keep their order.                                          */
::method sortCall
  use arg name, argNodes, f
  kind = name~substr(7)
  need = 4 + (kind \== "A") + (kind == "D")
  if argNodes == .nil then argNodes = .array~new
  if argNodes~items < need then self~refuse("ARGUMENTS", "CALL" name "needs" need "arguments: the SORT statement, the RECORD statement, the storage, the return code" || (kind == "A")~?("", ", and the procedures"))
  stmt = self~toChar(self~scalar(self~ev(argNodes[1], f)))~upper~space(0)
  parse var stmt "FIELDS=(" spec ")"
  if spec == "" then self~refuse("SORT", name": the first argument has no FIELDS=(...): '"stmt"'")
  parts = spec~makeArray(",")
  if parts~items // 4 \= 0 then self~refuse("SORT", name": FIELDS=("spec") is not groups of four: place, length, form, A or D")
  fields = .array~new
  do i = 1 to parts~items by 4
    if \parts[i]~dataType("W") | \parts[i + 1]~dataType("W") then self~refuse("SORT", name": place and length in FIELDS=("spec") are not whole numbers")
    if "CH BI ZD PD FI"~wordPos(parts[i + 2]) = 0 then self~refuse("SORT", name": the form" parts[i + 2] "is not modelled; CH, BI, ZD, PD and FI are")
    if "A D"~wordPos(parts[i + 3]) = 0 then self~refuse("SORT", name": the order" parts[i + 3] "is neither A nor D")
    fields~append(.array~of(parts[i], parts[i + 1], parts[i + 2], parts[i + 3]))
  end
  recs = .array~new
  if kind == "A" | kind == "C" then do
    ds = self~written["SORTIN"]
    if ds == .nil then ds = self~datasets["SORTIN"]
    if ds == .nil then do
      self~note("SORT_NO_INPUT", name": the host gave the interpreter no dataset SORTIN; the return code is 16")
      self~store(self~resolveRef(argNodes[4], f), .PlVal~new(16, .PlType~fixed("BIN", 31, 0)))
      return
    end
    if ds~isA(.String) then ds = ds~makeArray("0A"x)
    do r over ds
      recs~append(r)
    end
  end
  else do
    e15 = self~entryArg(argNodes[5], f, name)
    do forever
      self~retcode = 0
      got = self~callFunction(e15, .array~new, f)
      if self~retcode = 8 then leave
      if self~retcode \= 12 then self~refuse("SORT", name": the input procedure" e15~name "came back with PLIRETC("self~retcode"); 12 gives a record, 8 says there are no more")
      recs~append(self~dialect~toRecord(self~toChar(self~scalar(got))))
      if recs~items > 1000000 then self~refuse("SORT", name": the input procedure" e15~name "gave a million records and no PLIRETC(8)")
    end
  end
  keyed = .array~new
  n = 0
  do r over recs
    n = n + 1
    k = .array~new
    do fd over fields
      if fd[1] + fd[2] - 1 > r~length then self~refuse("SORT", name": record" n "has" r~length "bytes and the field at" fd[1] "of length" fd[2] "lies beyond it")
      k~append(self~sortKey(r~substr(fd[1], fd[2]), fd[3], name, n))
    end
    keyed~append(.array~of(k, r))
  end
  keyed = keyed~stableSortWith(.PlSortOrder~new(fields))
  if kind == "A" | kind == "B" then do
    out = .array~new
    do kr over keyed
      out~append(kr[2])
    end
    self~written["SORTOUT"] = out
  end
  else do
    e35 = self~entryArg(argNodes[need], f, name)
    do kr over keyed
      lit = .directory~new
      lit~kind = "STR"
      lit~val = self~dialect~fromRecord(kr[2])
      lit~line = f~line
      self~retcode = 0
      self~invoke(e35, .array~of(lit), f)
      if self~retcode = 8 then leave
    end
  end
  self~retcode = 0
  self~store(self~resolveRef(argNodes[4], f), .PlVal~new(0, .PlType~fixed("BIN", 31, 0)))

::method entryArg
  use arg node, f, name
  /* the name of a procedure here is the procedure, not a call of it */
  if node~kind == "REF" then if node~ptr == .nil & node~parts~items = 1 then if node~parts[1]~args == .nil then do
    thing = self~lookup(f, node~parts[1]~name)
    if thing \== .nil then if thing~isA(.PlEntry) then return thing
  end
  v = self~ev(node, f)
  if v~isA(.PlVal) then v = v~v
  if \v~isA(.PlEntry) then self~refuse("ARGUMENTS", name": an argument that must be a procedure is not one")
  return v

/* what a field is compared by: a text that sorts right, or a number */
::method sortKey
  use arg raw, form, name, n
  select
    when form == "CH" then return self~dialect~collate(self~dialect~fromRecord(raw))
    when form == "BI" then do
      if self~dialect~collate("A") \== "A" & \self~dialect~ebcdicRecords then if raw~verify(xrange(" ", "~")) = 0 then,
        self~note("SORT_BI_TEXT", name": the field of the form BI holds characters, and the records are not EBCDIC here: letters, digits and blanks sort by their ASCII codes. CH sorts them as the mainframe does, and so does the option --ebcdic")
      return raw~c2x
    end
    when form == "FI" then return self~binValue(raw)
    when form == "PD" then do
      hex = raw~c2x
      digits = hex~left(hex~length - 1)
      if digits~verify("0123456789") > 0 | "ABCDEF"~pos(hex~right(1)) = 0 then self~refuse("SORT", name": record" n "has X'"hex"' where a packed decimal field (PD) is said to be")
      if "BD"~pos(hex~right(1)) > 0 then return -digits
      return digits~abs
    end
    otherwise
      /* ZD: a digit a byte; the last byte has the sign in its zone. Text files have plain digits. */
      digits = ""
      neg = .false
      do i = 1 to raw~length
        b = raw~substr(i, 1)
        if b~datatype("W") then digits = digits || b
        else do
          hx = b~c2x
          if hx~right(1)~verify("0123456789") > 0 then self~refuse("SORT", name": record" n "has X'"raw~c2x"' where a zoned decimal field (ZD) is said to be")
          digits = digits || hx~right(1)
          if i = raw~length then if "BD"~pos(hx~left(1)) > 0 then neg = .true
        end
      end
      if neg then return -digits
      return digits~abs
  end

::method binBytes
  use arg n, bytes
  b = n~d2c(bytes)
  if self~dialect~byteOrder == "LITTLE" then return b~reverse
  return b

::method complexPart
  use arg st
  return .PlVar~new(st~t~partType, st~name)

/* the bytes that are no value of their variable, in the code of the record or of storage */
::method badBytes
  use arg st
  if st~t~kind == "PIC" then return self~encode(st~bad~x2c)
  return st~bad~x2c

::method deserialize
  use arg st, rec, pos
  if st~isA(.PlStruct) then if st~isUnion then return self~deserialize(st~cell, rec, pos + st~cell~pad)
  if st~isA(.PlVar) then if st~t~kind == "RAW" then do
    st~v = rec~substr(pos, st~t~len)
    st~part = .nil
    return pos + st~t~len
  end
  if st~isA(.PlArray) then do
    do c over st~cells
      if c~isA(.PlVar) then pos = pos + c~pad
      pos = self~deserialize(c, rec, pos)
    end
    return pos
  end
  if st~isA(.PlStruct) then do
    do k over st~names
      c = st~kids[k]
      if c~isA(.PlVar) then pos = pos + c~pad
      pos = self~deserialize(c, rec, pos)
    end
    return pos
  end
  n = self~recordSize(st)
  raw = rec~substr(pos, n)
  t = st~t
  if t~kind == "BIT" then do
    if st~bitRun[1] == st then self~runFill(st, raw, "1"~copies(n))
    return pos + n
  end
  st~bad = .nil
  st~asIs = .nil
  select
    when t~kind == "CHAR" then do
      if t~varKind == "Z" then do
        l = raw~pos("00"x) - 1
        if l < 0 then st~bad = raw~c2x
        else st~v = self~decode(raw~left(l))
      end
      else if t~varying = 1 then do
        l = self~binValue(raw~left(t~extraBytes))
        if l < 0 | l > t~len then st~bad = raw~c2x
        else do
          st~v = self~decode(raw~substr(t~extraBytes + 1, l))
          if l < t~len then do
            rest = self~decode(raw~substr(t~extraBytes + l + 1))
            if rest \= "" then st~asIs = .array~of(rest, st~v~identityHash)
          end
        end
      end
      else do
        st~v = self~decode(raw)
        st~recAs = .nil
        if self~twoCodes & \self~storageView then do
          st~recAs = .array~of(st~v, raw, "1"~copies(n))
          self~pairSeen = .true
          self~recordRead = .true
        end
      end
    end
    when t~kind == "PIC" then do
      /* characters that do not fit the picture are kept as characters, whatever code they came in */
      raw = self~decode(raw)
      hexRaw = raw~c2x
      if t~pic~numeric then do
        v = t~pic~value(raw)
        if v == .nil then st~bad = hexRaw
        else do
          st~v = v
          if t~pic~edit(v) \== raw then st~asIs = .array~of(raw, v~identityHash)
        end
      end
      else do
        if t~pic~fits(raw) then st~v = raw
        else st~bad = hexRaw
      end
    end
    when t~kind == "PTR" then do
      if raw~c2x == self~dialect~nullPointerHex then st~v = "NULL"
      else if raw == "00000000"x then st~v = "SYSNULL"
      else do
        tgt = self~targetAt(self~binValue(raw))
        if tgt == .nil then st~bad = raw~c2x
        else st~v = tgt
      end
    end
    when t~kind == "CPLX" then do
      part = self~complexPart(st)
      half = n / 2
      self~deserialize(part, raw, 1)
      re = part~v
      odd = (part~bad \== .nil) + (part~asIs \== .nil)
      wrong = (part~bad \== .nil)
      self~deserialize(part, raw, half + 1)
      if wrong | part~bad \== .nil then st~bad = raw~c2x
      else do
        st~v = re part~v
        if odd > 0 | part~asIs \== .nil then st~asIs = .array~of(raw, st~v~identityHash)
      end
    end
    when t~kind == "FLOAT" then do
      fv = self~floatValueOf(raw)
      if fv == .nil then st~bad = raw~c2x
      else do
        st~v = self~roundSig(fv, self~storeDigits(t))
        st~asIs = .array~of(raw, st~v~identityHash)
      end
    end
    when t~base == "DEC" then do
      hx = raw~c2x
      digs = hx~left(hx~length - 1)
      sign = hx~right(1)
      if digs~verify("0123456789") > 0 | "ABCDEF"~pos(sign) = 0 then st~bad = hx
      else do
        v = digs / (10 ** t~q)
        if sign == "D" | sign == "B" then v = -v
        st~v = v
        if "CD"~pos(sign) = 0 | (v = 0 & sign == "D") then st~asIs = .array~of(raw, v~identityHash)
      end
    end
    when t~unsigned == 1 then do
      numeric digits 40
      low = raw
      if self~dialect~byteOrder == "LITTLE" then low = raw~reverse
      st~v = low~c2x~x2d
    end
    otherwise st~v = self~binValue(raw) / (2 ** t~q)
  end
  return pos + n

/* characters as bytes: of a record, or of storage when a view is being made */
::method encode
  use arg text
  if self~storageView then return self~dialect~toStorage(text)
  return self~dialect~toRecord(text)
::method decode
  use arg bytes
  if self~storageView then return self~dialect~fromStorage(bytes)
  return self~dialect~fromRecord(bytes)

::method binValue
  use arg raw
  if self~dialect~byteOrder == "LITTLE" then raw = raw~reverse
  return raw~c2d(raw~length)

/* ---------------------------------------------------------- data lists */
/* every single variable inside a piece of storage, in order */
/* ------------------------------------------------ alignment in structures */
/* The mapping of the IBM compilers: the members are taken in pairs from the */
/* left. A unit has a length, an alignment and the place of its first byte   */
/* past a boundary of that alignment (its hang). The next member is put on   */
/* its own boundary and the unit before it is moved up to it, so that the    */
/* padding between them is the least that both alignments allow. That        */
/* padding is kept in the first single member of the one that follows.       */
/* Answers (length, alignment, hang), or .nil when a member has no bytes.    */
/* A UNION: every member is mapped as if it stood alone, and they all begin at the  */
/* same place. Its length is that of the longest, its boundary the strictest. Where  */
/* the manual would begin two members at different places (LR, Structure and union   */
/* mapping), which it advises against, the declaration is refused.                   */
::method mapUnion
  use arg st, d, unal, expl
  self~unionHold = self~unionHold + 1
  len = 0
  al = 8
  i = 0
  do nm over st~names
    i = i + 1
    m = st~kids[nm]
    kd = .nil
    if d \== .nil then if d~kids \== .nil then kd = d~kids[i]
    e = self~mapUnit(m, kd, unal, expl)
    if e == .nil then self~refuse("DECLARE", st~name "is a UNION: the bytes of its member" nm "are not modelled")
    if e[3] \= 0 & self~allocDepth > 0 then do
      /* an UNALIGNED further out may still change this: the outermost mapping decides */
      self~unionHold = self~unionHold - 1
      return .nil
    end
    if e[3] \= 0 then self~refuse("DECLARE", st~name "is a UNION whose member" nm "would begin" e[3] / 8 "bytes past the others, because its first part needs a lower boundary than a later one: the manual advises against such a union, and it is not modelled")
    self~settleBits(m, 0)
    len = max(len, self~recordSize(m))
    al = max(al, e[2])
  end
  cell = st~cell
  cell~t = .PlType~raw(len)
  cell~pad = 0
  cell~padBits = 0
  self~setCell(cell, "00"x~copies(len), "0"~copies(len))
  do nm over st~names
    m = st~kids[nm]
    if \self~layoutable(m) then self~refuse("DECLARE", st~name "is a UNION: the bytes of its member" nm "are not modelled")
    link = .array~of(cell, 0, m, "UNION")
    lv = .array~new
    self~leaves(m, lv)
    do v over lv
      v~overlay = link
      v~unionOf = st
      v~unionMember = m
      /* the INITIAL values, in the order of the members: a later one writes over an earlier one */
      if v~v \== .nil | v~part \== .nil then self~intoCell(cell, m, v)
    end
  end
  self~unionHold = self~unionHold - 1
  return .array~of(8 * len, al, 0)

/* One value of the member m goes into the bytes of the UNION: a bit string only as its own  */
/* bits, the storage of an inner UNION only as far as it has been given a value.             */
::method intoCell
  use arg cell, m, stored
  lv = .array~new
  self~leaves(m, lv)
  head = stored
  isBit = (stored~t~kind == "BIT")
  if isBit then head = stored~bitRun[1]
  at = 1
  do v over lv
    if v \== lv[1] then at = at + v~pad
    if v == head then leave
    at = at + self~recordSize(v)
  end
  got = self~cellBytes(cell)
  bytes = got[1]
  mask = got[2]
  if isBit then do
    if stored~t~len = 0 then return
    first = stored~bitPos % 8
    last = (stored~bitPos + stored~t~len - 1) % 8
    n = last - first + 1
    at = at + first
    if stored~v == .nil then mask = mask~overlay("0"~copies(n), at)
    else do
      bits = bytes~substr(at, n)~c2x~x2b~overlay(stored~v, stored~bitPos - 8 * first + 1)
      bytes = bytes~overlay(bits~b2x~x2c, at)
      mask = mask~overlay("1"~copies(n), at)
    end
    self~setCell(cell, bytes, mask)
    return
  end
  n = self~recordSize(stored)
  one = self~rawBytes(stored)
  if stored~t~kind == "RAW" then do q = 1 to n
    if one[2]~subchar(q) == "1" then do
      bytes = bytes~overlay(one[1]~subchar(q), at + q - 1)
      mask = mask~overlay("1", at + q - 1)
    end
  end
  else if n > 0 then do
    bytes = bytes~overlay(one[1], at)
    mask = mask~overlay(one[2], at)
  end
  self~setCell(cell, bytes, mask)

::method setCell
  use arg cell, bytes, mask
  cell~v = .nil
  cell~part = .nil
  if mask~pos("0") = 0 then cell~v = bytes
  else if mask~pos("1") > 0 then do
    cell~part = .array~of(bytes, mask)
    self~partSeen = .true
  end

/* (bytes, mask) of the storage of a UNION */
::method cellBytes
  use arg cell
  if cell~v \== .nil then return .array~of(cell~v, "1"~copies(cell~v~length))
  if cell~part \== .nil then return cell~part
  return .array~of("00"x~copies(cell~t~len), "0"~copies(cell~t~len))

/* A single value in a UNION is read: the member it is in takes its values from the */
/* bytes of the union, which a store into another member may have changed.          */
::method refreshUnion
  use arg st
  if self~unionHold > 0 then return
  cell = st~unionOf~cell
  if cell~unionOf \== .nil then self~refreshUnion(cell)
  self~unionHold = self~unionHold + 1
  got = self~cellBytes(cell)
  m = st~unionMember
  n = self~recordSize(m)
  keep = self~storageView
  self~fillFrom(m, got[1], got[2], 1, 1, n)
  self~storageView = keep
  self~unionHold = self~unionHold - 1

::method mapUnit
  use arg st, d, unal, expl = .false
  if d \== .nil then do
    if d~unaligned == 1 then do
      unal = .true
      expl = .false
    end
    if d~aligned == 1 then do
      unal = .false
      expl = .true
    end
  end
  if st~isA(.PlVar) then return self~mapLeaf(st, unal, expl)
  if st~isA(.PlStruct) then if st~isUnion then return self~mapUnion(st, d, unal, expl)
  parts = .array~new
  decls = .array~new
  if st~isA(.PlArray) then do c over st~cells
    parts~append(c)
    decls~append(.nil)
  end
  else do
    i = 0
    do nm over st~names
      i = i + 1
      parts~append(st~kids[nm])
      kd = .nil
      if d \== .nil then if d~kids \== .nil then kd = d~kids[i]
      decls~append(kd)
    end
  end
  u = .nil
  i = 0
  do p over parts
    i = i + 1
    pd = decls[i]
    if st~isA(.PlArray) then do
      /* the elements of an array share the declaration, without its bounds */
      e = self~mapElement(p, d, unal, expl)
    end
    else e = self~mapUnit(p, pd, unal, expl)
    if e == .nil then return .nil
    if u == .nil then do
      u = e
      iterate
    end
    lu = u[1]
    au = u[2]
    hu = u[3]
    le = e[1]
    ae = e[2]
    he = e[3]
    padding = (he - lu - hu) // min(au, ae)
    if padding < 0 then padding = padding + min(au, ae)
    first = .array~new
    self~leaves(p, first)
    if first~items > 0 then first[1]~padBits = padding
    if au >= ae then hang = hu
    else do
      hang = (he - lu - padding) // ae
      if hang < 0 then hang = hang + ae
    end
    u = .array~of(lu + padding + le, max(au, ae), hang)
  end
  if u == .nil then return .array~of(0, 8, 0)
  return u

/* one element of an array: a single value or a structure */
::method mapElement
  use arg p, d, unal, expl
  if p~isA(.PlVar) then return self~mapLeaf(p, unal, expl)
  return self~mapUnit(p, d, unal, expl)

/* a single value as a unit: its length, its boundary and its hang, all in bits. */
/* A bit string is on a bit boundary; on a byte only when ALIGNED was written    */
/* for it or for a structure it is in.                                           */
::method mapLeaf
  use arg st, unal, expl
  k = st~t~kind
  st~pad = 0
  st~padBits = 0
  st~bitRun = .nil
  if k == "BIT" then do
    if st~t~varying = 1 then return .nil
    st~bitBox = st~t~len
    a = 1
    if expl & \unal then do
      /* ALIGNED: whole bytes, for itself alone (LR, Table 39) */
      a = 8
      st~bitBox = (st~t~len + 7) % 8 * 8
    end
    return .array~of(st~bitBox, a, 0)
  end
  ofType = st~t
  /* COMPLEX: twice the storage of its part, and the same boundary (LR, Table 39, notes) */
  if k == "CPLX" then do
    ofType = st~t~partType
    k = ofType~kind
  end
  if k \== "CHAR" & k \== "PIC" & k \== "FIXED" & k \== "FLOAT" & k \== "PTR" & k \== "OFFSET" then return .nil
  if k == "FLOAT" then if self~dialect~floatBytes(ofType) = 0 then return .nil
  a = 1
  if k == "CHAR" then do
    /* a string is ALIGNED only where the word is written: then VARYING is on a halfword */
    /* and VARYING4 on a fullword                                                       */
    if expl & \unal & st~t~varying = 1 & st~t~varKind \== "Z" then a = (self~dialect~varyingAlignment = 2)~?(st~t~extraBytes, 1)
  end
  else if \unal then a = self~dialect~alignment(ofType)
  else if k == "PTR" | k == "OFFSET" then if self~dialect~pointerAlwaysAligned then a = self~dialect~alignment(ofType)
  return .array~of(8 * self~recordSize(st), 8 * a, 0)

/* After the mapping in bits: where each single value lies in bytes. Bit strings */
/* that follow one another share bytes: they are a run. The first of a run       */
/* carries its bytes; the others take none. hang: the bits the whole lies past   */
/* its boundary; only its part within a byte matters here.                       */
::method settleBits
  use arg st, hang
  lv = .array~new
  self~leaves(st, lv)
  pos = hang // 8
  prevEnd = 0
  run = .nil
  runStart = 0
  runEnd = 0
  do v over lv
    pos = pos + v~padBits
    if v~t~kind == "BIT" then do
      /* one that begins on a byte shares nothing with those before it */
      if run \== .nil then if pos // 8 = 0 then do
        prevEnd = self~closeRun(run, runStart, runEnd, prevEnd)
        run = .nil
      end
      if run == .nil then do
        run = .array~new
        runStart = pos % 8
      end
      v~bitPos = pos - 8 * runStart
      run~append(v)
      pos = pos + v~bitBox
      runEnd = pos
      iterate
    end
    if run \== .nil then do
      prevEnd = self~closeRun(run, runStart, runEnd, prevEnd)
      run = .nil
    end
    v~pad = pos % 8 - prevEnd
    pos = pos + 8 * self~recordSize(v)
    prevEnd = pos % 8
  end
  if run \== .nil then prevEnd = self~closeRun(run, runStart, runEnd, prevEnd)

::method closeRun
  use arg run, runStart, runEnd, prevEnd
  endByte = (runEnd + 7) % 8
  do m over run
    m~bitRun = run
    m~runSize = endByte - runStart
    m~pad = 0
  end
  run[1]~pad = runStart - prevEnd
  return endByte

/* the bytes of a run of bit strings and their mask; a bit of no variable is 0 and counts as set */
::method runImage
  use arg head
  n = head~runSize
  bits = "0"~copies(8 * n)
  mbits = "1"~copies(8 * n)
  do m over head~bitRun
    if m~freed = 1 then self~refuse("USE_AFTER_FREE", m~name "lies in storage that has been freed")
    if m~v == .nil then mbits = mbits~overlay("0"~copies(m~t~len), m~bitPos + 1)
    else bits = bits~overlay(m~v~left(m~t~len, "0"), m~bitPos + 1)
  end
  mask = ""
  do i = 1 to n
    mask = mask || (mbits~substr(8 * i - 7, 8)~pos("0") = 0)
  end
  if n = 0 then return .array~of("", "")
  return .array~of(bits~b2x~x2c, mask)

/* give the variables of a run their values from bytes; one that touches a byte never set has no value */
::method runFill
  use arg head, raw, mask
  bits = raw~c2x~x2b
  do m over head~bitRun
    b1 = m~bitPos % 8
    b2 = (m~bitPos + m~t~len - 1) % 8
    m~bad = .nil
    m~part = .nil
    if m~t~len = 0 then m~v = ""
    else if mask~substr(b1 + 1, b2 - b1 + 1)~pos("0") = 0 then m~v = bits~substr(m~bitPos + 1, m~t~len)
    else m~v = .nil
  end

::method leaves
  use arg st, out
  if st~isA(.PlArray) then do c over st~cells
    self~leaves(c, out)
  end
  else if st~isA(.PlStruct) then do
    if st~isUnion then self~leaves(st~cell, out)
    else do k over st~names
      self~leaves(st~kids[k], out)
    end
  end
  else do
    if \st~isA(.PlVar) then self~refuse("TYPE", "a variable is wanted, and a procedure, a label or a file stands there")
    if st~unionOf \== .nil then self~refreshUnion(st)
    out~append(st)
  end

/* the subscripts of every level stand together behind the whole name: Y.A.B(2,3,8) (LR, Syntax of */
/* data-directed data)                                                                            */
::method namedLeaves
  use arg st, name, out, subs = ""
  if st~isA(.PlArray) then do
    nd = st~dims~items
    idx = .array~new
    do d over st~dims
      idx~append(d[1])
    end
    do c over st~cells
      self~namedLeaves(c, name, out, strip(subs","idx~makeString("L", ","), "L", ","))
      j = nd
      do while j >= 1
        idx[j] = idx[j] + 1
        if idx[j] <= st~dims[j][2] then leave
        idx[j] = st~dims[j][1]
        j = j - 1
      end
    end
  end
  else if st~isA(.PlStruct) then if st~structType \== .nil then self~refuse("TYPE", name "has a structure TYPE: such structures cannot be used in data-directed output (LR, PUT)")
  else do k over st~names
    self~namedLeaves(st~kids[k], name"."k, out, subs)
  end
  else do
    if subs \== "" then name = name"("subs")"
    out~append(.array~of(name, st))
  end

/* PUT DATA with no list: every computational variable that could be named where   */
/* the statement stands (LR, Data-directed data specification), the block itself   */
/* first, then the blocks around it. A name that an inner block declares again, or */
/* gives to a member, does not mean the outer variable. What cannot be reached now */
/* (a BASED variable with no good pointer, a CONTROLLED one without storage) is    */
/* left out, and a note says so.                                                   */
::method dataAll
  use arg f, out
  taken = .set~new
  lost = .array~new
  g = f
  do while g \== .nil
    here = g~vars~allIndexes~sort
    do name over here
      if taken~hasIndex(name) then iterate
      thing = g~vars[name]
      away = thing~isA(.PlBased) | thing~isA(.PlDefined) | thing~isA(.PlCtl)
      if away then do
        if thing~isA(.PlBased) then if thing~decl~basedRef == .nil then iterate
        thing = self~reachNow(thing, g)
        if thing == .nil then do
          lost~append(name)
          iterate
        end
      end
      if \thing~isA(.PlVar) & \thing~isA(.PlArray) & \thing~isA(.PlStruct) then iterate
      if thing~isA(.PlStruct) then if thing~structType \== .nil then iterate
      pairs = .array~new
      self~namedLeaves(thing, name, pairs)
      do pr over pairs
        if pr[2]~constant = 1 then iterate
        if wordpos(pr[2]~t~kind, "CHAR BIT PIC FIXED FLOAT") = 0 then iterate
        out~append(pr)
      end
    end
    do name over here
      taken~put(name)
    end
    mi = g~block~memberIndex
    if mi \== .nil then do name over mi~allIndexes
      taken~put(name)
    end
    g = g~parent
  end
  if lost~items > 0 then self~note("PUT_DATA_LEFT_OUT", "PUT DATA with no list writes every variable that can be named here, and has left out" lost~makeString("L", ", ")": there is no storage behind" (lost~items = 1)~?("this name", "these names") "now (a BASED variable whose pointer is not set, or a CONTROLLED one that is not allocated)")

/* the storage of a BASED, DEFINED or CONTROLLED variable, .nil when there is none now */
::method reachNow
  use arg thing, f
  signal on syntax name nowhere
  return self~rootStorage(thing, .nil, f)
nowhere:
  return .nil

/* the fully qualified name, without subscripts, of what a data list names: Z is S.R.Z */
::method dataName
  use arg item, f
  parts = item~parts
  name = parts[1]~name
  rest = .array~new
  thing = self~lookup(f, name)
  if thing == .nil then do
    mp = self~findMemberPath(f, name)
    if mp \== .nil then do
      thing = mp[1]
      do nm over mp[2]
        rest~append(nm)
      end
      name = rest[1]
      rest~delete(1)
    end
  end
  do i = 2 to parts~items
    rest~append(parts[i]~name)
  end
  if self~dialect~name == "f" then do
    top = parts[1]~name
    what = ""
    if thing~isA(.PlBased) then what = "is BASED"
    if thing~isA(.PlDefined) then what = "is DEFINED"
    g = f
    do while g \== .nil & what == ""
      if g~vars~hasIndex(top) then do
        if g~block~kind == "PROC" then if g~block~params~hasItem(top) then what = "is a parameter"
        leave
      end
      g = g~parent
    end
    if what \== "" then self~note("NOT_IN_F", top what "and stands in the list of GET or PUT DATA: PL/I (F) takes no parameter, no DEFINED and no BASED variable there")
  end
  if rest~items = 0 then return name
  st = self~rootStorage(thing, item~ptr, f)
  do nm over rest
    chain = self~memberChain(st, nm)
    if chain == .nil then return name"."rest~makeString("L", ".")
    do k over chain
      name = name"."k
      st = self~oneOf(st)~kids[k]
    end
  end
  return name

/* an element of an array, to see the members; anything else as it is */
::method oneOf
  use arg st
  do while st~isA(.PlArray)
    if st~cells~items = 0 then return st
    st = st~cells[1]
  end
  return st

/* the names that lead from a structure to its member nm, .nil if there is none */
::method memberChain
  use arg st, nm
  st = self~oneOf(st)
  if \st~isA(.PlStruct) then return .nil
  if st~kids[nm] \== .nil then return .array~of(nm)
  found = .nil
  do k over st~names
    c = self~memberChain(st~kids[k], nm)
    if c \== .nil then do
      if found \== .nil then self~refuse("AMBIGUOUS", nm "is found more than once under" st~name"; qualify it")
      found = c
      found~insert(k, .nil)
    end
  end
  return found

/* walk a data list; ctx says what to do with each item */
::method dataWalk
  use arg list, f, ctx
  do item over list
    if ctx~stop == 1 then return
    if item~kind == "DOLIST" then do
      do sp over item~specs
        st = self~resolveRef(item~var, f)
        /* as in DO: the limit and the step are worked out before the variable changes */
        fromV = self~ev(sp~fromE, f)
        toV = .nil
        byV = .nil
        thruV = .nil
        if sp~thruE \== .nil then thruV = self~scalar(self~ev(sp~thruE, f))
        if sp~toE \== .nil then toV = self~arithOf(self~scalar(self~ev(sp~toE, f)))
        if sp~byE \== .nil then byV = self~arithOf(self~scalar(self~ev(sp~byE, f)))
        else if toV \== .nil then byV = .PlVal~new(1, .PlType~fixed("DEC", 1, 0))
        self~store(st, fromV)
        do forever
          if toV \== .nil then do
            if byV~v >= 0 then do
              if self~compare(">", self~load(st), toV) then leave
            end
            else if self~compare("<", self~load(st), toV) then leave
          end
          if sp~whileE \== .nil then if \self~condition(sp~whileE, f, .true) then leave
          self~dataWalk(item~list, f, ctx)
          if ctx~stop == 1 then return
          if sp~untilE \== .nil then if self~condition(sp~untilE, f, .true) then leave
          if thruV \== .nil then do
            if self~compare((sp~down)~?("<=", ">="), self~load(st), thruV) then leave
            self~store(st, self~nextValue(self~load(st), sp~down))
          end
          else if sp~repeatE \== .nil then self~store(st, self~ev(sp~repeatE, f))
          else if byV \== .nil then self~store(st, self~binop("+", self~load(st), byV))
          else leave
        end
      end
      iterate
    end
    if ctx~input == 1 then do
      if item~kind \== "REF" then self~refuse("GET", "GET needs variables to read into; an expression stands in its list")
      targets = .array~new
      self~leaves(self~resolveRef(item, f), targets)
      do t over targets
        self~getOne(t, f, ctx)
        if ctx~stop == 1 then return
      end
    end
    else if ctx~mode == "DATA" then do
      if item~kind \== "REF" then self~refuse("PUT", "PUT DATA needs names; an expression stands in its list")
      if item~ptr \== .nil then self~refuse("PUT", "a name in the list of PUT DATA cannot have a pointer before it (LR, data-list item): the name that is written would not say which" item~parts[item~parts~items]~name "it is")
      subs = ""
      do part over item~parts
        if part~args \== .nil then do a over part~args
          if a~kind == "STAR" then self~refuse("PUT", "PUT DATA of a cross-section, with * as a subscript: name the whole array, or its elements in a DO of the data list")
          subs = subs","self~intOf(self~ev(a, f))
        end
      end
      pairs = .array~new
      st = self~resolveRef(item, f)
      if st~isA(.PlEntry) | st~isA(.PlLabel) | st~isA(.PlFile) then self~refuse("TYPE", "PUT DATA takes variables, and" item~parts[1]~name "is a procedure, a label or a file")
      self~namedLeaves(st, self~dataName(item, f), pairs, subs~strip("L", ","))
      do pr over pairs
        ctx~pending~append(pr)
      end
    end
    else do
      x = self~ev(item, f)
      if x~isA(.PlVal) then self~putOne(x, f, ctx)
      else do
        vals = .array~new
        self~leaves(x, vals)
        do v over vals
          self~putOne(self~load(v), f, ctx)
        end
      end
    end
  end

/* ---------------------------------------------------------------- PUT */
::method listText
  use arg val, quote
  k = val~t~kind
  select
    when k == "BIT" then return "'"val~v"'B"
    when k == "CHAR" | (k == "PIC" & \val~t~isArith) then do
      if quote then return "'"val~v~changeStr("'", "''")"'"
      return val~v
    end
    when k == "PTR" | k == "LABEL" | k == "ENTRY" | k == "FILE" | k == "AREA" | k == "OFFSET" then self~refuse("PUT", "a" val~t~text "value cannot be printed")
    otherwise return self~toChar(val)
  end

/* characters to the file, line after line: when a new line goes past the end */
/* of the page, ENDPAGE comes first and the rest goes where its unit left off  */
::method emit
  use arg out, txt
  self~endpageCheck(out)
  do while txt \== ""
    room = out~linesize - out~col + 1
    if room <= 0 then do
      out~newline
      self~endpageCheck(out)
      iterate
    end
    out~put(txt~left(min(room, txt~length)))
    txt = txt~substr(min(room, txt~length) + 1)
  end

/* PUT LINE(n) and the format item LINE(n) (LR, LINE option and ENDPAGE) */
::method toLine
  use arg out, n
  if n < 1 then n = 1
  if n = out~lineNo & out~col = 1 then return
  if out~lineNo > out~pagesize then do
    /* past the end of the page already: ENDPAGE is not raised a second time */
    if n <= out~lineNo then out~page
    else do while out~lineNo < n
      out~newline
    end
    return
  end
  if n > out~lineNo & n <= out~pagesize then do
    do while out~lineNo < n
      out~newline
    end
    return
  end
  /* over the end, or back: the page ends here, and LINE does nothing more */
  if self~findUnit(self~cur, "ENDPAGE:"out~name) == .nil then do
    out~page
    return
  end
  /* the ON-unit finds the line after the last of the page as the current one */
  do while out~lineNo <= out~pagesize
    out~newline
  end
  self~endpageCheck(out)

::method endpageCheck
  use arg out
  if out~endpage \= 1 then return
  out~endpage = 0
  key = "ENDPAGE:"out~name
  u = self~findUnit(self~cur, key)
  if u == .nil then do
    out~page
    return
  end
  if u~isA(.String) then do
    out~page
    return
  end
  extra = .directory~new
  extra~onfile = out~name
  self~raiseCond(key, 90, "the end of a page of" out~name "is reached", extra)

/* A POINTER is printed as HEX would give it (LR, Data specification options); .nil where it is not */
::method pointerHex
  use arg val
  d = self~dialect
  if val~t~kind \== "PTR" | d~name == "f" | d~subsetG then return .nil
  st = .PlVar~new(val~t, "the pointer")
  st~v = val~v
  b = self~rawBytes(st)[1]~string
  if d~byteOrder == "LITTLE" then b = b~reverse
  self~note("POINTER_PRINTED", "a pointer is printed: its value belongs to this run, and the real program prints another")
  return b~c2x

::method putOne
  use arg val, f, ctx
  out = ctx~out
  if val~t~kind == "PTR" then do
    h = self~pointerHex(val)
    if h \== .nil then val = .PlVal~new(h, .PlType~char(h~length))
  end
  if ctx~mode == "LIST" then do
    out~tab
    txt = self~listText(val, out~isPrint \= 1)
    if out~col > 1 & out~col + txt~length - 1 > out~linesize then out~newline
    self~emit(out, txt)
  end
  else do
    it = self~nextFormat(ctx, f)
    if it~f == "L" then do
      /* L fills what is left of the line */
      if out~col > out~linesize then out~newline
      if ctx~inString = 1 then self~refuse("FORMAT", "the format item L has no place in PUT STRING: a string has no lines")
      it = .directory~new
      it~f = "A"
      it~w = out~linesize - out~col + 1
    end
    if it~f == "V" then self~refuse("FORMAT", "the format item V is for input only")
    self~emit(out, self~fmtOut(it, val, f))
  end
  /* the statement keeps its own count: another PUT on the file may have run meanwhile */
  ctx~counter[1] = ctx~counter[1] + 1
  out~count = ctx~counter[1]
  self~endpageCheck(out)

::method xPUT
  use arg s, f
  if s~stringE \== .nil then do
    out = .PlOutStream~new("STRING", 0)
    out~linesize = 32767
  end
  else do
    if s~file == .nil then do
      if self~notAFile then self~mustBeFile("SYSPRINT", "PUT", f)
      self~mustBeStream("SYSPRINT", "PUT")
      out = self~sysprint
    end
    else do
      fl = self~getFile(s~file, f)
      if fl~isOpen \= 1 then self~openFile(fl, "OUTPUT", "STREAM")
      self~mustBeOpen(s, fl)
      out = fl~stream
      if out == .nil then self~raiseError(1009, "PUT on file" fl~name", which is a" fl~kind "file")
      if \out~isA(.PlOutStream) then self~raiseError(1009, "PUT on file" fl~name", which is open for INPUT")
    end
  end
  out~start
  counter = .array~of(0)
  out~count = 0
  if s~page == 1 | s~lineE \== .nil then if \out~isPrint then self~refuse("PUT", (s~page == 1)~?("PAGE", "LINE") "is for files with the attribute PRINT, and" out~name "has it not (LR, PUT statement)")
  if s~page == 1 then out~page
  if s~lineE \== .nil then do
    n = self~intOf(self~ev(s~lineE, f))
    self~toLine(out, n)
  end
  if s~skipE \== .nil then do
    n = 1
    if s~skipE~isA(.Directory) then n = self~intOf(self~ev(s~skipE, f))
    if self~dialect~subsetG then if n < 0 | (n = 0 & \out~isPrint) then self~raiseError(1004, "PUT SKIP("n") on file" out~name": SKIP is" (out~isPrint)~?("not below 0", "above 0 for a file without PRINT"))
    out~skip(n)
    self~endpageCheck(out)
  end
  do sp over s~specs
    ctx = .directory~new
    ctx~out = out
    ctx~mode = s~mode
    ctx~inString = (s~stringE \== .nil)
    ctx~counter = counter
    ctx~input = 0
    if s~mode == "EDIT" then do
      ctx~fmt = sp~fmt
      ctx~stack = .array~new
    end
    if s~mode == "DATA" then do
      ctx~pending = .array~new
      if sp~data~items = 0 then do
        self~dataAll(f, ctx~pending)
      end
      else self~dataWalk(sp~data, f, ctx)
      n = 0
      do pr over ctx~pending
        n = n + 1
        st = pr[2]
        if st~unionOf \== .nil then self~refreshUnion(st)
        if st~v == .nil | st~bad \== .nil | st~freed = 1 then txt = pr[1]"=?"
        else do
          one = self~load(st)
          txt = .nil
          if one~t~kind == "PTR" then txt = self~pointerHex(one)
          if txt == .nil then txt = pr[1]"="self~listText(one, .true)
          else txt = pr[1]"='"txt"'BX"
        end
        if n = ctx~pending~items then txt = txt";"
        out~tab
        if out~col > 1 & out~col + txt~length - 1 > out~linesize then out~newline
        self~emit(out, txt)
        counter[1] = counter[1] + 1
        out~count = counter[1]
        self~endpageCheck(out)
      end
    end
    else self~dataWalk(sp~data, f, ctx)
  end
  if s~stringE \== .nil then do
    if s~stringE~kind \== "REF" then self~refuse("PUT", "PUT STRING needs a variable to write into")
    target = self~resolveRef(s~stringE, f)
    room = .nil
    if target~hasMethod("t") then if target~t~isA(.PlType) then if target~t~kind == "CHAR" then room = target~t~len
    if room \== .nil then if out~text~length > room then self~raiseError(1002, "PUT STRING writes" out~text~length "characters into" target~name", which holds" room)
    self~store(target, .PlVal~new(out~text, .PlType~char(out~text~length)))
  end
  return .nil

/* --------------------------------------------------------- format lists */
/* GET DATA: NAME = value, NAME = value; from the stream, to the semicolon. */
/* Each one is an assignment in PL/I's own form, and is run as one.         */
::method getData
  use arg s, f, in, fileName
  text = in~text
  from = text~verify(" " || "0A0D09"x, "N", in~pos)
  if from = 0 then do
    in~pos = text~length + 1
    if fileName == "STRING" & self~dialect~name \== "f" & \self~dialect~subsetG then do
      self~note("DATA_ENDS", "GET STRING DATA of a string without anything in it: no variable gets a value")
      return
    end
    self~endfile(fileName)
    return
  end
  /* the semicolon that ends the list, not one inside a string */
  to = 0
  quoted = .false
  do i = from to text~length
    c = text~subchar(i)
    if c == "'" then quoted = \quoted
    else if c == ";" & \quoted then do
      to = i
      leave
    end
  end
  if to = 0 & \quoted & self~dialect~name \== "f" & \self~dialect~subsetG then do
    /* the end of the file ends it as well (LR, GET data-directed) */
    to = text~length + 1
    self~note("DATA_ENDS", "GET DATA: the input ends without a semicolon; the end of the file, and of a string, stands for it")
  end
  if to = 0 then do
    in~pos = text~length + 1
    self~raiseError(1018, "GET DATA: the data in file" fileName "have no semicolon at their end")
    return
  end
  in~pos = to + 1
  body = text~substr(from, to - from)~translate("   ", "0A0D09"x)
  allowed = .nil
  do sp over s~specs
    if sp~data \== .nil then do d over sp~data
      if allowed == .nil then allowed = .array~new
      if d~kind == "REF" then do
        do pt over d~parts
          if pt~args \== .nil then self~refuse("SUBSCRIPT", "GET DATA:" pt~name "has a subscript in the data list, and there only names without one are allowed. Name the array; the input says which element")
        end
        allowed~append("."self~dataName(d, f)".")
      end
    end
  end
  /* cut at the commas and blanks that stand between items, not inside one */
  items = .array~new
  cur = ""
  depth = 0
  quoted = .false
  do i = 1 to body~length
    c = body~subchar(i)
    if c == "'" then quoted = \quoted
    if \quoted then do
      if c == "(" then depth = depth + 1
      if c == ")" then depth = depth - 1
      if c == "," & depth = 0 then do
        if cur~strip \== "" then items~append(cur~strip)
        cur = ""
        iterate
      end
    end
    cur = cur || c
  end
  if cur~strip \== "" then items~append(cur~strip)
  do it over items
    /* items parted by blanks only: A=1 B=2 */
    parts = self~dataParts(it)
    do one over parts
      parse var one nm "=" value
      st = self~dataTarget(nm~strip~upper, allowed, f)
      item = .nil
      if st \== .nil & value~strip \== "" then do
        /* the value has the forms of list-directed input, and nothing stands after it */
        vs = .PlInStream~new(value)
        item = vs~listItem
        if \vs~atEnd | item[2] = 2 then item = .nil
      end
      if item == .nil then do
        extra = .directory~new
        extra~onfile = fileName
        extra~datafield = one
        if fileName == "STRING" then self~raiseError((self~dialect~name == "f")~?(1008, 9), "GET STRING DATA: '" || one || "' is not NAME = value with a name that this statement can take")
        self~raiseCond("NAME:"fileName, 10, "GET DATA: '"one"' in the data is not NAME = value with a name that this statement can take", extra)
        iterate
      end
      self~storeListed(st, item)
      in~count = in~count + 1
      if self~checking then self~checkRef(self~parseStatements(nm~strip~upper"=0;")[1]~targets[1], f)
    end
  end

/* the element that a name of data-directed input means, .nil when it means none: */
/* the name must be fully qualified and in the data list, its subscripts whole     */
/* numbers, as many as there are dimensions, each inside its bounds (LR, NAME)     */
::method dataTarget
  use arg nm, allowed, f
  letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ#@$_"
  path = ""
  subs = .array~new
  rest = nm
  do forever
    parse var rest part "." rest
    parse var part word "(" inside
    word = word~strip
    if word == "" then return .nil
    if letters~pos(word~left(1)) = 0 | word~verify(letters"0123456789") > 0 then return .nil
    path = path"."word
    if part~pos("(") > 0 then do
      /* the subscripts stand behind the whole name, not between its parts (LR, Syntax of data-directed data) */
      if rest \== "" then return .nil
      if inside~strip~right(1) \== ")" then return .nil
      inside = inside~strip
      inside = inside~left(inside~length - 1)
      do x over inside~makeArray(",")
        if \x~strip~dataType("W") then return .nil
        subs~append(x~strip)
      end
    end
    if rest == "" then leave
  end
  if allowed \== .nil then do
    good = .false
    do a over allowed
      if (path".")~abbrev(a) then good = .true
    end
    if \good then return .nil
  end
  parse var path "." root "." .
  if self~lookup(f, root) == .nil then return .nil
  text = path~substr(2)
  if subs~items > 0 then text = text"("subs~toString("L", ",")")"
  ref = self~parseStatements(text"=0;")[1]~targets[1]
  if "."self~dataName(ref, f) \== path then return .nil
  /* a subscript outside its bounds is a matter of NAME here, not of SUBSCRIPTRANGE */
  was = f~enabled
  f~enabled = was~copy
  f~enabled["SUBSCRIPTRANGE"] = 0
  signal on syntax name noElement
  st = self~resolveRef(ref, f)
  signal off syntax
  f~enabled = was
  if \st~isA(.PlVar) then return .nil
  return st
noElement:
  f~enabled = was
  co = condition("O")
  if co~code == 98.900 then if co~additional~isA(.Array) then if co~additional[1] == "PLREFUSE" then return .nil
  raise propagate

/* A=1 B='X Y' C=2 : the pieces, each NAME = value */
::method dataParts
  use arg it
  parts = .array~new
  cur = ""
  quoted = .false
  seenEq = .false
  valueBegun = .false
  do i = 1 to it~length
    c = it~subchar(i)
    if c == "'" then quoted = \quoted
    if \quoted & c == " " & seenEq & valueBegun then do
      /* a blank after a value: the next name begins, unless only a suffix as B follows */
      rest = it~substr(i)~strip
      if rest \== "" & rest~pos("=") > 0 then do
        parts~append(cur~strip)
        cur = ""
        seenEq = .false
        valueBegun = .false
        iterate
      end
    end
    if c == "=" & \quoted then seenEq = .true
    else if seenEq & c \== " " then valueBegun = .true
    cur = cur || c
  end
  if cur~strip \== "" then parts~append(cur~strip)
  return parts

/* the next item of the format list, its expressions worked out now: a value that this */
/* same statement has just read can be a width or an iteration factor (LR, Edit-directed */
/* data specification). The stack holds the open lists: (list, place, times to go).     */
::method nextItem
  use arg ctx, f
  stack = ctx~stack
  do forever
    if stack~items = 0 then do
      ctx~wraps = ctx~wraps + 1
      if ctx~wraps > 2 then self~refuse("FORMAT", "the format list has no item that holds data (A, B, C, E, F, L or P)")
      stack~append(.array~of(ctx~fmt, 0, 1))
    end
    top = stack~lastItem
    top[2] = top[2] + 1
    if top[2] > top[1]~items then do
      top[3] = top[3] - 1
      if top[3] > 0 then top[2] = 0
      else stack~remove(stack~items)
      iterate
    end
    it = top[1][top[2]]
    select
      when it~f == "GROUP" then do
        n = self~intOf(self~ev(it~n, f))
        if n > 0 then stack~append(.array~of(it~list, 0, n))
      end
      when it~f == "R" then do
        label = self~labelOf(it~ref, f, "FORMAT", "the format item R:")
        other = label~frame~block~formatLists[label~name]
        if other == .nil then self~refuse("FORMAT", "R("label~name"): that label is not on a FORMAT statement")
        if label~frame \== f then self~refuse("FORMAT", "R("label~name"): the FORMAT statement must stand in the same block as the GET or PUT (LR, R-format item)")
        do open over stack
          if open[1] == other then self~refuse("FORMAT", "R("label~name"): the FORMAT statement leads back to itself")
        end
        stack~append(.array~of(other, 0, 1))
      end
      otherwise return self~readyItem(it, f)
    end
  end

/* a format item with its numbers */
::method readyItem
  use arg it, f
  if it~f == "P" then return it
  x = .directory~new
  x~f = it~f
  if it~f == "C" then do
    x~inner = self~readyItem(it~inner, f)
    if x~inner~f == "P" then do
      pic = .PlPic~new(x~inner~pic)
      if pic~problem \== "" then self~refuse("PICTURE", pic~problem)
      if \pic~numeric then self~refuse("FORMAT", "C(P'" || x~inner~pic || "'): the picture must be a numeric one")
    end
    return x
  end
  if it~w \== .nil then x~w = self~intOf(self~ev(it~w, f))
  if it~d \== .nil then x~d = self~intOf(self~ev(it~d, f))
  if it~s \== .nil then x~s = self~intOf(self~ev(it~s, f))
  /* X(w) with w below zero is X(0) in PL/I (F) (Reference Manual, X format item) */
  if it~f == "X" & self~dialect~name == "f" then if x~w \== .nil then x~w = max(0, x~w)
  if "A B B4 E F X"~wordPos(it~f) > 0 then if x~w \== .nil then if x~w < 0 then self~refuse("FORMAT", "the format item" it~f || "(" || x~w || "): the width must not be negative")
  if x~d \== .nil then if x~d < 0 then self~refuse("FORMAT", "the format item" it~f || "(" || x~w || "," || x~d || "): the number of decimals must not be negative")
  return x

/* n times 10 to the power p */
::method scaled
  use arg n, p
  numeric digits 34
  if p >= 0 then return n * (10 ** p)
  return n / (10 ** (-p))

/* E(w,d,s): s digits in all, d of them after the point */
::method eDigits
  use arg n, d, s
  if s < 1 | s < d | s > 16 then self~refuse("FORMAT", "E(w,"d","s"): the number of significant digits must be at least 1, at least the number of decimals, and here at most 16")
  text = self~floatToChar(n, s)~strip
  parse var text mant "E" e
  sign = ""
  if mant~left(1) == "-" then sign = "-"
  digits = mant~changeStr("-", "")~changeStr(".", "")
  before = s - d
  power = e
  if n \= 0 then power = e + 1 - before
  if before = 0 then m = "0." || digits
  else if d = 0 then m = digits
  else m = digits~left(before) || "." || digits~substr(before + 1)
  /* a zero keeps one 0 before the point */
  if n = 0 then do
    if d = 0 then m = "0"
    else m = "0." || "0"~copies(d)
  end
  return sign || m || "E" || (power < 0)~?("-", "+") || power~abs~right(max(2, power~abs~length), "0")

/* the next data format item; control items on the way are carried out */
::method nextFormat
  use arg ctx, f
  ctx~wraps = 0
  do forever
    it = self~nextItem(ctx, f)
    k = it~f
    if "A B B4 E F P C L V"~wordPos(k) > 0 then return it
    w = it~w
    if k \== "X" then if ctx~inString = 1 then self~refuse("FORMAT", "the format item" k "has no place in GET STRING or PUT STRING: a string has no lines")
    if ctx~input = 1 then do
      in = ctx~in
      select
        when k == "X" then do
          if in~take(w) == .nil then do
            ctx~stop = 1
            self~endInItem(ctx~fileName)
          end
        end
        when k == "SKIP" then do
          if w == .nil then w = 1
          in~skipLines(w)
        end
        when k == "COLUMN" | k == "COL" then do
          if w == .nil then w = 1
          in~toColumn(w)
        end
        otherwise self~refuse("FORMAT", "the format item" k "is not supported for input")
      end
    end
    else do
      out = ctx~out
      select
        when k == "X" then out~put(" "~copies(w))
        when k == "SKIP" then do
          if w == .nil then w = 1
          out~skip(w)
        end
        when k == "COLUMN" then out~toCol(w)
        when k == "PAGE" then out~page
        when k == "LINE" then do
          self~toLine(out, w)
        end
        otherwise nop
      end
      self~endpageCheck(out)
    end
  end

::method fieldFit
  use arg txt, w, what
  if txt~length <= w then return txt~right(w)
  if self~dialect~subsetG then if what~left(2) == "F(" then self~raiseCond("FIXEDOVERFLOW", 310, what "needs" txt~length "characters and the field has" w)
  if self~isEnabled("SIZE") then self~raiseCond("SIZE", 341, what "needs" txt~length "characters and the field has" w)
  self~note("FIELD_TOO_SMALL", what "needs" txt~length "characters and the field has" w"; SIZE is not enabled, so the field is shown as asterisks (the real output is undefined)")
  return "*"~copies(w)

::method fmtOut
  use arg it, val, f
  k = it~f
  w = it~w
  if k == "C" then do
    /* the letter I is never written (LR, C-format item) */
    if val~t~kind \== "CPLX" then self~refuse("UNSUPPORTED", "the C format item with a" val~t~text "value: only COMPLEX values are supported there")
    return self~fmtOut(it~inner, self~realPart(val), f) || self~fmtOut(it~inner, self~imagPart(val), f)
  end
  if val~t~kind == "CPLX" & k \== "A" then self~refuse("UNSUPPORTED", "PUT EDIT of a COMPLEX value with the format item" k": use C("k"(...))")
  select
    when k == "A" then do
      s = self~toChar(val)
      if w == .nil then return s
      if s~length > w then if self~isEnabled("STRINGSIZE") then self~raiseCond("STRINGSIZE", 150, k"("w") of a string of" s~length)
      return s~left(w)
    end
    when k == "B" then do
      s = self~toBit(val)
      if w == .nil then return s
      if s~length > w then if self~isEnabled("STRINGSIZE") then self~raiseCond("STRINGSIZE", 150, k"("w") of a string of" s~length)
      return s~left(w)
    end
    when k == "B4" then do
      /* four bits to a hexadecimal digit, filled up with zeros on the right */
      s = self~toBit(val)
      s = s~left((s~length + 3) % 4 * 4, "0")
      if s \== "" then s = s~b2x
      if w == .nil then return s
      return s~left(w)
    end
    when k == "F" then do
      if w == .nil then self~refuse("FORMAT", "the F format item needs a width, as in F(8,2)")
      d = it~d
      if d == .nil then d = 0
      n = self~arithOf(val)~v
      /* F(w,d,p): the value is multiplied by 10 to the power p */
      if it~s \== .nil then n = self~scaled(n, it~s)
      /* AS/400 converts to fixed-point first, which cuts what is too much; the others round (manual p. 11-38, 5-34) */
      if self~dialect~subsetG then do
        cut = self~truncScale(n, "DEC", d)
        if cut \= n then self~note("F_FIELD_CUTS", "F("w","d") shows" self~plain(n) "as" self~plain(cut)": in this flavour the digits that are too many are cut, in others the value is rounded")
        n = cut
      end
      s = n~format(, d)
      if s = 0 then s = s~strip("L", "-")
      return self~fieldFit(s, w, "F("w","d") of" self~plain(n))
    end
    when k == "E" then do
      d = it~d
      if w \== .nil & d == .nil & self~dialect~subsetG then do
        /* p. 11-35: the decimals come from the type of the item */
        vt = val~t
        select
          when vt~kind == "CHAR" then d = 14
          when vt~kind == "BIT" then d = min(15, self~decDigits(vt~len) - 1)
          otherwise do
            vt = self~arithOf(val)~t
            d = (vt~base == "BIN")~?(self~decDigits(vt~p), vt~p) - 1
            /* of a fixed-point item the manual has "the number of digits that appear in the value": taken as its precision */
            if vt~kind == "FIXED" then self~note("E_FIELD_DIGITS", "E("w") of" vt~text": the decimals are taken from the precision. The manual says: from the digits that appear in the value (p. 11-35), which can be fewer. Write E("w","d")")
          end
        end
        d = max(0, d)
      end
      if w == .nil | d == .nil then self~refuse("FORMAT", "the E format item needs a width and a number of decimal places, as in E(12,5)")
      n = self~arithOf(val)~v
      if it~s == .nil then do
        s = self~floatToChar(n, d + 1)~strip("L")
        /* with no decimals the E item writes no point */
        if d = 0 then s = s~changeStr(".", "")
      end
      else s = self~eDigits(n, it~d, it~s)
      return self~fieldFit(s, w, "E("w","d") of" self~plain(n))
    end
    otherwise
      if it~ptype == .nil then do
        pic = .PlPic~new(it~pic)
        if pic~problem \== "" then self~refuse("PICTURE", pic~problem)
        if pic~pointNoV then self~note("PICTURE_POINT", "the format item P'"it~pic"' has a point and no V: the point is only printed, and the fraction of the value is cut off, so 1321.25 shows as 13.21")
        it~ptype = .PlType~picture(pic)
      end
      t = it~ptype
      return self~toChar(.PlVal~new(self~convert(val, t), t))
  end

/* ---------------------------------------------------------------- GET */
::method getOne
  use arg st, f, ctx
  self~getItem(st, f, ctx)
  if ctx~stop == 1 then return
  ctx~counter[1] = ctx~counter[1] + 1
  ctx~in~count = ctx~counter[1]

::method getItem
  use arg st, f, ctx
  in = ctx~in
  if ctx~mode == "LIST" then do
    item = in~listItem
    if item == .nil then do
      if ctx~fileName == "SYSIN" & self~waitForInput then self~pause("WAIT:SYSIN", self~cur~line)
      ctx~stop = 1
      self~endfile(ctx~fileName)
      return
    end
    if item[2] = 2 then return
    self~storeListed(st, item)
    return
  end
  it = self~nextFormat(ctx, f)
  if it~f == "C" then do
    if st~t~kind \== "CPLX" then self~refuse("UNSUPPORTED", "the C format item reads into" st~name", which is" st~t~text": only COMPLEX variables are supported there")
    re = .PlVar~new(st~t~partType, st~name)
    im = .PlVar~new(st~t~partType, st~name)
    self~getField(re, f, ctx, it~inner)
    if ctx~stop == 1 then return
    self~getField(im, f, ctx, it~inner)
    if ctx~stop == 1 then return
    self~store(st, self~cplxOf(re~v, im~v, st~t~partType))
    return
  end
  self~getField(st, f, ctx, it)

/* A value of list-directed or data-directed input. The stream holds constants (LR, */
/* Syntax of list-directed data): a number has the attributes of its writing, so that */
/* 12 goes into CHARACTER as 2 digits in a field of 5; a word without quotes is none.  */
::method storeListed
  use arg st, item
  val = item[1]
  if item[2] = 4 then val = self~dialect~fromStorage(val)
  select
    when item[2] = 3 then v = .PlVal~new(val, .PlType~bit(val~length))
    when item[2] = 1 | item[2] = 4 then v = .PlVal~new(val, .PlType~char(val~length))
    otherwise do
      v = .PlVal~new(val, .PlType~char(val~length))
      text = .false
      if st~isA(.PlVar) then text = (st~t~kind == "CHAR" | st~t~kind == "BIT" | (st~t~kind == "PIC" & \st~t~isArith))
      if text then do
        c = self~constantOf(val)
        if c \== .nil then v = c
        else if self~cplxText(val) == .nil then do
          extra = .directory~new
          extra~onsource = val
          extra~onchar = val~left(1)
          r = self~raiseCond("CONVERSION", 612, "'"val"' in list-directed input for" st~name "is no constant: a character string is written in quotes", extra)
          v = .PlVal~new(r~onsource, .PlType~char(r~onsource~length))
        end
      end
    end
  end
  self~store(st, v)

/* an arithmetic constant as a value with the attributes of its writing, .nil when it is none */
::method constantOf
  use arg val
  sign = 1
  s = val~upper
  if s~left(1) == "+" | s~left(1) == "-" then do
    if s~left(1) == "-" then sign = -1
    s = s~substr(2)
  end
  c = plNumber(s)
  if c == .nil then return .nil
  if c[2] == "FLOAT" then return .PlVal~new(sign * c[1], .PlType~float(c[3], c[4]))
  return .PlVal~new(sign * c[1], .PlType~fixed(c[3], c[4], c[5]))

/* one field of the stream by one format item */
::method getField
  use arg st, f, ctx, it
  in = ctx~in
  k = it~f
  w = it~w
  if k == "P" then do
    if it~ptype == .nil then do
      pic = .PlPic~new(it~pic)
      if pic~problem \== "" then self~refuse("PICTURE", pic~problem)
      it~ptype = .PlType~picture(pic)
    end
    w = it~ptype~len
  end
  if w == .nil & k == "A" then k = "L"                                 -- LR, A-format item: taken for L
  if w == .nil & k \== "L" & k \== "V" then self~refuse("FORMAT", "the format item" k "needs a width for input")
  fromString = (ctx~inString = 1)
  if k == "L" | k == "V" then raw = in~restOfLine(k == "L")
  else raw = in~take(w)
  if raw \== .nil then if w = 0 & (k == "F" | k == "E") then return   -- a width of 0: nothing is assigned
  if raw == .nil then do
    if ctx~fileName == "SYSIN" & self~waitForInput then self~pause("WAIT:SYSIN", self~cur~line)
    ctx~stop = 1
    if in~broken then do
      self~endInItem(ctx~fileName)
      return
    end
    self~endfile(ctx~fileName)
    return
  end
  if st~t~kind == "CPLX" then self~refuse("UNSUPPORTED", "GET EDIT into" st~name", which is COMPLEX: use C("k"(...))")
  select
    when k == "A" | k == "L" | k == "V" then self~store(st, .PlVal~new(raw, .PlType~char(raw~length)))
    when k == "B" then do
      b = raw~strip
      do while b~verify("01") > 0 & b \== ""
        b = self~badField(raw, k, self~fieldCode(k, raw, fromString), self~bitStop(raw))~strip
        raw = b
      end
      self~store(st, .PlVal~new(self~toBit(.PlVal~new(b, .PlType~char(b~length))), .PlType~bit(b~length)))
    end
    when k == "B4" then do
      b = raw~strip
      do while b \== "" & (b~verify("0123456789ABCDEFabcdef") > 0)
        b = self~badField(raw, k, 615, b~subchar(b~verify("0123456789ABCDEFabcdef")))~strip
        raw = b
      end
      if b \== "" then b = b~x2b
      self~store(st, .PlVal~new(b, .PlType~bit(b~length)))
    end
    when k == "P" then do
      pic = it~ptype~pic
      if pic~numeric then do
        v = pic~value(raw)
        do while v == .nil
          extra = .directory~new
          extra~onsource = raw
          extra~onchar = raw~left(1)
          r = self~raiseCond("CONVERSION", 621, "'"raw"' read by P'"pic~spec"' does not fit that picture", extra)
          raw = r~onsource~left(w)
          v = pic~value(raw)
        end
        if pic~isFloat then self~store(st, .PlVal~new(v, .PlType~float("DEC", pic~p)))
        else self~store(st, .PlVal~new(v, .PlType~fixed("DEC", pic~p, pic~q)))
      end
      else self~store(st, .PlVal~new(raw, .PlType~char(w)))
    end
    otherwise
      n = self~fieldNumber(raw, k)
      do while n == .nil
        raw = self~badField(raw, k, self~fieldCode(k, raw, fromString), raw~subchar(self~fieldNumberStop(raw, k)))
        n = self~fieldNumber(raw, k)
      end
      /* without a point in the field, d says where it is taken to stand */
      if it~d \== .nil then if raw~pos(".") = 0 then n = self~scaled(n, -it~d)
      if k == "F" then if it~s \== .nil then n = self~scaled(n, it~s)
      self~store(st, .PlVal~new(n, .PlType~float("DEC", 16)))
  end

/* the place where a field stops being a number that the F or E item can read; 0 if nowhere. */
/* F reads a constant without exponent, E one with or without, and its letter E may be left   */
/* out before a sign. Blanks stand before and after, not inside; a blank F field is zero.     */
::method fieldNumberStop
  use arg raw, k
  len = raw~length
  p = raw~verify(" ")
  if p = 0 then return (k == "F")~?(0, 1)
  if "+-"~pos(raw~subchar(p)) > 0 then p = p + 1
  digits = 0
  point = 0
  do while p <= len
    c = raw~subchar(p)
    if c == "." & point = 0 then point = 1
    else if c~verify("0123456789") = 0 then digits = digits + 1
    else leave
    p = p + 1
  end
  if digits = 0 then return min(p, len)
  if k == "E" & p <= len then if "Ee+-"~pos(raw~subchar(p)) > 0 then do
    if "Ee"~pos(raw~subchar(p)) > 0 then p = p + 1
    if p <= len then if "+-"~pos(raw~subchar(p)) > 0 then p = p + 1
    first = p
    do while p <= len
      if raw~subchar(p)~verify("0123456789") > 0 then leave
      p = p + 1
    end
    if p = first then return min(p, len)
  end
  if p > len then return 0
  rest = raw~verify(" ", "N", p)
  return rest

::method fieldNumber
  use arg raw, k
  if self~fieldNumberStop(raw, k) > 0 then return .nil
  t = raw~strip~upper
  if t == "" then return 0
  at = t~verify("+-", "M", 2)
  if at > 0 then if t~subchar(at - 1) \== "E" then t = t~left(at - 1) || "E" || t~substr(at)
  return t * 1

/* the codes of CONVERSION in an input field: GET STRING and GET FILE have their own */
::method fieldCode
  use arg k, raw, fromString
  if self~dialect~subsetG then do
    /* manual SC09-1156, Appendix D */
    if k == "B" then return 615
    if k == "F" & raw~upper~pos("E") > 0 then return 604
    return 612
  end
  code = (k == "F")~?(603, (k == "E")~?(606, 609))
  if \fromString then code = code + 1
  return code

/* the character that stops a B field: one that is no bit, or a blank between bits */
::method bitStop
  use arg raw
  b = raw~strip
  return b~subchar(b~verify("01"))

::method badField
  use arg raw, k, code, ch
  extra = .directory~new
  extra~onsource = raw
  extra~onchar = ch
  r = self~raiseCond("CONVERSION", code, "'"raw"' read by the" k "format item does not fit it", extra)
  return r~onsource

::method xGET
  use arg s, f
  name = "SYSIN"
  if s~stringE \== .nil then do
    in = .PlInStream~new(self~toChar(self~scalar(self~ev(s~stringE, f))))
    name = "STRING"
  end
  else do
    if s~file == .nil then do
      if self~notAFile then self~mustBeFile("SYSIN", "GET", f)
      self~mustBeStream("SYSIN", "GET")
      in = self~sysin
    end
    else do
      fl = self~getFile(s~file, f)
      if fl~isOpen \= 1 then self~openFile(fl, "INPUT", "STREAM")
      self~mustBeOpen(s, fl)
      in = fl~stream
      name = fl~name
      if in == .nil then self~raiseError(1009, "GET on file" fl~name", which is a" fl~kind "file")
      if \in~isA(.PlInStream) then self~raiseError(1009, "GET on file" fl~name", which is open for OUTPUT")
    end
  end
  from = in~pos
  if s~skipE \== .nil then do
    n = 1
    if s~skipE~isA(.Directory) then n = self~intOf(self~ev(s~skipE, f))
    in~skipLines(n)
  end
  counter = .array~of(0)
  in~count = 0
  if s~mode == "DATA" then do
    self~getData(s, f, in, name)
    if s~copied == 1 then self~copyInput(s, f, in, from)
    return .nil
  end
  do sp over s~specs
    ctx = .directory~new
    ctx~in = in
    ctx~mode = s~mode
    ctx~inString = (s~stringE \== .nil)
    ctx~counter = counter
    ctx~input = 1
    ctx~fileName = name
    if s~mode == "EDIT" then do
      ctx~fmt = sp~fmt
      ctx~stack = .array~new
    end
    self~dataWalk(sp~data, f, ctx)
    if ctx~stop == 1 then leave
  end
  if s~copied == 1 then self~copyInput(s, f, in, from)
  return .nil

/* GET ... COPY: what the statement went over, as it stands in the input (LR, COPY option) */
::method copyInput
  use arg s, f, in, from
  if s~copyFile == .nil then out = self~sysprint
  else do
    fl = self~getFile(s~copyFile, f)
    if fl~name == "SYSPRINT" then out = self~sysprint
    else do
      if fl~isOpen \= 1 then self~openFile(fl, "OUTPUT", "STREAM")
      out = fl~stream
      if \out~isA(.PlOutStream) then self~refuse("FILE", "COPY on file" fl~name", which is not open for stream output")
    end
  end
  out~start
  part = in~text~substr(from, max(0, in~pos - from))
  do while part \== ""
    parse var part line "0A"x rest
    ends = (part~pos("0A"x) > 0)
    out~put(line)
    if ends then out~newline
    part = rest
  end

/* the order of two records by their sort fields */
::class PlSortOrder public
::method init
  expose fields
  use arg fields
::method compare
  expose fields
  use arg a, b
  do i = 1 to fields~items
    x = a[1][i]
    y = b[1][i]
    numeric = "ZD PD FI"~wordPos(fields[i][3]) > 0
    if numeric then c = sign(x - y)
    else c = (x >> y) - (x << y)
    if c \= 0 then do
      if fields[i][4] == "D" then return -c
      return c
    end
  end
  return 0

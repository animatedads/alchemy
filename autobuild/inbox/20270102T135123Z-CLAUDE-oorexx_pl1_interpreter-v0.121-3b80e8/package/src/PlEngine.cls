/* PlEngine.cls - the Rexxmas PL/I interpreter: blocks, statements,          */
/* references, conditions and ON-units, and the doors for looking inside.     */
/* Architecture: Tom Dyer. Code: Claude (Fable 5.2).                          */
/*                                                                            */
/*   e = .PlEngine~new                                                        */
/*   r = e~run(source, input)                                                 */
/*   r["outcome"] is RETURN, REFUSE (code, line, what), CONDITION (name,      */
/*   oncode, line, what) or INTERNAL. output, notes, steps come always.       */
::options digits 80 novalue error
::requires "PlRuntime.cls"
::requires "PlParser.cls"
::requires "PlArith.cls"
::requires "PlStreamIO.cls"
::requires "PlBuiltins.cls"
::requires "PlAddress.cls"
::requires "PlDialect.cls"
::requires "PlSql.cls"
::requires "PlCics.cls"
::requires "PlDli.cls"
::requires "PlRegional.cls"
::requires "PlCheck.cls"
::requires "PlDataBase.cls"
::requires "PlEvent.cls"
::requires "PlJson.cls"

::class PlEngine public inherit PlArith PlStreamIO PlBuiltins PlAddress PlSql PlCics PlDli PlRegional PlCheck PlDataBase PlEvent PlJson
/* A program that runs long makes many short-lived objects, and Rexx looks through all of its     */
/* storage each time the free part is used up. Storage taken once and given back makes that free   */
/* part larger and the searches rarer: about 60 MB, one time in a process, for long programs only. */
::attribute roomStrings class          -- how many strings of 3000 characters; 0: none
::method init class
  expose roomStrings roomMade
  roomStrings = 20000
  roomMade = .false
  forward class (super)
::method room class
  expose roomStrings roomMade
  if roomMade then return
  roomMade = .true
  /* a small machine has no room to lend: where the system says how much is free, a quarter of it is the limit */
  many = roomStrings
  info = .stream~new("/proc/meminfo")
  if info~query("exists") \== "" then do
    do 5 while info~lines > 0
      parse value info~lineIn with word kb .
      if word == "MemAvailable:" then if kb~datatype("W") then many = min(many, kb % 12)
    end
    info~close
  end
  if many < 2000 then return
  held = .array~new
  do i = 1 to many
    held~append("."~copies(3000))
  end

::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"

::attribute dialect unguarded
::attribute ownDialect unguarded private -- what the caller gave, and the copy that *PROCESS changed
::attribute maxSteps unguarded
::attribute twoCodes unguarded private  -- the characters of records are in another code than those of storage (zos and f without EBCDIC records)
::attribute recordRead unguarded        -- a record went into a CHARACTER variable
::attribute quietImage unguarded private -- bytes are looked at, not written
::attribute pairSeen unguarded          -- a CHARACTER variable holds bytes of a record: see recImage
::attribute emptyTurns unguarded private
::attribute checking unguarded     -- .true once a block with a CHECK prefix has been entered
::attribute initHold unguarded
::attribute endSeen unguarded
::attribute lrecl unguarded          -- the length every line of stream input is filled up to with blanks; .nil: what the flavour says (80 for zos and f, 0 for none)
::attribute yyStart unguarded        -- dates: the first year of the window for years of two digits, while a date is read
::attribute addressTaken unguarded   -- ADDR has been used: storage can be reached from outside its block
::attribute endedStorage unguarded   -- the storage that ended with its block, not by FREE
::attribute secsOfDay unguarded      -- dates: the seconds since midnight of the date read last, with its milliseconds
::attribute defaultRules unguarded   -- the DEFAULT statements of the program
::attribute referVals unguarded      -- REFER, while a view is made: the values of the members that hold bounds and lengths; .nil at other times
::attribute referSeen unguarded      -- REFER: (member, value) of each bound and length worked out since it was last emptied
::attribute externals unguarded      -- the EXTERNAL variables of the program, by name
::attribute failAllocate unguarded   -- a door for whoever breaks programs on purpose: n says that n more ALLOCATEs go right and the one after them finds no storage; -1 (as it starts) is off
::attribute maxDepth unguarded
::attribute strictInit unguarded
::attribute parm unguarded            -- PARM of the EXEC statement, for a main procedure with one CHARACTER parameter
::attribute clock unguarded
::attribute listener unguarded
::attribute traceOn unguarded
::attribute members unguarded
::attribute datasets unguarded
::attribute cur unguarded
::attribute condStack unguarded
::attribute files unguarded
::attribute sysprint unguarded
::attribute sysin unguarded
::attribute retcode unguarded
::attribute steps unguarded
::attribute displayed unguarded
::attribute mainFrame unguarded
::attribute commander unguarded      -- host object for CALL of a program that is not in the source
::attribute fileHost unguarded       -- host object that is asked for datasets at OPEN and told at CLOSE
::attribute written unguarded        -- what the program wrote to files that are closed again
::attribute notAFile unguarded       -- SYSPRINT or SYSIN is declared, and perhaps not as a file
::attribute initLeft unguarded       -- INITIAL of an array had values left over
::attribute referHeld unguarded      -- REFER: for storage that ALLOCATE made, (member, name, value) of each
::attribute sourceLines unguarded private -- the text of the program, for notes about its layout
::attribute dbKept unguarded         -- AS/400: files closed in this run, with the numbers of their records
::attribute diskSpecs unguarded      -- the tracks of REGIONAL(2) and (3) files
::attribute keySpecs unguarded       -- where the key lies in the records of a keyed file
::attribute pauseAtStep unguarded    -- stop before this statement (1 is the first); 0 is never
::attribute armAfter unguarded       -- breakpoints and stops count only after this many statements
::attribute waitForInput unguarded   -- an empty SYSIN or a missing reply pauses the program
::attribute replies unguarded        -- the answers of the operator to DISPLAY ... REPLY, in order
::attribute pauseAfter unguarded
::attribute plainView unguarded      -- .true: the view just made can be kept (viewOf)
::attribute contexts unguarded       -- names used where only a pointer or an area can stand
::attribute formats unguarded        -- label to format list, of the FORMAT statements
::attribute elemAt unguarded         -- in an array assignment: the number of the element being worked out, else 0
::attribute elemDims unguarded       -- that array or structure itself: what it meets must have its bounds and its shape
::attribute entryVars unguarded      -- .true once an ENTRY variable has been made
::attribute descsSeen unguarded      -- .true once a declaration ENTRY(...) with a list has been met
::attribute elemCount unguarded
::attribute allocs unguarded         -- based storage that was allocated, for the check at the end
::attribute poisonAt unguarded       -- the step number of the assignment being worked out
::attribute lostQuotient unguarded   -- a FIXED BINARY quotient of this assignment that lost its fraction, or ''
::attribute poison unguarded         -- what went wrong in it, when an ON-unit came back to an arithmetic fault
::attribute addrOf unguarded         -- the made-up address of each piece of storage a pointer was stored to as bytes
::attribute addrBack unguarded       -- the storage at each such address
::attribute addrTops unguarded       -- (address, size, storage) of each level-1 variable that has an address, in order
::attribute leafMaps unguarded       -- for each storage a pointer was moved in: its elements and where each begins
::attribute heap unguarded           -- the storage that the function ALLOCATE made
::attribute autoStore unguarded      -- for a block: the storage that the function AUTOMATIC made in it
::attribute holesSeen unguarded      -- some string or COMPLEX variable has had only a part of it assigned
::attribute partSeen unguarded       -- some variable has bytes with a value and bytes without, or lies partly outside
::attribute nameTable unguarded      -- the built-in names
::attribute randomSeed unguarded     -- RANDOM: the seed of the last call
::attribute addrNext unguarded
::attribute allocDepth unguarded     -- above 0 while the members of a structure are being made
::attribute isubs unguarded          -- the subscripts that 1SUB, 2SUB ... stand for, or .nil
::attribute unionHold unguarded      -- above 0 while the bytes of a UNION and its members are brought together
::attribute storageView unguarded    -- .true while bytes of storage, not of a record, are wanted
::attribute margins unguarded        -- (left, right) columns of the source, as MARGINS(2,72); .nil is all

::attribute library unguarded     -- the programs that FETCH may load: name (upper case) to source
::attribute libraryDir unguarded  -- and a folder of NAME.pli files; '' is none
::attribute modules unguarded     -- the load modules now in storage
::attribute moduleLines unguarded
::attribute unitSpan unguarded
::attribute areaTarget unguarded  -- the name of the area that is assigned to, for ONAREA
::method init
  expose dialect maxSteps maxDepth strictInit clock listener traceOn members datasets watchNames injections commander fileHost written keySpecs margins,
         pauseAtStep armAfter waitForInput replies pauseAfter breaks stopChanges stopConds
  commander = .nil
  fileHost = .nil
  self~sqlHost = .nil
  self~cicsHost = .nil
  self~dliHost = .nil
  self~dliBegin
  self~twoCodes = .false
  self~pairSeen = .false
  self~quietImage = .false
  self~recordRead = .false
  self~cicsArea = .nil
  self~cicsBegin
  self~sqlBegin(.directory~new)
  keySpecs = .directory~new
  self~diskSpecs = .directory~new
  self~dbKept = .directory~new
  margins = .nil
  self~storageView = .false
  self~unionHold = 0
  self~isubs = .nil
  self~allocDepth = 0
  self~addrOf = .IdentityTable~new
  self~addrBack = .directory~new
  self~addrNext = 1048576
  self~nameTable = self~makeNameTable
  self~eventsBegin
  self~datesOn = .false
  self~elemAt = 0
  self~poisonAt = -1
  self~poison = .nil
  self~lostQuotient = ""
  self~elemAt = 0
  self~elemCount = 0
  self~descsSeen = .false
  self~entryVars = .false
  self~elemDims = .nil
  self~formats = .directory~new
  self~areaTarget = ""
  self~library = .directory~new
  self~libraryDir = ""
  pauseAtStep = 0
  armAfter = -1
  waitForInput = .false
  replies = .array~new
  pauseAfter = ""
  breaks = .directory~new
  stopChanges = .directory~new
  stopConds = .directory~new
  written = .directory~new
  dialect = .PlDialect~new
  maxSteps = 5000000
  self~emptyTurns = 0
  self~checking = .false
  self~checkPuts = .nil
  self~addressTaken = .false
  self~endedStorage = .IdentityTable~new
  self~initHold = 0
  self~endSeen = .directory~new
  self~lrecl = .nil
  self~defaultRules = .array~new
  self~referVals = .nil
  self~referSeen = .array~new
  self~externals = .directory~new
  self~failAllocate = -1
  maxDepth = 20000
  strictInit = .true
  self~parm = .nil
  self~ownDialect = .nil
  clock = "20000101000000000"
  listener = .nil
  traceOn = .false
  members = .directory~new
  datasets = .directory~new
  watchNames = .directory~new
  injections = .directory~new

/* ------------------------------------------------- doors for the bench */
::method watch
  expose watchNames
  use arg name
  watchNames[name~upper] = 1

/* a source with *PROCESS changed a copy of the flavour; a flavour that the caller has set since stays */
::method dialectBack
  expose dialect
  if self~ownDialect~isA(.Array) then if dialect == self~ownDialect[2] then dialect = self~ownDialect[1]
  self~ownDialect = .nil

/* a fetched module is compiled by itself; only the signs of its source are taken from its *PROCESS */
::method moduleOptions
  expose dialect
  use arg line
  if line~upper~pos("CHAR48") > 0 then dialect~char48 = .true
  else self~note("MODULE_OPTIONS", "a fetched module has compiler options of its own:" line~strip". They are not taken; it runs with those of the program")

/* the *PROCESS lines at the head of a source: blank lines and comments may stand between them */
::method processLines
  use arg source
  found = .array~new
  inComment = .false
  do line over source~makeArray("0A"x)
    if \inComment then do
      u = line~left(8)~upper
      if u == "*PROCESS" | u == "%PROCESS" then do
        found~append(line)
        iterate
      end
    end
    /* what is left of the line when its comments are out */
    rest = line
    do forever
      if inComment then do
        at = rest~pos("*/")
        if at = 0 then leave
        rest = rest~substr(at + 2)
        inComment = .false
      end
      rest = rest~strip
      if rest~left(2) \== "/*" then leave
      rest = rest~substr(3)
      inComment = .true
    end
    if \inComment then if rest \== "" then leave
  end
  return found

/* old source is card images: text in some columns, sequence numbers after. */
/* Lines are kept, so line numbers stay those of the file.                    */
::method cardImage
  expose margins dialect
  use arg source, ofModule = .false
  if source~isA(.Array) then source = source~makeString("L", "0A"x)
  m = margins
  if \ofModule then dialect~memberMargins = .nil
  options = self~processLines(source)
  do line over options
    if ofModule then self~moduleOptions(line)
    else do
      /* the options are those of this source: the next one starts with what the caller gave */
      if \self~ownDialect~isA(.Array) then do
        self~ownDialect = .array~of(dialect, dialect~copy)
        dialect = self~ownDialect[2]
        dialect~optionNotes = dialect~optionNotes~copy
      end
      dialect~compilerOptions(line~strip~substr(9))
    end
  end
  /* the program can say its own margins: *PROCESS MARGINS(2,72); */
  if m == .nil then do line over options
    parse upper var line "MARGINS(" l "," r ")" rest
    l = l~strip
    r = r~strip~word(1)
    if l~datatype("W") & r~datatype("W") then m = .array~of(l, r)
  end
  if m == .nil then do
    if source~upper~pos("PROCESS") = 0 then return source
    out = .mutableBuffer~new
    do line over source~makeArray("0A"x)
      u = line~left(8)~upper
      if u == "*PROCESS" | u == "%PROCESS" then line = ""
      out~append(line, "0A"x)
    end
    return out~string
  end
  l = m[1]
  w = m[2] - l + 1
  if \ofModule then dialect~memberMargins = m
  out = .mutableBuffer~new
  do line over source~makeArray("0A"x)
    u = line~left(8)~upper
    if u == "*PROCESS" | u == "%PROCESS" then line = ""
    else line = line~substr(l, w)
    out~append(line, "0A"x)
  end
  return out~string

/* does the source look like card images with sequence numbers in 73 to 80 */
::method looksLikeCards
  use arg source
  n = 0
  seq = 0
  do line over source~makeArray("0A"x)
    if line~strip == "" then iterate
    n = n + 1
    t = line~substr(73, 8)
    if t~strip \== "" & t~verify("0123456789 ") = 0 then seq = seq + 1
  end
  if n = 0 then return .false
  return seq * 2 > n

/* pause before the statement on a line; occurrence 0 = every time it is reached */
::method breakAt
  expose breaks
  use arg line, occurrence = 0
  breaks[line] = occurrence

::method clearBreaks
  expose breaks stopChanges stopConds
  breaks = .directory~new
  stopChanges = .directory~new
  stopConds = .directory~new

/* pause after the statement that changes a variable */
::method stopOnChange
  expose stopChanges
  use arg name
  stopChanges[name~upper] = 1

/* pause where a condition is raised, before any ON-unit runs; * is every condition */
::method stopOnCondition
  expose stopConds
  use arg name
  stopConds[name~upper] = 1

/* stop the run here: outcome PAUSED. notRun says the statement in hand was not carried out */
::method pause
  expose ending steps cur
  use arg why, line, notRun = .true
  if notRun then steps = steps - 1
  ending = .directory~new
  ending~outcome = "PAUSED"
  ending~why = why
  ending~line = line
  raise syntax 98.900 array("PLEND")

/* say where the key lies in the records of a keyed file: first byte, length;  */
/* fields is an array with the length of each field of the key, for AS/400 PL/I */
::method keyed
  expose keySpecs
  use arg name, start, length, fields = .nil
  keySpecs[name~upper] = .array~of(start, length, fields)

/* say how a REGIONAL(2) or (3) file lies on its disk: length of the recorded key, records on a track,   */
/* tracks, and LIMCT, which is 0 when the DD statement has none. The answer: "" or what is wrong         */
::method regional
  use arg name, keyLen, per, tracks, limct = 0
  do one over .array~of(keyLen, per, tracks, limct)
    if \one~datatype("W") then return "'"one"' is not a whole number"
  end
  if keyLen < 1 | keyLen > 255 then return "the recorded key has 1 to 255 characters, not" keyLen
  if per < 1 | tracks < 1 | tracks > 32768 | limct < 0 then return "1 or more records on a track, 1 to 32768 tracks, LIMCT 0 or more"
  if per * tracks > 2000000 then return "more than 2000000 records"
  d = .directory~new
  d~keyLen = keyLen
  d~per = per
  d~tracks = tracks
  d~limct = limct
  self~diskSpecs[name~upper] = d
  return ""

/* run PL/I statements just before the statement on a line; occurrence 0 = every time */
::method injectAt
  expose injections
  use arg line, text, occurrence = 0
  it = .directory~new
  it~text = text
  it~occurrence = occurrence
  it~hits = 0
  it~stmts = .nil
  if injections[line] == .nil then injections[line] = .array~new
  injections[line]~append(it)

/* the value of a variable as text, seen from a frame (default: where the program is) */
::method inspect
  expose cur
  use arg name, f = .nil
  if f == .nil then f = cur
  if f == .nil then return "?"
  /* who looks must not end the program: a member behind a pointer without a value is ? too */
  signal on syntax name lookTrap
  thing = self~lookup(f, name~upper)
  if thing == .nil then thing = self~findMember(f, name~upper, .nil)
  if thing == .nil then return "?"
  return self~describe(thing)
lookTrap:
  why = condition("A")
  if why \== .nil then if why~items > 0 then if why[1] == "PLREFUSE" then return "?"
  raise propagate

::method varsOf
  use arg f
  d = .directory~new
  do name over f~vars~allIndexes
    thing = f~vars[name]
    if thing~isA(.PlVar) | thing~isA(.PlArray) | thing~isA(.PlStruct) then d[name] = self~describe(thing)
  end
  return d

::method describe
  use arg st
  select
    when st~isA(.PlVar) then do
      if st~freed = 1 then return "(freed)"
      if st~unionOf \== .nil then self~refreshUnion(st)
      if st~bad \== .nil then return "(bad bytes X'"st~bad"')"
      v = st~v
      if v == .nil then return "?"
      k = st~t~kind
      select
        when k == "CHAR" then return "'"v"'"
        when k == "BIT" then return "'"v"'B"
        when k == "PIC" then do
          if st~t~pic~numeric then return self~plain(v) "('"st~t~pic~edit(v)"')"
          return "'"v"'"
        end
        when k == "FIXED" | k == "FLOAT" then return self~plain(v)
        when k == "ORD" then return st~t~ordSet~names[st~t~ordSet~place(v)]
        when k == "CPLX" then return self~plain(v~word(1)) || (v~word(2) < 0)~?("", "+") || self~plain(v~word(2))"I"
        when k == "PTR" then do
          if v~isA(.String) then return v
          return "->" || v~name
        end
        when k == "LABEL" | k == "ENTRY" | k == "FILE" then do
          if v~isA(.String) then return "NULL"
          return v~name
        end
        otherwise return "?"
      end
    end
    when st~isA(.PlArray) then do
      s = ""
      n = 0
      do c over st~cells
        n = n + 1
        if n > 24 then do
          s = s", ..."
          leave
        end
        if n > 1 then s = s", "
        s = s || self~describe(c)
      end
      return "("s")"
    end
    when st~isA(.PlStruct) then do
      s = ""
      do n over st~names
        if s \== "" then s = s"; "
        s = s || n"="self~describe(st~kids[n])
      end
      return "{"s"}"
    end
    when st~isA(.PlBased) then return "(BASED)"
    when st~isA(.PlCtl) then do
      if st~stack~items = 0 then return "(CONTROLLED, not allocated)"
      return self~describe(st~stack[st~stack~items])
    end
    otherwise return "?"
  end

/* ---------------------------------------------------------------- run */
::method run
  expose dialect members datasets cur condStack files sysprint sysin retcode steps displayed mainFrame,
         notes noteIndex pending ending statics ctls coverage traceLines watchLog allocs finishing injecting input written mainArgs,
         pauseAfter breakHits replyAt anyBreaks breaks margins rawSource
  use arg source, input = "", args = .nil
  rawSource = ""
  anyBreaks = (breaks~items > 0)
  pauseAfter = ""
  breakHits = .directory~new
  replyAt = 0
  if source~isA(.Array) then source = source~makeString("L", "0A"x)
  rawSource = source
  self~storageView = .false
  self~unionHold = 0
  self~isubs = .nil
  self~allocDepth = 0
  self~poisonAt = -1
  self~poison = .nil
  self~lostQuotient = ""
  self~dialectBack
  source = self~cardImage(source)
  self~sourceLines = source~makeArray("0A"x)
  written = .directory~new
  self~dbKept = .directory~new
  self~referHeld = .IdentityTable~new
  self~datesOn = .false
  self~eventsBegin
  self~nameTable = self~makeNameTable(dialect~name)
  self~notAFile = .false
  mainArgs = .nil
  steps = 0
  self~emptyTurns = 0
  self~checking = .false
  self~checkPuts = .nil
  notes = .array~new
  noteIndex = .directory~new
  cur = .nil
  pending = .nil
  ending = .nil
  condStack = .array~new
  statics = .IdentityTable~new
  ctls = .IdentityTable~new
  files = .directory~new
  coverage = .directory~new
  traceLines = .array~new
  watchLog = .array~new
  allocs = .array~new
  self~addrOf = .IdentityTable~new
  self~addrBack = .directory~new
  self~addrNext = 1048576
  self~addrTops = .array~new
  self~leafMaps = .IdentityTable~new
  self~heap = .IdentityTable~new
  self~autoStore = .IdentityTable~new
  self~randomSeed = 1
  self~partSeen = .false
  self~holesSeen = .false
  displayed = .array~new
  retcode = 0
  finishing = .false
  injecting = .false
  mainFrame = .nil
  sysprint = .PlOutStream~new("SYSPRINT", 1)
  sysin = .PlInStream~new(self~inputImage(input))
  signal on syntax name topTrap
  parser = .PlParser~new(source, members, dialect)
  prog = parser~program
  self~arithBegin
  self~sqlBegin(parser~sqlCursors)
  self~cicsBegin
  self~dliBegin
  self~twoCodes = (self~dialect~toRecord("A") \== self~dialect~toStorage("A"))
  self~pairSeen = .false
  self~quietImage = .false
  self~recordRead = .false
  self~formats = prog~formats
  self~contexts = prog~contexts
  self~defaultRules = prog~defaultRules
  if prog~preNotes \== .nil then do pn over prog~preNotes
    self~noteAt(pn[1], (pn~hasIndex(3))~?(pn[3], "PREPROCESSOR_NOTE"), pn[2])
  end
  do w over dialect~optionNotes
    self~noteAt(1, "OPTION_NOT_TAKEN", "the compiler option" w "can change what this program does, and is not taken here")
  end
  g = .PlFrame~new(prog, .nil, .nil)
  g~enabled = .directory~new
  do c over dialect~enabledAtStart~makeArray(" ")
    g~enabled[c] = 1
  end
  mainProc = .nil
  do pr over prog~procs
    do pn over pr~names
      if prog~pkg == .nil then g~vars[pn] = .PlEntry~new(pr, g, pn)
    end
    if pr~main = 1 & mainProc == .nil then mainProc = pr
  end
  self~modules = .directory~new
  self~moduleLines = 0
  self~unitSpan = max(10000, source~countStr("0A"x) % 10000 * 10000 + 10000)
  self~nameFetchables(prog, g)
  if mainProc == .nil then do
    mainProc = prog~procs[1]
    self~noteAt(mainProc~line, "NO_MAIN", "no procedure has OPTIONS(MAIN); the first one," mainProc~names[1]", is run")
  end
  top = g
  if prog~pkg \== .nil then top = self~openPackage(prog~pkg, g, mainProc)
  cur = g
  if args == .nil then args = self~cicsArgs(mainProc)
  if args == .nil then if self~dliHost \== .nil then args = self~dliArgs(mainProc)
  if args == .nil then args = self~noParm(mainProc)
  if args == .nil & mainProc~params~items > 0 then do
    what = mainProc~names[1] "is run as the main procedure, has" mainProc~params~items "parameter(s), and nothing here gives them a value."
    if source~caselessPos("EXEC CICS") > 0 then what = what "The source has EXEC CICS: a CICS program is run with --cics REGION --program NAME=FILE, or with e~cics"
    else if mainProc~main \== 1 then what = what "No procedure of the source has OPTIONS(MAIN): a source of subroutines is given together with the one that calls them, as in pl1 MAIN.pli SUB.pli"
    else what = what "What can be given is one CHARACTER parameter (--parm), the COMMAREA of CICS (--cics) and the PCBs of IMS"
    self~refuse("ARGUMENTS", what)
  end
  r = self~invoke(top~vars[mainProc~names[1]], .array~new, g, args)
  if r \== .nil then if r~kind == "GOTO" & r~val \== .nil then self~refuseAt(r~val, "GOTO", "GO TO" r~name": the block that holds this label is no longer active")
  if r \== .nil then if r~kind \== "RETURN" then self~refuse("GOTO", "a" r~kind r~name "left the main procedure with nowhere to go")
  if r \== .nil then if r~val \== .nil then self~note("VALUE_DROPPED", "the main procedure returns a value, which a main procedure cannot: the value is dropped (CALL PLIRETC sets the return code)")
  self~raiseFinish
  return self~outcome("RETURN", .nil)
topTrap:
  co = condition("O")
  a = condition("A")
  tag = ""
  if a \== .nil then if a~items > 0 then tag = a[1]
  select
    when co~code == 98.900 & tag == "PLREFUSE" then do
      d = .directory~new
      d~code = a[2]
      d~line = a[3]
      d~what = a[4]
      if d~code == "SYNTAX" & margins == .nil then if self~looksLikeCards(rawSource) then,
        d~what = d~what". The source looks like card images with sequence numbers in columns 73 to 80: set e~margins = .array~of(2, 72), or --margins 2,72"
      return self~outcome("REFUSE", d)
    end
    when co~code == 98.900 & tag == "PLEND" then return self~outcome(ending~outcome, ending)
    when co~code == 11.1 | co~rc = 11 then do
      /* the calls of the program are calls of this interpreter: its own stack is the limit */
      d = .directory~new
      d~code = "DEPTH"
      d~line = (cur == .nil)~?(1, 0)
      if cur \== .nil then d~line = cur~line
      deep = "the text is nested too"
      if cur \== .nil then deep = "procedures and blocks are nested" cur~depth
      d~what = deep "deep and the stack of this interpreter is used up. A recursion without an end comes to this; for one that has an end, give Rexx a larger stack (ulimit -s unlimited, before the command)"
      return self~outcome("REFUSE", d)
    end
    when co~code == 98.900 & tag == "PLJUMP" then do
      d = .directory~new
      d~code = "GOTO"
      d~line = 0
      d~what = "GO TO reached a label whose block is no longer active"
      return self~outcome("REFUSE", d)
    end
    otherwise
      say "PlEngine: internal error rc="co~rc "sigl="sigl "condition("condition("C")")" condition("D")
      d = .directory~new
      d~code = "INTERNAL"
      d~line = 0
      if cur \== .nil then d~line = cur~line
      d~what = "the interpreter itself failed: Rexx error" co~code co~message "at line" co~position "of" co~program~substr(co~program~lastPos("/") + 1)
      d~traceback = co~traceback
      return self~outcome("INTERNAL", d)
  end

::method outcome
  expose dialect cur files sysprint retcode steps displayed mainFrame notes coverage traceLines watchLog allocs written mainArgs
  use arg what, d
  do fn over files~allIndexes
    fl = files[fn]
    if fl~isOpen = 1 & fl~stream \== sysprint & (fl~stream == .nil | fl~stream \== self~sysin) then self~closeFile(fl, what)
  end
  if what \== "PAUSED" then self~dbLeftOpen
  r = .directory~new
  r["outcome"] = what
  if d \== .nil then do key over d~allIndexes
    if key \== "OUTCOME" then r[key~lower] = d[key]
  end
  r["output"] = sysprint~text
  r["steps"] = steps
  r["sql"] = self~sqlLog
  r["dli"] = self~dliLog
  r["messages"] = self~dliSent(r["outcome"] == "RETURN")
  r["retcode"] = retcode
  r["flavour"] = dialect~name
  r["display"] = displayed
  r["coverage"] = coverage
  r["trace"] = traceLines
  r["watch"] = watchLog
  if what == "RETURN" then do st over allocs
    if st~freed \= 1 then self~noteAt(0, "NOT_FREED", "storage allocated for" st~name "was never freed")
  end
  ns = .array~new
  do n over notes
    t = n~code "line" n~line":" n~what
    if n~line = 0 then t = n~code":" n~what
    if n~count > 1 then t = t "("n~count "times)"
    ns~append(t)
  end
  r["notes"] = ns
  fs = .directory~new
  do fn over written~allIndexes
    fs[fn] = written[fn]
  end
  av = .array~new
  if mainArgs \== .nil then do st over mainArgs
    if st~v == .nil | st~bad \== .nil then av~append("")
    else av~append(self~hostText(.PlVal~new(st~v, st~t)))
  end
  r["args"] = av
  r["files"] = fs
  calls = .array~new
  g = cur
  do while g \== .nil
    if g~parent \== .nil then calls~append(g~procName "line" g~line || (g~isOnUnit = 1)~?(" (ON-unit)", ""))
    g = g~caller
  end
  r["calls"] = calls
  r["vars"] = .directory~new
  if mainFrame \== .nil then r["vars"] = self~varsOf(mainFrame)
  frames = .array~new
  g = cur
  do while g \== .nil
    if g~parent \== .nil then do
      fr = .directory~new
      fr["procedure"] = g~procName
      fr["line"] = g~line
      fr["block"] = (g~isOnUnit = 1)~?("ON-unit", g~block~kind)
      fr["vars"] = self~varsOf(g)
      frames~append(fr)
    end
    g = g~caller
  end
  r["frames"] = frames
  return r

::method refuse
  expose cur
  use arg code, what
  line = 0
  if cur \== .nil then line = cur~line
  raise syntax 98.900 array("PLREFUSE", code, line, what)

::method refuseAt
  use arg line, code, what
  raise syntax 98.900 array("PLREFUSE", code, line, what)

::method note
  expose cur
  use arg code, what
  line = 0
  if cur \== .nil then line = cur~line
  self~noteAt(line, code, what)

::method noteAt
  expose notes noteIndex
  use arg line, code, what
  key = code line
  /* of a declaration: several variables of one line have each their own */
  if code == "NOT_IN_F" then key = key what
  n = noteIndex[key]
  if n == .nil then do
    n = .directory~new
    n~code = code
    n~line = line
    n~what = what
    n~count = 0
    noteIndex[key] = n
    notes~append(n)
  end
  n~count = n~count + 1

::method isEnabled
  expose cur
  use arg name
  if cur == .nil then return .false
  return cur~enabled[name] == 1

/* ------------------------------------------------------------- blocks */
::method prepareBlock
  use arg block
  if block~prepared == 1 then return
  block~decls = .array~new
  block~labelNames = .array~new
  block~formatLists = .directory~new
  block~procs = .array~new
  block~ordSets = .array~new
  block~freezes = .array~new
  block~declMap = .directory~new
  block~memberIndex = .directory~new
  if block~kind \== "ON" then self~walk(block~body, block)
  do d over block~decls
    block~declMap[d~name] = d
    if d~name == "SYSPRINT" | d~name == "SYSIN" then if d~fileAttr \== 1 then self~notAFile = .true
    if d~bareBefore \== .nil then,
      self~noteAt(d~line, "DECLARED_BARE", d~name "is declared with no attribute of its own: those of" d~bareBefore", which stands behind it, are not for it, and it gets what its first letter says. For both write DECLARE ("d~name"," d~bareBefore") ...")
    /* where LIKE stands, the members are not known yet: see expandLikes */
    if self~hasLike(d) then iterate
    if d~kids \== .nil & d~structType == .nil then self~indexMembers(block, d, .array~of(d~name))
  end
  if self~dialect~constantMustFit then self~checkConstants(block~body, block)
  self~checkNames(block)
  do d over block~decls
    self~checkExtents(block, d, d)
    if d~stg == "BASED" & d~kids \== .nil then do
      fields = .array~new
      self~fieldsOf(d, fields)
      do i = 1 to fields~items - 1
        x = fields[i]
        names = .set~new
        if x~dims \== .nil then do b over x~dims
          if b~refer == .nil & b~hi \== .nil then self~namesIn(b~hi, names)
        end
        if x~lenRefer == .nil & x~lenE \== .nil then self~namesIn(x~lenE, names)
        do nm over names
          o = block~declMap[nm]
          if o \== .nil then if o~value \== .nil then iterate
          self~noteAt(d~line, "EXTENT_WITHOUT_REFER", x~name "of" d~name "has" nm "in its bound or length, is not the last field of a BASED structure and has no REFER: the manual calls it invalid. Each reference works out the places anew here, and a changed" nm "moves all fields behind it")
        end
      end
    end
  end
  block~prepared = 1

/* Bounds, lengths and first values that need another AUTOMATIC variable of the same block: */
/* the order in which they get storage and values is not laid down. And no * for BASED.       */
::method checkExtents
  use arg block, d, top
  names = .set~new
  if d~dims \== .nil then do b over d~dims
    if b~star == 1 & top~stg == "BASED" then self~refuseAt(top~line, "DECLARE", d~name "is BASED and has * for a bound: BASED storage has no extents of its own to take it from (LR, BASED attribute)")
    if b~hi \== .nil then self~namesIn(b~hi, names)
    if b~lo \== .nil then self~namesIn(b~lo, names)
  end
  if d~lenE \== .nil then self~namesIn(d~lenE, names)
  if d~initList \== .nil then self~namesIn(d~initList, names)
  if d~kids \== .nil then do k over d~kids
    self~checkExtents(block, k, top)
  end
  if top~stg \== .nil & top~stg \== "AUTO" then return
  do n over names
    o = block~declMap[n]
    if o == .nil | o == top then iterate
    if o~stg \== .nil & o~stg \== "AUTO" then iterate
    if o~ext == 1 | o~builtin == 1 | o~value \== .nil | o~defRef \== .nil then iterate
    if o~initList == .nil & o~initCall == .nil then iterate
    self~noteAt(top~line, "AUTO_DEPENDS", "a bound, a length or the INITIAL of" d~name "uses" n", which is an AUTOMATIC variable of the same block: the manual forbids that, as the order is not laid down. Here they are made in the order of the DECLAREs, and one that is needed sooner is made then. Make" n "STATIC, or declare" d~name "in a block inside")
  end

/* the fields of a structure, in order */
::method fieldsOf
  use arg d, fields
  if d~kids == .nil then fields~append(d)
  else do k over d~kids
    self~fieldsOf(k, fields)
  end

/* the names in an expression, or in a list of them */
::method namesIn
  use arg e, names
  if e~isA(.Array) then do
    do x over e
      if x \== .nil then self~namesIn(x, names)
    end
    return
  end
  if \e~isA(.Directory) then return
  if e~kind == "REF" then do pt over e~parts
    if pt~name \== .nil & e~parts~items = 1 then names~put(pt~name)
    /* the address and the shape of a variable do not hang on its value */
    if pt~args \== .nil then if "ADDR ADDRDATA SIZE STORAGE STG CURRENTSIZE CSTG HBOUND LBOUND DIM DIMENSION MAXLENGTH"~wordPos(pt~name) = 0 then self~namesIn(pt~args, names)
  end
  do key over .array~of("LHS", "RHS", "ARG", "E", "VAL", "REP", "LIST", "EXPR", "FACTOR", "SUB")
    if e[key] \== .nil then self~namesIn(e[key], names)
  end

/* a label or an internal procedure in a DECLARE of the same block: LR, Explicit declaration, */
/* note 1, and AS/400 manual p. 12-4. Programs for PL/I (F) did it with ENTRY                 */
::method declaredToo
  use arg block, name, what
  d = block~declMap[name]
  if d == .nil then return
  if self~dialect~name == "f" then return
  self~refuseAt(d~line, "DECLARE", name "is declared and is also the name of" what "in this block: standing there declares it already, and naming it in a DECLARE is invalid (LR, Explicit declaration, note 1)")

/* one name, one meaning: a label or a procedure is there once in a block, and a parameter */
/* has no storage of its own (LR, PARAMETER attribute)                                     */
::method checkNames
  use arg block
  seen = .set~new
  do l over block~labelNames
    self~declaredToo(block, l, "a label")
    if seen~hasIndex(l) then self~refuseAt(block~line, "DECLARE", "the label" l "stands twice in the block that begins here")
    seen~put(l)
  end
  do pr over block~procs
    names = pr~names~copy
    do en over pr~body
      if en~kind == "ENTRYPT" then names~appendAll(en~names)
    end
    do l over names
      self~declaredToo(block, l, "a procedure")
      if seen~hasIndex(l) then self~refuseAt(pr~line, "DECLARE", l "is the name of two procedures, or of a procedure and a label, in the same block")
      seen~put(l)
    end
  end
  if block~kind \== "PACKAGE" then do pr over block~procs
    if pr~main = 1 then self~refuseAt(pr~line, "MAIN", pr~names[1] "has OPTIONS(MAIN) and stands inside another block: only an external procedure can be the main one")
  end
  if block~kind \== "PROC" then return
  twice = .set~new
  do pn over block~params
    if twice~hasIndex(pn) then self~refuseAt(block~line, "DECLARE", "the parameter" pn "stands twice in the list of" block~names[1])
    twice~put(pn)
  end
  do pn over block~params
    d = block~declMap[pn]
    if d == .nil then iterate
    if d~stg \== .nil & d~stg \== "CTL" then self~refuseAt(d~line, "DECLARE", pn "is a parameter and is declared" d~stg": a parameter has no storage class but CONTROLLED (LR, PARAMETER attribute)")
    if d~ext == 1 then self~refuseAt(d~line, "DECLARE", pn "is a parameter and is declared EXTERNAL: a parameter is always INTERNAL (LR, PARAMETER attribute)")
    if d~stg \== "CTL" then if d~initList \== .nil | d~initCall \== .nil then self~refuseAt(d~line, "DECLARE", pn "is a parameter and has INITIAL: its value is that of the argument. Only a CONTROLLED parameter can have INITIAL")
  end

/* lengths, bounds and INITIAL values of STATIC variables are known before the program runs */
::method staticConstants
  use arg d, f
  list = .array~new
  self~openExtents(d, list)
  do pair over list
    self~onlyConstants(pair[1], f, pair[2], "the bounds and the length of a STATIC variable are an expression that")
  end
  self~staticInit(d, f)

::method staticInit
  use arg d, f
  if d~initList \== .nil then self~staticItems(d~initList, f, d~name)
  if d~kids \== .nil & d~structType == .nil then do k over d~kids
    self~staticInit(k, f)
  end

::method staticItems
  use arg list, f, name
  do it over list
    if it~factor \== .nil then self~onlyConstants(it~factor, f, name, "an iteration factor of a STATIC variable")
    if it~sub \== .nil then self~staticItems(it~sub, f, name)
    if it~expr == .nil then iterate
    /* an address, a label, an entry or a file is known too; only the value of a variable is not */
    x = it~expr
    if x~kind == "REF" then do
      if x~ptr \== .nil | x~parts~items > 1 then iterate
      thing = self~lookup(f, x~parts[1]~name)
      if \thing~isA(.PlVar) then iterate
    end
    else if "BIN UN PAREN"~wordPos(x~kind) = 0 then iterate
    self~onlyConstants(x, f, name, "the INITIAL value of a STATIC variable")
  end

::method hasLike
  use arg d
  if d~like \== .nil then return .true
  if d~kids == .nil then return .false
  do k over d~kids
    if self~hasLike(k) then return .true
  end
  return .false

/* LIKE gives its members when the block is first entered, before any name is looked up: they are */
/* names of this block like those that are written out                                           */
::method expandLikes
  use arg block, nf
  block~liked = 1
  do d over block~decls
    if \self~hasLike(d) then iterate
    self~likeBelow(d, nf)
    if d~kids \== .nil & d~structType == .nil then self~indexMembers(block, d, .array~of(d~name))
  end

::method likeBelow
  use arg d, nf
  if d~like \== .nil then do
    self~applyLike(d, nf)
    return
  end
  if d~kids \== .nil then do k over d~kids
    self~likeBelow(k, nf)
  end

/* PL/I (F) does not compile X = 12345 when X is FIXED DECIMAL(3): message   */
/* IEM1804I, witnessed (REQ-00016563). Looked for where the variable is      */
/* declared in the block of the statement, and the statement is the plain    */
/* assignment of a decimal constant.                                         */
::method checkConstants
  use arg list, block
  do s over list
    k = s~kind
    select
      when k == "ASSIGN" then do
        if s~byName == 1 | s~targets~items \= 1 then iterate
        tg = s~targets[1]
        r = s~rhs
        if tg~kind \== "REF" | r~kind \== "NUM" then iterate
        if tg~ptr \== .nil | tg~parts~items \= 1 then iterate
        if r~scale \== "FIXED" | r~base \== "DEC" then iterate
        d = block~declMap[tg~parts[1]~name]
        if d == .nil then iterate
        if d~pic \== .nil | d~str \== .nil | d~kids \== .nil then iterate
        t = self~typeOf(d, .nil)
        if t~kind \== "FIXED" then iterate
        if t~base \== "DEC" then iterate
        whole = r~val~abs~trunc
        digits = whole~length
        if whole = 0 then digits = 0
        if digits > t~p - t~q then self~refuseAt(s~line, "FLAVOUR", "the constant" r~val "has" digits "digits before the point and" d~name "is" t~text", which holds" (t~p - t~q)": PL/I (F) does not compile this (IEM1804I). The compilers after it compile it and lose the high digits when it runs")
      end
      when k == "GROUP" | k == "LOOP" then self~checkConstants(s~body, block)
      when k == "IF" then do
        self~checkConstants(.array~of(s~thenS), block)
        if s~elseS \== .nil then self~checkConstants(.array~of(s~elseS), block)
      end
      when k == "SELECT" then do
        do w over s~whens
          self~checkConstants(.array~of(w~body), block)
        end
        if s~other \== .nil then self~checkConstants(.array~of(s~other), block)
      end
      otherwise nop
    end
  end

::method indexMembers
  use arg block, d, path
  do k over d~kids
    kp = path~copy
    kp~append(k~name)
    if block~memberIndex[k~name] == .nil then block~memberIndex[k~name] = .array~new
    block~memberIndex[k~name]~append(kp)
    if k~kids \== .nil & k~structType == .nil then self~indexMembers(block, k, kp)
  end

/* IF a THEN IF b THEN x; ELSE y; - the ELSE belongs to the IF b. It is noted    */
/* when the ELSE stands under the outer IF, which has none of its own, and the   */
/* inner IF stands further to the right: then the layout says something else     */
::method danglingElse
  expose sourceLines
  use arg s
  if s~elseS \== .nil then return
  inner = s~thenS
  if inner~kind \== "IF" then return
  outerText = sourceLines[s~line]
  if outerText == .nil then return
  col = outerText~verify(" ")
  do while inner~kind == "IF"
    if inner~elseLine \== .nil & inner~line \= s~line then do
      e = sourceLines[inner~elseLine]
      i = sourceLines[inner~line]
      if e \== .nil & i \== .nil then if e~strip~upper~left(4) == "ELSE" & e~verify(" ") = col & i~verify(" ") > col then do
        self~noteAt(inner~elseLine, "DANGLING_ELSE", "this ELSE stands under the IF of line" s~line "and belongs to the IF of line" inner~line", the nearest one without an ELSE. If that is not meant, put the inner IF into DO; ... END; or write ELSE; for it first")
        return
      end
    end
    inner = inner~thenS
  end

::method walk
  expose dialect
  use arg list, block
  gone = ""                         -- the statement before, when nothing comes past it
  do s over list
    if s~kind == "ENTRYPT" then gone = ""          -- a call comes in here
    if gone \== "" then if "DCL PROC ENTRYPT FORMAT DEFINE"~wordPos(s~kind) = 0 then do
      dead = .true
      if s~labels \== .nil then dead = (s~labels~items = 0)
      if dead & s~kind \== "NULL" & self~labelInside(s) = 0 then self~noteAt(s~line, "NEVER_REACHED", "the statement behind" gone "has no label, so nothing ever comes to it")
      gone = ""
    end
    if gone == "" then gone = self~leavesAlways(s)
    why = dialect~checkStatement(s)
    if why \== "" then self~refuseAt(s~line, "FLAVOUR", why)
    if s~prefix \== .nil then if s~prefix["CHECKS"] \== .nil | s~prefix["CHECKBARE"] \== .nil then self~checkPlace(s)
    k = s~kind
    if k == "RETURN" then if s~rhs \== .nil & block~kind == "BEGIN" then,
      self~noteAt(s~line, "RETURN_IN_BEGIN", "RETURN with a value stands in a BEGIN block: the manual does not allow an expression there. It gives the value of the procedure here")
    if k \== "PROC" & k \== "ENTRYPT" then do l over s~labels
      block~labelNames~append(l)
      /* labels of one statement compare equal */
      if s~labels~items > 1 then do
        if block~labelMates == .nil then block~labelMates = .directory~new
        block~labelMates[l] = s~labels[1]
      end
    end
    select
      when k == "DCL" then do d over s~decls
        if d~descs \== .nil then self~descsSeen = .true
        block~decls~append(d)
      end
      when k == "PROC" then block~procs~append(s)
      when k == "DEFINE" then do
        if s~ordSet \== .nil then block~ordSets~append(s~ordSet)
        if s~freeze \== .nil then block~freezes~append(s~freeze)
      end
      when k == "FORMAT" then if s~labels \== .nil then do l over s~labels
        block~formatLists[l] = s~list
      end
      when k == "GROUP" | k == "LOOP" then self~walk(s~body, block)
      when k == "IF" then do
        self~danglingElse(s)
        self~walk(.array~of(s~thenS), block)
        if s~elseS \== .nil then self~walk(.array~of(s~elseS), block)
      end
      when k == "SELECT" then do
        do w over s~whens
          self~walk(.array~of(w~body), block)
        end
        if s~other \== .nil then self~walk(.array~of(s~other), block)
      end
      otherwise nop
    end
  end

/* = of two LABEL, ENTRY or FILE values, in the form the manual gives */
::method sameControl
  use arg ta, tb, x, y
  if ta~kind \== tb~kind then self~refuse("TYPE", "a comparison of" ta~text "with" tb~text": nothing is converted here, both must be of one type")
  if x == .nil | y == .nil then self~refuse("UNINITIALIZED", "a comparison with" ta~kind "data that has no value")
  if x~isA(.String) | y~isA(.String) then return (x == y)
  if ta~kind == "FILE" then return (x == y)
  if x~frame \== y~frame then return .false
  if ta~kind == "ENTRY" then return (x~name == y~name)
  if x~name == y~name then return .true
  mates = x~frame~block~labelMates
  if mates == .nil then return .false
  if mates[x~name] == .nil then return .false
  return (mates[x~name] == mates[y~name])

::method runBlock
  expose statics ctls
  use arg nf
  block = nf~block
  self~prepareBlock(block)
  if block~liked \== 1 then self~expandLikes(block, nf)
  if block~prefix \== .nil then do
    nf~enabled = self~mergePrefix(nf~enabled, block~prefix)
    if block~prefix["CHECKS"] \== .nil | block~prefix["CHECKBARE"] \== .nil then self~checkPlace(block)
    if block~prefix["CHECKS"] \== .nil then self~checkPrefix(nf~enabled, block~prefix["CHECKS"], nf)
  end
  do l over block~labelNames
    nf~vars[l] = .PlLabel~new(l, nf)
  end
  do pr over block~procs
    do pn over pr~names
      nf~vars[pn] = .PlEntry~new(pr, nf, pn)
    end
    /* its ENTRY statements are names of this block too */
    do en over pr~body
      if en~kind == "ENTRYPT" then do pn over en~names
        nf~vars[pn] = .PlEntry~new(pr, nf, pn, en)
      end
    end
  end
  self~cur = nf
  nf~line = block~line
  calls = .array~new                  -- INITIAL CALL: run when all the variables are there
  own = .array~new                    -- the AUTOMATIC storage that ends with this block
  /* BUILTIN first: an INITIAL written before it may use the function */
  do d over block~decls
    if d~builtin == 1 then if \nf~vars~hasIndex(d~name) then do
      nf~vars[d~name] = "BUILTIN"
      if \self~isBuiltinName(d~name) then if "PLIRETC PLIDUMP PLIFILL PLIMOVE PLIOVER PLIFREE PLIDELETE QUICKSORT QUICKSORTX PLICKPT PLICANC PLIREST PLISRTA PLISRTB PLISRTC PLISRTD IHESRTA IHESRTB IHESRTC IHESRTD"~wordPos(d~name) = 0 then self~noteAt(d~line, "BUILTIN_UNKNOWN", d~name "is declared BUILTIN and is no built-in function or subroutine that this interpreter knows; a use of it is refused" || plMeant(d~name, self~builtinNames))
    end
  end
  /* the members of the ORDINAL types are constants of this block */
  do set over block~ordSets
    i = 0
    do m over set~names
      i = i + 1
      if nf~vars~hasIndex(m) | block~declMap~hasIndex(m) then self~refuseAt(set~line, "DECLARE", m", a member of the ORDINAL" set~name", is declared twice in the same block")
      st = .PlVar~new(set~type, m)
      st~v = set~values[i]
      st~constant = 1
      nf~vars[m] = st
    end
  end
  /* the named constants come first: bounds, lengths and INITIAL use them */
  do d over block~decls
    if d~valueE \== .nil then self~nameConstant(d, nf)
    else if d~kids \== .nil then if self~constantLeaves(d) = 1 then do
      if nf~vars~hasIndex(d~name) then self~refuseAt(d~line, "DECLARE", d~name "is declared twice in the same block")
      nf~vars[d~name] = self~constantStruct(d, nf)
    end
  end
  /* lengths, bounds and INITIAL in a DEFINE are worked out once, here */
  do list over block~freezes
    self~freeze(list, nf)
  end
  /* One after another; but INITIAL(ADDR(X)) and the like may need X, which is declared further down: */
  /* then X gets its storage at once (see lookup)                                                     */
  nf~pending = .directory~new
  nf~pendingCalls = calls
  nf~pendingOwn = own
  do d over block~decls
    if \nf~pending~hasIndex(d~name) then nf~pending[d~name] = d
  end
  do d over block~decls
    if nf~pending[d~name] == "DONE" then do
      if nf~madeEarly \== .nil then if nf~madeEarly~hasItem(d) then iterate
    end
    else nf~pending[d~name] = "NOW"
    self~declareOne(d, nf, block, calls, own)
    nf~pending[d~name] = "DONE"
  end
  nf~pending = .nil
  do l over block~labelNames
    if l~pos("(") > 0 then self~labelElement(l, block, nf)
  end
  do c over calls
    nf~line = c~line
    self~step(c, nf)
  end
  if nf~startLabel == .nil then r = self~runList(block~body, nf)
  else do
    /* entered by an ENTRY statement: begin after it */
    from = 1
    j = 0
    do st over block~body
      j = j + 1
      if st~kind == "ENTRYPT" then if st~names~hasItem(nf~startLabel) then from = j + 1
    end
    r = self~runList(block~body, nf, from)
  end
  if r \== .nil then if r~kind == "GOTO" & r~frame == nf then,
    self~refuse("GOTO", "GO TO" r~name": the label is inside a loop or a SELECT group that the GO TO is outside of: only a plain DO ... END can be entered so (LR, DO statement)")
  /* a pointer to AUTOMATIC storage is worth nothing once its block has ended. */
  /* The main procedure is left alone: its FINISH ON-unit still runs.          */
  if self~addressTaken then if self~autoStore[nf] \== .nil then do st over self~autoStore[nf]
    self~markFreed(st)
    self~endedStorage[st] = 1
  end
  if self~addressTaken then if nf~caller \== .nil then do st over own
    if st~isA(.PlVar) | st~isA(.PlArray) | st~isA(.PlStruct) then do
      self~markFreed(st)
      self~endedStorage[st] = 1
    end
  end
  return r

/* storage and INITIAL of one declaration of a block */
::method declareOne
  expose statics ctls
  use arg d, nf, block, calls, own
  if d~valueE \== .nil then return
  if d~kids \== .nil then if self~constantLeaves(d) = 1 then return
  name = d~name
  if d~builtin == 1 then if nf~vars[name] == "BUILTIN" then return
  if nf~vars~hasIndex(name) then do
    if block~kind == "PROC" then if block~params~hasItem(name) then return
    if nf~altParams \== .nil then if nf~altParams~hasItem(name) then return
    if nf~vars[name]~isA(.PlLabel) | nf~vars[name]~isA(.PlEntry) then do
      if d~isEntry \== 1 & d~returns == .nil & d~lbl \== 1 then if d~scale \== .nil | d~base \== .nil | d~str \== .nil | d~pic \== .nil | d~ptr == 1 then,
        self~refuseAt(d~line, "DECLARE", name "is the name of a" (nf~vars[name]~isA(.PlLabel))~?("label", "procedure") "of this block and is declared as data too")
      return
    end
    self~refuseAt(d~line, "DECLARE", name "is declared twice in the same block")
  end
  nf~line = d~line
  if self~dialect~name == "f" then self~declaredInF(d, nf)
  if d~parm == 1 then self~refuseAt(d~line, "DECLARE", name "has the attribute PARAMETER and is not a parameter of this procedure")
  if d~nonassign == 1 then if d~stg == "BASED" | d~stg == "CTL" | d~defRef \== .nil | d~ext == 1 then,
    self~noteAt(d~line, "NOT_ENFORCED", name "is NONASSIGNABLE, which is not enforced here: the real compiler refuses an assignment to it")
  select
    when d~builtin == 1 then nf~vars[name] = "BUILTIN"
    when d~generic \== .nil then nf~vars[name] = .PlGeneric~new(d)
    when d~cond == 1 then nop
    when d~file == 1 & d~variable \== 1 & d~stg == .nil & d~dims == .nil then nf~vars[name] = self~fileFor(name, d)
    when d~isEntry == 1 & d~variable \== 1 & d~stg == .nil then nop
    when d~ext == 1 & (d~stg == "STATIC" | d~stg == .nil) & d~isEntry \== 1 then do
      /* EXTERNAL: one variable of that name for the whole program. It is made */
      /* by the declaration that is reached first.                             */
      if self~externals[name] == .nil then self~externals[name] = self~alloc(d, nf)
      else if d~initList \== .nil then if self~externals[name]~isA(.PlVar) then if self~externals[name]~v == .nil then,
        self~noteAt(d~line, "EXTERNAL_INITIAL", name "is EXTERNAL and was made by a declaration without INITIAL that was reached first; the INITIAL here is not used. Give every declaration of" name "the same INITIAL")
      nf~vars[name] = self~externalAs(d, nf, self~externals[name])
    end
    when d~stg == "STATIC" then do
      if statics[d] == .nil then do
        self~staticConstants(d, nf)
        statics[d] = self~alloc(d, nf)
        if d~initCall \== .nil then calls~append(d~initCall)
        if d~nonassign == 1 then self~lockStorage(statics[d])
      end
      nf~vars[name] = statics[d]
    end
    when d~defRef \== .nil then nf~vars[name] = .PlDefined~new(d, nf)
    when d~stg == "BASED" then nf~vars[name] = .PlBased~new(d, nf)
    when d~stg == "CTL" then do
      if d~ext == 1 then do
        /* CONTROLLED EXTERNAL: one stack of generations for all the declarations */
        key = "CONTROLLED" name
        if self~externals[name] \== .nil then self~refuseAt(d~line, "DECLARE", name "is EXTERNAL and CONTROLLED here, and another declaration of it is not CONTROLLED")
        if self~externals[key] == .nil then self~externals[key] = .PlCtl~new(d)
        nf~vars[name] = self~externals[key]
      end
      else do
        if ctls[d] == .nil then ctls[d] = .PlCtl~new(d)
        nf~vars[name] = ctls[d]
      end
    end
    otherwise do
      nf~vars[name] = self~alloc(d, nf)
      if d~initCall \== .nil then calls~append(d~initCall)
      if d~nonassign == 1 then self~lockStorage(nf~vars[name])
      own~append(nf~vars[name])
    end
  end

/* A name that is asked for while the declarations of its block are being worked out, and has */
/* its own further down. Declarations must not be mutually interdependent (LR, Scope).        */
::method declareEarly
  use arg g, name
  d = g~pending[name]
  if d == .nil | d == "DONE" then return .nil
  if d == "NOW" then self~refuse("DECLARE", "the declaration of" name "needs" name "itself, straight or by way of another: declarations must not depend on one another in a circle (LR, Block activation)")
  if d~cond == 1 then return .nil
  g~pending[name] = "NOW"
  line = g~line
  was = self~cur
  self~cur = g
  self~declareOne(d, g, g~block, g~pendingCalls, g~pendingOwn)
  self~cur = was
  g~line = line
  g~pending[name] = "DONE"
  if g~madeEarly == .nil then g~madeEarly = .array~new
  g~madeEarly~append(d)
  return g~vars[name]

/* LAB(2): before a statement, where LAB is declared as an array of LABEL: the prefix gives the */
/* element its first value (C28-8201, INITIAL attribute)                                         */
::method labelElement
  use arg l, block, nf
  parse var l name "(" list ")"
  d = block~declMap[name]
  if d == .nil then return
  if d~lbl \== 1 | d~dims == .nil then self~refuseAt(d~line, "DECLARE", name "is declared, and" l "stands before a statement: then" name "is an array of LABEL")
  if d~initList \== .nil then self~refuseAt(d~line, "DECLARE", name "has INITIAL and" l "stands before a statement: the elements get their first value in one way only")
  arr = nf~vars[name]
  if \arr~isA(.PlArray) then self~refuseAt(d~line, "DECLARE", name": only an array that has its storage with the block takes labels before statements")
  subs = list~makeArray(",")
  if subs~items \= arr~dims~items then self~refuseAt(d~line, "DECLARE", name "has" arr~dims~items "dimension(s), and" l "stands before a statement")
  at = 0
  do k = 1 to subs~items
    lo = arr~dims[k][1]
    hi = arr~dims[k][2]
    if subs[k] < lo | subs[k] > hi then self~refuseAt(d~line, "SUBSCRIPT", l "stands before a statement, and dimension" k "of" name "goes from" lo "to" hi)
    at = at * (hi - lo + 1) + subs[k] - lo
  end
  arr~cells[at + 1]~v = nf~vars[l]

/* A variable with DATE('pattern'). Its type carries the pattern where RESPECT(DATE) is on (LR, Date attribute). */
::method dateType
  expose dialect
  use arg d, f, hint
  plain = d~copy
  plain~remove("DATEPAT")
  t = self~typeOf(plain, f, hint)
  pat = d~datePat
  self~patternParts(pat)                    -- refuses what is no pattern
  select case t~kind
    when "CHAR" then do
      if t~varying = 1 then self~refuseAt(d~line, "DECLARE", d~name "has DATE and is VARYING: DATE is for CHARACTER NONVARYING, PICTURE '(n)9' and FIXED DECIMAL(n,0)")
      n = t~len
    end
    when "PIC" then do
      n = t~pic~p
      if \t~pic~numeric | t~pic~spec~verify("0123456789()") > 0 then self~refuseAt(d~line, "DECLARE", d~name "has DATE and the picture '"t~pic~spec"': it must be 9s only (LR, Date attribute)")
    end
    when "FIXED" then do
      n = t~p
      if t~base \== "DEC" | t~q \= 0 then n = -1
    end
    otherwise n = -1
  end
  if n = -1 then self~refuseAt(d~line, "DECLARE", d~name "has DATE and is" t~text": DATE is for CHARACTER NONVARYING, PICTURE '(n)9' and FIXED DECIMAL(n,0) (LR, Date attribute)")
  if n \= pat~length then self~refuseAt(d~line, "DECLARE", d~name "has DATE('"pat"') and is" t~text": the length must be that of the pattern," pat~length "(LR, Date attribute)")
  if \dialect~respectDate then do
    self~noteAt(d~line, "DATE_NOT_RESPECTED", d~name "has the attribute DATE, and without the compiler option RESPECT(DATE) it changes nothing: two digits of a year are compared as they are. --respect-date turns it on, and so does *PROCESS RESPECT(DATE)")
    d~tcache = t
    return t
  end
  self~datesOn = .true
  t = t~copy
  t~datePat = pat
  d~tcache = t
  return t

/* the digits or letters of a value, as long as the pattern; "" when it cannot be a date */
::method dateText
  use arg val, pat
  select
    when val~t~kind == "CHAR" then return val~v
    when val~t~kind == "FIXED" then do
      if val~v < 0 | \val~v~datatype("W") then return ""
      return val~v~trunc~right(max(pat~length, val~v~trunc~length), "0")
    end
    when val~t~kind == "PIC" then return self~toChar(val)
    otherwise return ""
  end

/* Two values of which one at least has DATE: what is compared instead, or .nil for the values as they are */
::method datesFor
  use arg op, a, b
  pa = a~t~datePat
  pb = b~t~datePat
  if pa == pb then do
    if op == "=" | op == "^=" then return .nil
    if "YYYY YYYYMM YYYYDDD YYYYMMDD"~wordPos(pa) > 0 then return .nil
  end
  pat = pa
  if pat == .nil then pat = pb
  one = self~dateKey(a, pa, pat)
  two = self~dateKey(b, pb, pat)
  if one == "" | two == "" then return .nil
  t = .PlType~fixed("DEC", 8, 0)
  return .array~of(.PlVal~new(one, t), .PlVal~new(two, t))

::method dateKey
  use arg val, own, pat
  p = own
  if p == .nil then p = pat
  text = self~dateText(val, p)
  ymd = ""
  if text~length = p~length then ymd = self~readDate(text, p)
  if ymd \== "" then do
    if own == .nil then self~note("DATE_AND_NO_DATE", "'"text"' has no attribute DATE and is compared with a date: it is taken as" p "too, with the same window (LR, Comparisons involving the DATE attribute)")
    return ymd
  end
  if own \== .nil then self~refuse("DATE", "'"text"' is compared as a date and is no date of the form" p": what the compiled program makes of it is not laid down")
  self~note("DATE_AND_NO_DATE", "'"text"' is compared with a date and is no date of the form" p": the attribute DATE is ignored here (LR, Comparisons involving the DATE attribute and a literal)")
  return ""

/* a date goes to a variable with another pattern */
::method dateFor
  use arg val, t
  from = val~t~datePat
  to = t~datePat
  text = self~dateText(val, from)
  ymd = ""
  if text~length = from~length then ymd = self~readDate(text, from)
  if ymd == "" then self~refuse("DATE", "'"text"' is no date of the form" from", and is assigned to a variable with DATE('"to"')")
  if \self~inWindow(ymd, to, .nil) then self~raiseError(9, "the year" ymd~left(4) "is assigned to a date with two digits for the year, and lies outside the window that begins with" self~windowStart)
  text = self~writeDate(self~lilian(ymd), to)
  return .PlVal~new(text, .PlType~char(text~length))

/* A, B += C */
::method xCOMPOUND
  use arg s, f
  one = .directory~new
  one~kind = "NUM"
  /* the subscripts of the targets come first, then the source (LR, Element assignments) */
  list = .array~new
  do t over s~targets
    op = .directory~new
    op~kind = "BIN"
    op~op = s~op
    op~lhs = t
    op~rhs = one
    a = .directory~new
    a~kind = "ASSIGN"
    a~line = s~line
    a~targets = .array~of(t)
    a~rhs = op
    list~append(self~subscriptsOnce(a, f))
  end
  v = self~ev(s~rhs, f)
  if \v~isA(.PlVal) then v = self~scalar(v)
  one~val = v~v
  one~pv = v
  do a over list
    self~xASSIGN(a, f)
  end
  return .nil

/* T = S, BY DIMACROSS(I): where T or S has DIMACROSS, its elements I are meant (LR, DIMACROSS attribute) */
::method xACROSS
  use arg s, f
  if s~rhs~kind \== "REF" then self~refuse("UNSUPPORTED", "BY DIMACROSS with an expression of structures: write the assignment of one structure")
  i = self~intOf(self~scalar(self~ev(s~across, f)))
  to = self~resolveRef(s~targets[1], f)
  from = self~resolveRef(s~rhs, f)
  if \to~isA(.PlStruct) | \from~isA(.PlStruct) then self~refuse("AGGREGATE", "BY DIMACROSS needs a structure on both sides, and no operand can be an array (LR, Structure assignments using the BY DIMACROSS option)")
  self~acrossPair(to, self~acrossOf(s~targets[1], f), from, self~acrossOf(s~rhs, f), i)
  return .nil

/* the bounds that DIMACROSS gave to the members; .nil for a structure without it */
::method acrossOf
  use arg ref, f
  if ref~parts~items \= 1 then return .nil
  g = f
  do while g \== .nil
    d = .nil
    if g~block~declMap \== .nil then d = g~block~declMap[ref~parts[1]~name]
    if d \== .nil then return d~acrossDims
    g = g~parent
  end
  return .nil

::method acrossPair
  use arg dst, toAcross, from, fromAcross, i
  if dst~names~items \= from~names~items then self~refuse("AGGREGATE", dst~name "and" from~name "have different numbers of members")
  do k = 1 to dst~names~items
    a = dst~kids[dst~names[k]]
    b = from~kids[from~names[k]]
    if toAcross \== .nil then a = self~acrossElement(a, i)
    if fromAcross \== .nil then b = self~acrossElement(b, i)
    if a~isA(.PlArray) | b~isA(.PlArray) then self~store(a, b)
    else if a~isA(.PlStruct) & b~isA(.PlStruct) then self~acrossPair(a, .nil, b, .nil, i)
    else if a~isA(.PlStruct) | b~isA(.PlStruct) then self~refuse("AGGREGATE", a~name "and" b~name": one is a structure and the other is not")
    else self~store(a, self~load(b))
  end

::method acrossElement
  use arg arr, i
  lo = arr~dims[1][1]
  hi = arr~dims[1][2]
  if i < lo | i > hi then self~refuse("SUBSCRIPT", "BY DIMACROSS("i"):" arr~name "goes from" lo "to" hi)
  if arr~dims~items > 1 then self~refuse("UNSUPPORTED", "BY DIMACROSS with" arr~dims~items "dimensions")
  return arr~cells[i - lo + 1]

::method mergePrefix
  use arg enabled, prefix
  e = enabled~copy
  do c over prefix~allIndexes
    if c~left(5) \== "CHECK" then e[c] = prefix[c]
  end
  return e

::method runList
  use arg list, f, i = 1, into = .nil
  n = list~items
  do while i <= n
    k = list[i]~kind
    if k == "DCL" | k == "PROC" | k == "DEFINE" then do
      /* declarations are not carried out: they are no step */
      i = i + 1
      iterate
    end
    if into == .nil then r = self~step(list[i], f)
    else do
      r = self~enterGroup(list[i], into, f)
      into = .nil
    end
    if r == .nil then do
      i = i + 1
      iterate
    end
    if r~kind == "GOTO" then if r~frame == f then do
      idx = 0
      j = 0
      do s over list
        j = j + 1
        if s~labels~hasItem(r~name) then do
          idx = j
          leave
        end
      end
      if idx > 0 then do
        i = idx
        iterate
      end
      way = self~wayInto(list, r~name)
      if way \== .nil then do
        self~note("JUMP_INTO_GROUP", "GO TO" r~name "goes into a DO group from outside: that is allowed for a plain DO ... END, which is then left at its END. What stands before the label in the group, or the IF before it, is not asked")
        i = way[1]
        into = way[2]
        iterate
      end
    end
    return r
  end
  return .nil

/* GO TO, RETURN, STOP, LEAVE and ITERATE: nothing comes to what stands behind */
::method leavesAlways
  use arg s
  w = "GOTO RETURN STOP LEAVE ITERATE"~wordPos(s~kind)
  if w = 0 then return ""
  return "GO TO,RETURN,STOP,LEAVE,ITERATE"~makeArray(",")[w] "in line" s~line

/* 1 when a statement holds a label that a GO TO can reach: a plain group does */
::method labelInside
  use arg s
  if s~kind == "IF" then do
    if self~labelInside(s~thenS) then return 1
    if s~elseS \== .nil then return self~labelInside(s~elseS)
    return 0
  end
  if s~kind \== "GROUP" then return 0
  do b over s~body
    if b~labels \== .nil then if b~labels~items > 0 then return 1
    if self~labelInside(b) then return 1
  end
  return 0

/* The way to a label inside plain DO groups (LR, DO statement: Type 1 only), also   */
/* those of THEN and ELSE: (the statement in this list, (the next one inside, ...)). */
::method wayInto
  use arg list, name
  i = 0
  do s over list
    i = i + 1
    way = self~wayUnit(s, name)
    if way \== .nil then return .array~of(i, way)
  end
  return .nil

::method wayUnit
  use arg s, name
  if s~kind == "IF" then do
    way = self~wayUnit(s~thenS, name)
    if way \== .nil then return .array~of("THEN", way)
    if s~elseS == .nil then return .nil
    way = self~wayUnit(s~elseS, name)
    if way \== .nil then return .array~of("ELSE", way)
    return .nil
  end
  if s~kind \== "GROUP" then return .nil
  i = 0
  do b over s~body
    i = i + 1
    if b~labels \== .nil then if b~labels~hasItem(name) then return .array~of(i, .nil)
  end
  return self~wayInto(s~body, name)

::method enterGroup
  use arg s, way, f
  if s~kind == "IF" then return self~enterGroup((way[1] == "THEN")~?(s~thenS, s~elseS), way[2], f)
  return self~leaveGroup(self~runList(s~body, f, way[1], way[2]), s)

/* one statement, with the guard that turns a jump out of an ON-unit or a   */
/* function back into an ordinary transfer of control                        */
::method step
  expose cur steps maxSteps pending coverage traceOn traceLines listener injections injecting condStack checking,
         pauseAtStep armAfter pauseAfter breaks breakHits anyBreaks pairSeen
  use arg s, f
  saved = .nil
  depth = condStack~items
  signal on syntax name stepTrap
  cur = f
  f~line = s~line
  f~startLine = s~line
  steps = steps + 1
  if steps = 5000 then .PlEngine~room
  if steps > maxSteps then self~refuse("STEP_LIMIT", "the program has run" maxSteps "statements without ending; that is the limit (maxSteps)")
  ln = s~line
  if \injecting then do
    if pauseAfter \== "" then self~pause(pauseAfter, ln)
    if steps = pauseAtStep then self~pause("STEP", ln)
    if anyBreaks then if s~inner \== 1 then do
      occ = breaks[ln]
      if occ \== .nil then do
        h = breakHits[ln]
        if h == .nil then h = 0
        h = h + 1
        breakHits[ln] = h
        if steps > armAfter + 1 then if occ = 0 | occ = h then self~pause("LINE", ln)
      end
    end
  end
  c = coverage[ln]
  if c == .nil then coverage[ln] = 1
  else coverage[ln] = c + 1
  if traceOn then if traceLines~items < 20000 then traceLines~append(ln s~kind f~procName)
  if \injecting then do
    inj = .nil
    if s~inner \== 1 then inj = injections[ln]
    if inj \== .nil then do
      r = self~runInjections(inj, f)
      if r \== .nil then return r
      f~line = ln
    end
    if listener \== .nil then listener~statement(self, ln, s~kind, f)
  end
  /* A prefix belongs to its own statement. On DO, IF or SELECT it covers the */
  /* expressions of that statement and not the statements inside it, which run */
  /* under what holds for the block (f~blockEnabled, set while such a          */
  /* statement is under way).                                                  */
  outer = f~blockEnabled
  if outer \== .nil then do
    saved = f~enabled
    f~enabled = outer
  end
  if s~prefix \== .nil then if s~kind \== "PROC" & s~kind \== "BEGIN" then do
    if saved == .nil then saved = f~enabled
    f~blockEnabled = f~enabled
    f~enabled = self~mergePrefix(f~enabled, s~prefix)
  end
  if checking then if s~labels \== .nil then if s~kind \== "PROC" then if s~kind \== "FORMAT" then do l over s~labels
    self~checkName(l, f, f)
  end
  /* the usual ones by name: SEND is one more call of Rexx inside the others, and the stack is what */
  /* ends a deep recursion                                                                          */
  select case s~kind
    when "ASSIGN" then do
      r = self~xASSIGN(s, f)
      if pairSeen then self~recAlong(s, f)
    end
    when "IF" then r = self~xIF(s, f)
    when "CALL" then r = self~xCALL(s, f)
    when "GROUP" then r = self~leaveGroup(self~runList(s~body, f), s)
    when "LOOP" then r = self~xLOOP(s, f)
    when "RETURN" then r = self~xRETURN(s, f)
    otherwise r = self~send("X" || s~kind, s, f)
  end
  if checking then if r == .nil then self~checkAfter(s, f)
  if saved \== .nil then do
    f~enabled = saved
    f~blockEnabled = outer
  end
  return r
stepTrap:
  if saved \== .nil then do
    f~enabled = saved
    f~blockEnabled = outer
  end
  if pending \== .nil then do
    t = pending
    pending = .nil
    cur = f
    do while condStack~items > depth
      condStack~delete(condStack~items)
    end
    return t
  end
  raise propagate

::method runInjections
  expose injecting members dialect
  use arg inj, f
  do it over inj
    it~hits = it~hits + 1
    if it~occurrence \= 0 & it~hits \= it~occurrence then iterate
    if it~stmts == .nil then do
      it~stmts = .PlParser~new(it~text, members, dialect)~injected
      do st over it~stmts
        st~line = f~line
      end
    end
    self~note("INJECTED", "injected before this line:" it~text)
    injecting = .true
    r = self~runList(it~stmts, f)
    injecting = .false
    if r \== .nil then return r
  end
  return .nil

/* invoke a procedure; the result is .nil or a jump (RETURN carries the value) */
/* A PACKAGE is a block that is never activated: its declarations, all of */
/* them STATIC, BASED or CONTROLLED, are there before the main procedure  */
/* begins, and its procedures are written inside it (LR, Packages).       */
::method openPackage
  use arg pkg, g, mainProc
  self~prepareBlock(pkg)
  do d over pkg~decls
    if d~stg == "AUTO" then self~refuseAt(d~line, "DECLARE", d~name "is AUTOMATIC and is declared in a PACKAGE outside its procedures: the manual allows STATIC, BASED and CONTROLLED there")
    if d~reserved == 1 then self~refuseAt(d~line, "DECLARE", d~name": RESERVED is not supported")
    constant = (d~builtin == 1 | d~valueE \== .nil | self~constantLeaves(d) = 1 | d~generic \== .nil | d~cond == 1 | d~defRef \== .nil)
    if d~variable \== 1 & d~dims == .nil then if d~file == 1 | d~isEntry == 1 then constant = .true
    if d~stg == .nil & \constant then d~stg = "STATIC"
  end
  pf = .PlFrame~new(pkg, g, .nil)
  pf~procName = pkg~names[1]
  pf~enabled = g~enabled
  self~runBlock(pf)
  if pkg~exports \== .nil then do
    known = .false
    do pn over mainProc~names
      if pkg~exports~hasItem(pn) then known = .true
    end
    if \known then self~noteAt(mainProc~line, "NOT_EXPORTED", mainProc~names[1] "is run as the main procedure and the EXPORTS of the PACKAGE does not name it: outside the package it is not known")
  end
  return pf

/* DCL name attributes VALUE(expression): a constant with the attributes given */
/* the restricted expressions of a DEFINE become constants where it stands */
::method freeze
  use arg list, f
  do d over list
    if d~structType == .nil & d~kids \== .nil then self~freeze(d~kids, f)
    if d~lenE \== .nil then self~freezeOne(d~lenE, f, d~name)
    if d~dims \== .nil then do b over d~dims
      if b~star == 1 | b~refer \== .nil then self~refuseAt(d~line, "DECLARE", d~name": the bounds in a DEFINE are constants")
      if b~lo \== .nil then self~freezeOne(b~lo, f, d~name)
      self~freezeOne(b~hi, f, d~name)
    end
    if d~initList \== .nil then self~freezeInit(d~initList, f, d~name)
  end

::method freezeInit
  use arg list, f, name
  do it over list
    if it~factor \== .nil then self~freezeOne(it~factor, f, name)
    if it~expr \== .nil then self~freezeOne(it~expr, f, name)
    if it~sub \== .nil then self~freezeInit(it~sub, f, name)
  end

::method freezeOne
  use arg n, f, name
  if "REF BIN UN PAREN"~wordPos(n~kind) = 0 then return
  self~onlyConstants(n, f, name)
  v = self~scalar(self~ev(n, f))
  n~kind = "NUM"
  n~val = v~v
  n~pv = v

/* VALUE(:t:): a new structure of the type with its INITIAL values */
::method typedValue
  use arg set, f
  d = .directory~new
  d~name = set~name
  d~line = set~line
  d~kids = set~kids
  d~structType = set
  if set~isUnion = 1 then d~unionAttr = 1
  st = self~alloc(d, f)
  self~spreadMembers(d, .array~of(st), f)
  leaves = .array~new
  self~leaves(st, leaves)
  have = 0
  do v over leaves
    if v~v \== .nil | v~bad \== .nil then have = have + 1
  end
  if have = 0 then self~refuse("ARGUMENTS", "VALUE(:"set~name":): no member of the type has INITIAL")
  if have < leaves~items then self~refuse("UNSUPPORTED", "VALUE(:"set~name":): some members have no INITIAL. The manual sets their bytes to zero, which is not modelled")
  return st

::method nameConstant
  use arg d, nf
  if nf~vars~hasIndex(d~name) then self~refuseAt(d~line, "DECLARE", d~name "is declared twice in the same block")
  nf~vars[d~name] = self~constantVar(d, nf)

/* 1: every single member has VALUE; 0: none has; 2: some have */
::method constantLeaves
  use arg d
  if d~kids == .nil then return (d~valueE \== .nil)~?(1, 0)
  r = -1
  do k over d~kids
    x = self~constantLeaves(k)
    if r = -1 then r = x
    else if r \= x then r = 2
  end
  return r

/* a structure whose members are named constants: a space of names */
::method constantStruct
  use arg d, nf
  if d~stg \== .nil | d~dims \== .nil | d~ext == 1 | d~defRef \== .nil then,
    self~refuseAt(d~line, "DECLARE", d~name": a structure of named constants has no storage attributes and no arrays")
  st = .PlStruct~new(d~name)
  do k over d~kids
    if st~names~hasItem(k~name) then self~refuseAt(k~line, "DECLARE", k~name "is twice a member of" d~name)
    if k~name == "*" then self~refuseAt(k~line, "DECLARE", "a named constant needs a name")
    if k~kids \== .nil then st~add(k~name, self~constantStruct(k, nf))
    else st~add(k~name, self~constantVar(k, nf))
  end
  return st

::method constantVar
  use arg d, nf
  name = d~name
  if d~stg \== .nil | d~dims \== .nil | d~initList \== .nil | d~ext == 1 | d~defRef \== .nil | d~kids \== .nil then,
    self~refuseAt(d~line, "DECLARE", name": a named constant (VALUE) is one value without storage attributes, bounds or INITIAL")
  nf~line = d~line
  self~onlyConstants(d~valueE, nf, name)
  v = self~scalar(self~ev(d~valueE, nf))
  /* a string without a length, or with *, is as long as the value */
  if d~str \== .nil & d~lenE == .nil then d~lenStar = 1
  if d~str == "BIT" then hint = self~toBit(v)~length
  else if d~str \== .nil then hint = self~toChar(v)~length
  else hint = .nil
  t = self~typeOf(d, nf, hint)
  st = .PlVar~new(t, name)
  st~v = self~convert(v, t)
  st~constant = 1
  return st

/* a restricted expression: constants, named constants and built-in functions of them */
::method onlyConstants
  use arg n, f, name, where = "the expression of its VALUE, or in a DEFINE of its length, bounds or INITIAL,"
  k = n~kind
  if k == "BIN" then do
    self~onlyConstants(n~lhs, f, name, where)
    self~onlyConstants(n~rhs, f, name, where)
  end
  if k == "UN" | k == "PAREN" then self~onlyConstants(n~rhs, f, name, where)
  if k \== "REF" then return
  ok = (n~parts~items = 1 & n~ptr == .nil)
  /* a member of a structure of named constants, by its full name */
  if n~parts~items > 1 & n~ptr == .nil then if self~lookup(f, n~parts[1]~name)~isA(.PlStruct) then do
    m = self~resolveRef(n, f)
    if m~isA(.PlVar) then if m~constant = 1 then return
  end
  if ok then do
    thing = self~lookup(f, n~parts[1]~name)
    if thing == .nil | thing == "BUILTIN" then ok = self~isBuiltinName(n~parts[1]~name)
    else if thing~isA(.PlVar) then ok = (thing~constant = 1)
    else ok = .false
  end
  if \ok then self~refuse("DECLARE", name":" where "may hold constants, named constants declared before it and built-in functions of these;" n~parts[1]~name "is not one")
  if n~parts[1]~args \== .nil then do a over n~parts[1]~args
    self~onlyConstants(a, f, name, where)
  end

/* Bounds, lengths and sizes of a parameter that is not CONTROLLED are * or restricted   */
/* expressions (LR, Simple parameter bounds, lengths, and sizes). They are worked out at */
/* the first call, with the named constants of the procedure, and are numbers from then. */
/* Before v0.93, X(N) took the bounds of the argument whatever N was.                    */
::method paramExtents
  use arg proc, outer, params
  tf = .nil
  do pn over params
    d = proc~declMap[pn]
    if d == .nil then iterate
    if d~extentsKnown == 1 | d~stg == "CTL" then iterate
    /* LIKE brings the extents of its structure, and they are those of a parameter now */
    if d~like \== .nil then self~applyLike(d, .PlFrame~new(proc, outer, .nil))
    open = .array~new
    self~openExtents(d, open)
    if open~items > 0 then do
      if tf == .nil then do
        tf = .PlFrame~new(proc, outer, .nil)
        do c over proc~decls
          if c~valueE \== .nil then self~nameConstant(c, tf)
        end
      end
      do pair over open
        self~onlyConstants(pair[1], tf, pair[2], "the bounds, the length and the size of a parameter are * or an expression that")
        v = self~scalar(self~ev(pair[1], tf))
        pair[1]~kind = "NUM"
        pair[1]~val = v~v
        pair[1]~pv = v
      end
    end
    d~extentsKnown = 1
  end

::method openExtents
  use arg d, out
  if d~lenE \== .nil then out~append(.array~of(d~lenE, d~name))
  if d~areaSize \== .nil then out~append(.array~of(d~areaSize, d~name))
  if d~dims \== .nil then do b over d~dims
    if b~star == 1 then iterate
    if b~lo \== .nil then out~append(.array~of(b~lo, d~name))
    out~append(.array~of(b~hi, d~name))
  end
  if d~kids \== .nil & d~structType == .nil then do k over d~kids
    self~openExtents(k, out)
  end
  do i = out~items to 1 by -1
    if "REF BIN UN PAREN"~wordPos(out[i][1]~kind) = 0 then out~delete(i)
  end

/* a named constant has no storage that a program could change */
::method notConstant
  use arg st, what, addressOnly = .false
  if st~isA(.PlStruct) then if st~names~items > 0 then self~notConstant(st~kids[st~names[1]], what, addressOnly)
  if st~isA(.PlVar) then do
    if st~constant = 1 then self~refuse("CONSTANT", st~name "is a named constant (VALUE):" what)
    if st~constant = 2 & \addressOnly then self~refuse("CONSTANT", st~name "is NONASSIGNABLE: it cannot be changed")
  end

/* NONASSIGNABLE: nothing is stored after this */
::method lockStorage
  use arg st
  lv = .array~new
  self~leaves(st, lv)
  do v over lv
    v~constant = 2
  end

/* the system always gives the one CHARACTER parameter of a main procedure: an empty string without PARM */
::method noParm
  use arg proc
  if proc~params~items \= 1 | (self~dialect~subsetG & self~parm == .nil) then do
    if self~parm \== .nil & proc~params~items = 0 then self~noteAt(proc~line, "PARM_UNUSED", "a PARM was given and the main procedure has no parameter: it is not seen")
    return .nil
  end
  self~prepareBlock(proc)
  d = proc~declMap[proc~params[1]]
  if d == .nil then return .nil
  if d~str \== "CHAR" | d~dims \== .nil then return .nil
  if self~parm \== .nil then return .array~of(self~parm)
  self~noteAt(proc~line, "NO_PARM", "the main procedure has the parameter" proc~params[1] "and no value was given (--parm): it is an empty string")
  return .array~of("")

::method invoke
  expose maxDepth mainFrame mainArgs checking
  use arg entry, argNodes, f, hostArgs = .nil
  proc = entry~proc
  if argNodes == .nil then argNodes = .array~new
  if hostArgs \== .nil then do
    /* the main procedure, with values given by the host as text */
    if hostArgs~items \= proc~params~items then,
      self~refuse("ARGUMENTS", entry~name "has" proc~params~items "parameter(s) and the host gave" hostArgs~items "argument(s)")
    nf = .PlFrame~new(proc, entry~frame, f)
    nf~procName = entry~name
    nf~enabled = entry~frame~enabled
    if mainFrame == .nil then mainFrame = nf
    self~prepareBlock(proc)
    self~cur = nf
    nf~line = proc~line
    self~paramExtents(proc, entry~frame, proc~params)
    mainArgs = .array~new
    i = 0
    do pn over proc~params
      i = i + 1
      place = .nil
      if hostArgs[i]~isA(.PlVar) then place = hostArgs[i]
      txt = ""
      if place == .nil then txt = hostArgs[i]~string
      d = proc~declMap[pn]
      if d == .nil then do
        d = self~impliedDecl(pn, proc)
      end
      t = self~typeOf(d, nf, txt~length)
      st = .PlVar~new(t, pn)
      /* a pointer to the COMMAREA of CICS, or NULL */
      if t~kind == "PTR" & place \== .nil then st~v = place
      else if t~kind == "PTR" & txt == "NULL" then st~v = "NULL"
      else if place \== .nil then self~refuse("CICS", "the parameter" pn "of the main procedure is" t~text": a CICS program gets a POINTER to the COMMAREA")
      else st~v = self~convert(.PlVal~new(txt, .PlType~char(txt~length)), t)
      nf~vars[pn] = st
      mainArgs~append(st)
    end
    r = self~runBlock(nf)
    self~finishMain(nf, r)
    self~cur = f
    return r
  end
  params = proc~params
  if entry~alt \== .nil then params = entry~alt~params
  /* arguments may be left off at the end where the parameters are OPTIONAL */
  short = (argNodes~items < params~items)
  if short then do
    self~prepareBlock(proc)
    do i = argNodes~items + 1 to params~items
      d = proc~declMap[params[i]]
      if d == .nil then short = .false
      else if d~optional \== 1 then short = .false
    end
  end
  if argNodes~items \= params~items & \short then,
    self~refuse("ARGUMENTS", entry~name "has" params~items "parameter(s) and is called with" argNodes~items "argument(s)")
  nf = .PlFrame~new(proc, entry~frame, f)
  if entry~alt \== .nil then do
    nf~startLabel = entry~name
    nf~altParams = params
  end
  nf~procName = entry~name
  if proc~recursive \== 1 & proc~recNoted \== 1 then do
    g = f
    do while g \== .nil
      if g~block == proc then do
        proc~recNoted = 1
        self~noteAt(proc~line, "RECURSIVE_MISSING", entry~name "is called while it runs, and its PROCEDURE statement has not RECURSIVE, which the manual asks for: the real compiler may keep its AUTOMATIC variables in one place for all the calls. Here each call has its own")
        leave
      end
      g = g~caller
    end
  end
  nf~enabled = entry~frame~enabled
  if nf~depth > maxDepth then self~refuse("DEPTH", "procedures are nested" maxDepth "calls deep; that is the limit (maxDepth)")
  if mainFrame == .nil then mainFrame = nf
  self~prepareBlock(proc)
  if params~items > 0 then if proc~extentsDone \== params then do
    self~paramExtents(proc, entry~frame, params)
    proc~extentsDone = params
  end
  i = 0
  do pn over params
    i = i + 1
    self~bindParam(nf, pn, proc~declMap[pn], argNodes[i], f, entry~name)
  end
  /* an OFFSET parameter is used with the area that its own declaration names */
  offsets = .nil
  do pn over params
    d = proc~declMap[pn]
    if d \== .nil then if d~offsetAttr == 1 & d~areaRef \== .nil then do
      st = nf~vars[pn]
      if st~isA(.PlVar) then if st~t~kind == "OFFSET" then if self~areaOfType(st~t) \== self~areaNamed(d~areaRef, nf) then,
        if self~dialect~name == "f" then do
          /* the areas are not compared (C28-8201, chapter 14): the number is used with the area of the parameter, */
          /* and goes back to the argument at the end                                                              */
          own = self~alloc(d, nf)
          own~v = st~v
          nf~vars[pn] = own
          if offsets == .nil then offsets = .array~new
          offsets~append(.array~of(st, own))
        end
        else self~refuse("ARGUMENTS", "parameter" pn "of" entry~name "is an OFFSET of another area than the one the argument belongs to")
    end
  end
  if checking then if f \== .nil then self~checkName(entry~name, entry~frame, f)
  r = self~runBlock(nf)
  if offsets \== .nil then do pair over offsets
    pair[1]~v = pair[2]~v
  end
  self~finishMain(nf, r)
  self~cur = f
  if checking then if f \== .nil then do
    came = (r == .nil)
    if \came then came = (r~kind == "RETURN")
    if came then self~checkArguments(argNodes, f)
  end
  return r

/* The main procedure comes to its end: FINISH is raised while its ON-units   */
/* still stand (witness W3.10).                                               */
::method mainName
  expose mainFrame
  if mainFrame == .nil then return ""
  return mainFrame~block~names[1]

::method finishMain
  expose mainFrame
  use arg nf, r
  if nf \== mainFrame then return
  if r \== .nil then if r~kind \== "RETURN" then return
  self~cur = nf
  if self~eventsOpen~items > 0 then self~eventsEnd
  self~raiseFinish

::method bindParam
  use arg nf, pn, d, an, f, procName
  if d == .nil then do
    d = self~impliedDecl(pn, nf~block)
  end
  gone = (an == .nil)
  if \gone then gone = (an~kind == "STAR")
  if gone then do
    if d~optional \== 1 then self~refuse("ARGUMENTS", "no argument is given for the parameter" pn "of" procName", which is not OPTIONAL")
    nf~vars[pn] = .PlOmitted~new(pn)
    return
  end
  if d~stg == "CTL" then do
    /* a CONTROLLED parameter is the whole stack of generations of its argument */
    thing = .nil
    if an~kind == "REF" then if an~ptr == .nil & an~parts~items = 1 then if an~parts[1]~args == .nil then thing = self~lookup(f, an~parts[1]~name)
    if \thing~isA(.PlCtl) then self~refuse("ARGUMENTS", "parameter" pn "of" procName "is CONTROLLED: the argument must be the name of a CONTROLLED variable")
    nf~vars[pn] = thing
    return
  end
  /* OPTIONS(BYVALUE) of the PROCEDURE, where the declaration of the parameter says nothing (LR, BYADDR or BYVALUE) */
  byVal = (d~byValue == 1)
  if \byVal then if nf~block~allByValue == 1 then if d~byAddr \== 1 then do
    if d~dims \== .nil | d~kids \== .nil | d~like \== .nil then self~refuse("ARGUMENTS", "parameter" pn "of" procName "is an array or a structure and the procedure has OPTIONS(BYVALUE), which is for single values only: declare it BYADDR")
    byVal = .true
  end
  got = self~evArg(an, f)
  if d~dims \== .nil | d~kids \== .nil | d~like \== .nil then do
    one = .nil
    if got~isA(.PlVal) then one = got
    else if got~isA(.PlVar) then if got~t~kind \== "AREA" then one = self~load(got)
    if one \== .nil & self~dialect~subsetG then self~refuse("ARGUMENTS", "parameter" pn "of" procName "is an array or a structure and is passed one value: in AS/400 PL/I the argument must be one of the same shape (manual, Correspondence of arguments and parameters)")
    if one \== .nil then do
      /* one value for an array or a structure: a new one of the parameter's own shape, */
      /* with the value in every element, as an assignment of the value would give it   */
      what = (d~dims \== .nil)~?("an array", "a structure")
      if d~dims \== .nil then do b over d~dims
        if b~star == 1 then self~refuse("ARGUMENTS", "parameter" pn "of" procName "is an array with the bound * and is passed one value, which has no bounds to give it")
      end
      made = self~alloc(d, nf)
      self~store(made, one)
      self~note("DUMMY_ARGUMENT", "parameter" pn "of" procName "is" what "and the argument is one value: a new" what~word(2) "with that value in every element is passed, and what" procName "stores in it is lost")
      nf~vars[pn] = made
      return
    end
  end
  if got~isA(.PlVal) then do
    t = self~typeOf(d, nf, self~lengthHint(got))
    st = .PlVar~new(t, pn)
    st~v = self~convert(got, t)
    nf~vars[pn] = st
    return
  end
  if got~isA(.PlVar) then if got~t~kind == "AREA" then do
    /* an area is handed over as it is, and only to a parameter of its size */
    t = self~typeOf(d, nf, .nil)
    if t~sig \== got~t~sig & self~dialect~name == "f" then do
      /* C28-8201, chapter 14: the argument is assigned to a dummy area of the size of the parameter */
      st = self~alloc(d, nf)
      self~assignArea(st, got)
      self~note("DUMMY_ARGUMENT", got~name "is an AREA of size" got~t~len "and parameter" pn "of" procName "one of size" t~len": a copy is passed, and what" procName "allocates or stores in it is lost")
      nf~vars[pn] = st
      return
    end
    if t~sig \== got~t~sig then self~refuse("ARGUMENTS", "parameter" pn "of" procName "is" t~text "of size" t~len "and is passed" got~t~text "of size" got~t~len": an AREA is passed only to an AREA of the same size")
    nf~vars[pn] = got
    return
  end
  if got~isA(.PlVar) then do
    if byVal then do
      /* BYVALUE: the procedure has its own value, the caller's is not touched */
      t = self~typeOf(d, nf, self~lengthHint(self~load(got)))
      st = .PlVar~new(t, pn)
      st~v = self~convert(self~load(got), t)
      nf~vars[pn] = st
      return
    end
    if got~v == .nil & got~t~isString then hint = got~t~len
    else hint = self~lengthHint(.PlVal~new(got~v, got~t))
    /* CHAR(*) takes the length of the argument; VARYING to a parameter that is not: the current length */
    if d~lenStar == 1 & got~t~isString then if \(got~t~varying = 1 & d~varying \== 1 & got~v \== .nil) then hint = got~t~len
    t = self~typeOf(d, nf, hint)
    if t~sig == got~t~sig then do
      nf~vars[pn] = got
      return
    end
    self~note("DUMMY_ARGUMENT", an~parts[1]~name "is" got~t~text "and parameter" pn "of" procName "is" t~text": a copy is passed, and what" procName "stores in" pn "is lost")
    st = .PlVar~new(t, pn)
    st~v = self~convert(self~load(got), t)
    nf~vars[pn] = st
    return
  end
  if an~kind == "REF" then if got~isA(.PlArray) | got~isA(.PlStruct) then do
    why = self~misfit(d, got, nf, .false)
    if why \== "" then if self~shapeFits(d, got, nf) then do
      nf~vars[pn] = self~convertedCopy(d, got, nf)
      self~note("DUMMY_ARGUMENT", an~parts[1]~name "is not declared as parameter" pn "of" procName":" why". A converted copy is passed, and what" procName "stores in" pn "is lost")
      return
    end
    if why \== "" then self~refuse("ARGUMENTS", "parameter" pn "of" procName "is not declared as what is passed to it:" why". Only the types of single values may differ: then a converted copy is passed")
    /* the members are known by the names of the parameter's own declaration */
    if \self~sameNames(d, got) then got = self~renamed(d, got)
  end
  nf~vars[pn] = got

/* .true when only the types of single values differ and each can be converted: then a   */
/* dummy argument is made (LR, Dummy arguments). A string length of * is not allowed in */
/* an aggregate that needs one (LR, Simple parameter bounds, lengths, and sizes)        */
::method shapeFits
  use arg d, obj, f, element = .false
  if d~structType \== .nil then return .false
  if obj~isA(.PlArray) & \element then do
    if d~dims == .nil | obj~cells~items = 0 then return .false
    /* the bounds, with no regard to what the elements are */
    if d~dims~items \= obj~dims~items then return .false
    i = 0
    do b over d~dims
      i = i + 1
      if b~star == 1 then iterate
      lo = 1
      if b~lo \== .nil then lo = self~intOf(self~ev(b~lo, f))
      if lo \= obj~dims[i][1] | self~intOf(self~ev(b~hi, f)) \= obj~dims[i][2] then return .false
    end
    return self~shapeFits(d, obj~cells[1], f, .true)
  end
  if obj~isA(.PlStruct) then do
    if d~kids == .nil | obj~isUnion | d~unionAttr == 1 then return .false
    if \element & d~dims \== .nil then return .false
    if d~kids~items \= obj~names~items then return .false
    i = 0
    do k over d~kids
      i = i + 1
      if \self~shapeFits(k, obj~kids[obj~names[i]], f) then return .false
    end
    return .true
  end
  if \obj~isA(.PlVar) | d~kids \== .nil then return .false
  if d~dims \== .nil & \element then return .false
  if d~lenStar == 1 then return .false
  kinds = "CHAR BIT PIC FIXED FLOAT CPLX"
  if kinds~wordPos(obj~t~kind) = 0 then return obj~t~sig == self~typeOf(d, f, .nil)~sig
  return kinds~wordPos(self~typeOf(d, f, .nil)~kind) > 0

/* a new aggregate declared as the parameter is, with the values of the argument converted */
::method convertedCopy
  use arg d, obj, f
  new = self~emptyCopy(d, obj, f, .false)
  self~mapStorage(new, d)
  self~setHome(new)
  to = .array~new
  from = .array~new
  self~leaves(new, to)
  self~leaves(obj, from)
  i = 0
  do v over from
    i = i + 1
    /* an element that has no value yet has none in the copy */
    if v~v == .nil & v~bad == .nil then iterate
    self~store(to[i], self~load(v))
  end
  return new

::method emptyCopy
  use arg d, obj, f, element
  if obj~isA(.PlArray) & \element then do
    cells = .array~new(obj~cells~items)
    do c over obj~cells
      cells~append(self~emptyCopy(d, c, f, .true))
    end
    return .PlArray~new(d~name, obj~dims, cells)
  end
  if obj~isA(.PlStruct) then do
    new = .PlStruct~new(d~name)
    i = 0
    do k over d~kids
      i = i + 1
      new~add(k~name, self~emptyCopy(k, obj~kids[obj~names[i]], f, .false))
    end
    return new
  end
  return .PlVar~new(self~typeOf(d, f, .nil), d~name)

/* .true when the members of obj have the names that the declaration d gives them */
::method sameNames
  use arg d, obj
  if obj~isA(.PlArray) then do
    if obj~cells~items = 0 then return .true
    return self~sameNames(d, obj~cells[1])
  end
  if \obj~isA(.PlStruct) then return .true
  if d~structType \== .nil | d~kids == .nil then return .true
  i = 0
  do k over d~kids
    i = i + 1
    nm = obj~names[i]
    if nm \== k~name then return .false
    if \self~sameNames(k, obj~kids[nm]) then return .false
  end
  return .true

/* the same storage under the names of the declaration d: new arrays and structures */
/* around the very same elements                                                    */
::method renamed
  use arg d, obj
  if obj~isA(.PlArray) then do
    cells = .array~new(obj~cells~items)
    do c over obj~cells
      cells~append(self~renamed(d, c))
    end
    new = .PlArray~new(d~name, obj~dims, cells)
  end
  else if obj~isA(.PlStruct) then do
    new = .PlStruct~new(d~name)
    new~isUnion = obj~isUnion
    new~cell = obj~cell
    new~structType = obj~structType
    i = 0
    do k over d~kids
      i = i + 1
      new~add(k~name, self~renamed(k, obj~kids[obj~names[i]]))
    end
  end
  else return obj
  new~areaData = obj~areaData
  new~areaOff = obj~areaOff
  new~origin = obj~origin
  return new

/* what of an aggregate argument does not fit the parameter's declaration; "" when it fits */
::method typeWords
  use arg set
  if set == .nil then return "no structure TYPE"
  return "TYPE" set~name

::method misfit
  use arg d, obj, f, element
  if d~like \== .nil then self~applyLike(d, f)
  if obj~isA(.PlArray) & \element then do
    if d~dims == .nil then return "an array is passed and" d~name "is not declared as one"
    if d~dims~items \= obj~dims~items then return "the number of dimensions differs"
    i = 0
    do b over d~dims
      i = i + 1
      if b~star == 1 then iterate
      if b~hi~kind \== "NUM" then iterate
      lo = 1
      if b~lo \== .nil then do
        if b~lo~kind \== "NUM" then iterate
        lo = self~intOf(self~ev(b~lo, f))
      end
      hi = self~intOf(self~ev(b~hi, f))
      have = obj~dims[i]
      if lo \= have[1] | hi \= have[2] then return "the bounds are declared" lo":"hi "and are" have[1]":"have[2]
    end
    if obj~cells~items = 0 then return ""
    return self~misfit(d, obj~cells[1], f, .true)
  end
  if obj~isA(.PlStruct) then do
    if d~kids == .nil then return "a structure is passed and" d~name "is not declared as one"
    if (d~unionAttr == 1) \= obj~isUnion then return "one of them is a UNION and the other is not"
    if d~structType \== obj~structType then return d~name "is of" self~typeWords(d~structType) "and what is passed is of" self~typeWords(obj~structType)
    if d~structType \== .nil then return ""
    if d~kids~items \= obj~names~items then return "the structure has" obj~names~items "members and" d~name "is declared with" d~kids~items
    i = 0
    do k over d~kids
      i = i + 1
      why = self~misfit(k, obj~kids[obj~names[i]], f, .false)
      if why \== "" then return why
    end
    return ""
  end
  if obj~isA(.PlArray) then return "an array within the structure differs"
  if d~kids \== .nil then return d~name "is declared as a structure and one value is there"
  if d~dims \== .nil & \element then return d~name "is declared as an array and one value is there"
  if d~lenStar == 1 then do
    /* the length is that of the argument; whether it is VARYING must agree */
    if d~str \== obj~t~kind then return d~name "is" d~str"(*) and what is passed is" obj~t~text
    t = self~typeOf(d, f, obj~t~len)
    if t~sig == obj~t~sig then return ""
    return d~name "is" t~text "and what is passed is" obj~t~text
  end
  if d~str \== .nil then if d~lenE \== .nil then if d~lenE~kind \== "NUM" then return ""
  t = self~typeOf(d, f, self~lengthHint(.PlVal~new(obj~v, obj~t)))
  if t~sig \== obj~t~sig then return d~name "is" t~text "and what is passed is" obj~t~text
  return ""

::method lengthHint
  use arg val
  if val~v == .nil then return .nil
  if val~t~isString then return val~v~length
  if val~t~kind == "PIC" then return val~t~len
  /* a locator, label, entry, file or area has no length to pass on */
  if "PTR OFFSET AREA LABEL ENTRY FILE ORD CPLX"~wordPos(val~t~kind) > 0 then return .nil
  return self~toChar(val)~length

/* an argument: storage when it names a variable, else a value */
::method evArg
  use arg an, f
  /* a call of an element of an array of entry variables is a value, not storage */
  if an~kind == "REF" then if an~callArgs \== .nil then return self~scalar(self~ev(an, f))
  if an~kind \== "REF" then do
    /* an expression with an array in it is a new array: the procedure gets */
    /* that, and what it stores there is lost. (A) is such an expression.   */
    got = self~ev(an, f)
    if got~isA(.PlArray) then do
      if an~kind == "PAREN" then got = self~arrayExpr(an, f, got)
      self~note("DUMMY_ARGUMENT", "an array expression is an argument: the procedure gets a new array, and what it stores there is lost")
      return got
    end
    return self~scalar(got)
  end
  first = an~parts[1]
  if an~ptr == .nil then do
    thing = self~lookup(f, first~name)
    if thing == .nil then do
      if self~findMember(f, first~name, .nil) == .nil then if self~isBuiltinName(first~name) then return self~evRef(an, f)
    end
    else do
      if thing~isA(.PlEntry) then do
        if first~args \== .nil then return self~evRef(an, f)
        return thing
      end
      if thing~isA(.PlLabel) | thing~isA(.PlFile) then return thing
      if thing == "BUILTIN" then return self~evRef(an, f)
    end
  end
  st = self~resolveRef(an, f)
  /* a named constant is passed as a constant is: the procedure gets a copy */
  if st~isA(.PlVar) then if st~constant = 1 then return self~load(st)
  return st

/* -------------------------------------------------------- allocation */
::method alloc
  use arg d, f
  if d~like \== .nil then self~applyLike(d, f)
  if d~noInit == 1 | d~nullInit == 1 then self~initAttributes(d)
  if d~dims \== .nil then do
    dims = .array~new
    total = 1
    do b over d~dims
      if b~star == 1 then if d~initList \== .nil & d~dims~items = 1 & self~dialect~name \== "f" & \self~dialect~subsetG then do
        /* DCL A(*) FIXED INIT(2,3,5): as many elements as there are values (LR, DIMENSION attribute) */
        self~countable(d, d~initList)
        vals = .array~new
        self~flattenInit(d~initList, f, vals, 2000001)
        total = vals~items
        dims~append(.array~of(1, total))
        iterate
      end
      if b~star == 1 then self~refuseAt(d~line, "DECLARE", "the bound * of" d~name "can only be used for a parameter that is passed an array")
      lo = 1
      if b~lo \== .nil then lo = self~intOf(self~ev(b~lo, f))
      hi = self~intOf(self~ev(b~hi, f))
      if b~refer \== .nil then hi = self~referExtent(b~refer, hi, lo - 1)
      if self~dialect~name == "f" then if lo < -32768 | hi > 32767 then self~noteAt(d~line, "NOT_IN_F", "the bounds" lo":"hi "of" d~name": PL/I (F) takes bounds from -32768 to 32767")
      if hi < lo then if \(b~refer \== .nil & hi = lo - 1) then self~refuseAt(d~line, "DECLARE", "the bounds" lo":"hi "of" d~name "hold no element")
      dims~append(.array~of(lo, hi))
      total = total * (hi - lo + 1)
    end
    if total > 2000000 then self~refuseAt(d~line, "DECLARE", d~name "has" total "elements; the limit is 2000000")
    /* the members of an array of structures take their INITIAL lists across */
    /* all the elements, so the lists wait until every element is there      */
    held = (d~kids \== .nil)
    if held then self~initHold = self~initHold + 1
    cells = .array~new(total)
    do i = 1 to total
      cells[i] = self~allocOne(d, f)
    end
    if held then self~initHold = self~initHold - 1
    arr = .PlArray~new(d~name, dims, cells)
    if d~initList \== .nil then if self~initHold = 0 then self~initArray(arr, d~initList, f)
    self~mapStorage(arr, d)
    if held then if self~initHold = 0 then self~spreadInit(d, cells, f)
    self~setHome(arr)
    return arr
  end
  st = self~allocOne(d, f)
  self~mapStorage(st, d)
  if d~initList \== .nil & (d~kids == .nil | d~structType \== .nil) then if self~initHold = 0 then self~initScalar(st, d~initList, f)
  if d~kids \== .nil then self~setHome(st)
  return st

/* every value of an aggregate remembers it; the outermost one is the last to say so */
::method setHome
  use arg top
  vars = .array~new
  self~leaves(top, vars)
  do v over vars
    v~home = top
  end

/* A pointer to one element or member, and a BASED variable longer than it:  */
/* the machine reads on into what follows, inside the same level-1 variable. */
/* Gives (the whole, where base starts in it), or .nil where that cannot be  */
/* known.                                                                    */
/* padding has no storage here: a store that would be lost in it is refused */
/* (zero bytes read back as they were stored, so they pass)                 */
::method padStore
  use arg who, pads, data
  q = pads~pos("P")
  do while q > 0 & q <= data~length
    if data~substr(q, 1) \== "00"x then self~refuse("PADDING_WRITTEN", "a store into" who "puts data in its padding, where this interpreter keeps nothing; on the real machine it would stay there and could be read back")
    q = pads~pos("P", q + 1)
  end

::method notePadding
  use arg who
  self~note("PADDING_SEEN", who": it takes in padding, which shows here as zero bytes; on the real machine its content is not promised")

::method within
  use arg base
  mine = .array~new
  self~leaves(base, mine)
  if mine~items = 0 then return .nil
  first = mine[1]
  top = first~home
  if top == .nil then return .nil
  if first~t~kind == "BIT" then do
    if first~bitRun == .nil then return .nil
    if first~bitRun[1] \== first | first~bitPos // 8 > 0 then return .nil
  end
  if \self~layoutable(top) then return .nil
  vars = .array~new
  self~leaves(top, vars)
  pos = 0
  k = 0
  do v over vars
    /* storage that is itself a view of other storage is not followed */
    if v~overlay \== .nil then return .nil
    k = k + 1
    if k > 1 then pos = pos + v~pad
    if v == first then return .array~of(top, pos)
    pos = pos + self~recordSize(v)
  end
  return .nil

/* Give each member of an array of structures its INITIAL list: the list */
/* runs over the elements in order, as for an array of its own.          */
::method spreadInit
  use arg d, objs, f
  /* the INITIAL values of a type reach a variable through VALUE(:t:) only */
  if d~structType \== .nil then return
  self~spreadMembers(d, objs, f)

::method spreadMembers
  use arg d, objs, f
  n = 0
  do k over d~kids
    kn = k~name
    if kn == "*" then do
      n = n + 1
      kn = "*"n
    end
    subs = .array~new
    do o over objs
      c = o~kids[kn]
      if c~isA(.PlArray) then do x over c~cells
        subs~append(x)
      end
      else subs~append(c)
    end
    if k~kids \== .nil & k~structType == .nil then self~spreadMembers(k, subs, f)
    else if k~initList \== .nil then do
      vals = .array~new
      self~flattenInit(k~initList, f, vals, subs~items)
      i = 0
      do v over vals
        i = i + 1
        if i > subs~items then leave
        if v \== "SKIP" then self~store(subs[i], v)
      end
    end
  end

/* Work out where the single values of new storage lie: wanted where the  */
/* flavour aligns the members of a structure, and wherever there are bit  */
/* strings, which share bytes.                                            */
::method mapStorage
  use arg st, d
  probe = st
  if st~isA(.PlArray) then do
    if st~cells~items = 0 then return
    probe = st~cells[1]
  end
  lv = .array~new
  self~leaves(probe, lv)
  hasBit = .false
  do v over lv
    if v~t~kind == "BIT" | v~t~kind == "RAW" then hasBit = .true
  end
  if \hasBit then if d~kids == .nil | \self~dialect~aligns then return
  unit = self~mapUnit(st, d, \self~dialect~aligns)
  if unit == .nil then return
  self~settleBits(st, unit[3])

::method allocOne
  use arg d, f
  if d~kids \== .nil then do
    st = .PlStruct~new(d~name)
    if d~structType \== .nil then st~structType = d~structType
    if d~unionAttr == 1 then do
      st~isUnion = .true
      st~cell = .PlVar~new(.PlType~raw(0), d~name)
    end
    typed = (d~structType \== .nil)
    if typed then self~initHold = self~initHold + 1
    n = 0
    do k over d~kids
      kn = k~name
      if kn == "*" then do
        n = n + 1
        kn = "*"n
      end
      if k~valueE \== .nil then self~refuseAt(k~line, "DECLARE", k~name": a structure of named constants (VALUE) has VALUE on every member at the end of a branch, and is not taken by LIKE here")
      if k~areaAttr == 1 then self~refuseAt(k~line, "DECLARE", "an AREA that is a member of a structure is not supported:" d~name)
      self~allocDepth = self~allocDepth + 1
      st~add(kn, self~alloc(k, f))
      self~allocDepth = self~allocDepth - 1
    end
    if typed then self~initHold = self~initHold - 1
    return st
  end
  st = .PlVar~new(self~typeOf(d, f, .nil), d~name)
  if st~t~kind == "AREA" then st~v = .PlAreaData~new(st~t~len)
  if d~isEntry == 1 then do
    st~entryDecl = d
    self~entryVars = .true
  end
  return st

/* the declaration of a member of d, at any level below it, .nil when there is none */
::method declBelow
  use arg d, name, asking
  if d~kids == .nil then return .nil
  do k over d~kids
    if k~name == name & k \== asking then return k
  end
  found = .nil
  do k over d~kids
    /* the names that another LIKE brings are not there yet when a LIKE is taken up (LR, LIKE attribute) */
    if k~fromLike == 1 then iterate
    y = self~declBelow(k, name, asking)
    if y == .nil then iterate
    if found \== .nil then self~refuseAt(asking~line, "DECLARE", asking~name "LIKE:" name "is found more than once under" d~name"; qualify it")
    found = y
  end
  return found

::method applyLike
  use arg d, f
  name = d~like~parts[1]~name
  g = f
  src = .nil
  do while g \== .nil & src == .nil
    if g~block~declMap \== .nil then do
      src = g~block~declMap[name]
      /* a minor structure by its own name */
      if src == .nil then do x over g~block~declMap~allItems
        if x == d | x~kids == .nil | x~fromLike == 1 then iterate
        y = self~declBelow(x, name, d)
        if y \== .nil then do
          if src \== .nil then self~refuseAt(d~line, "DECLARE", d~name "LIKE" name":" name "is found more than once; qualify it")
          src = y
        end
      end
    end
    g = g~parent
  end
  /* LIKE A.G: the minor structure G of A */
  do i = 2 to d~like~parts~items while src \== .nil
    name = name"."d~like~parts[i]~name
    if src~like \== .nil then self~applyLike(src, f)
    src = self~declBelow(src, d~like~parts[i]~name, d)
  end
  if src == .nil then self~refuseAt(d~line, "DECLARE", d~name "LIKE" name": no structure of that name is declared")
  if src~like \== .nil then do
    if d~likeBusy == 1 then self~refuseAt(d~line, "DECLARE", d~name "LIKE" name": the two are LIKE one another, and neither has members")
    d~likeBusy = 1
    self~applyLike(src, f)
    d~remove("LIKEBUSY")
  end
  if src~kids == .nil then self~refuseAt(d~line, "DECLARE", d~name "LIKE" name":" name "is not a structure")
  if src~structType \== .nil then self~refuseAt(d~line, "DECLARE", d~name "LIKE" name":" name "has a structure TYPE; declare" d~name "with that TYPE")
  d~kids = src~kids
  d~fromLike = 1
  /* INDFOR: the same members, each a FIXED BIN(15) for the indicator of SQL (LR, INDFOR attribute) */
  if d~indFor == 1 then d~kids = self~indicators(src~kids, f)
  if src~unionAttr == 1 then d~unionAttr = 1
  d~like = .nil

::method indicators
  use arg kids, f
  list = .array~new
  do k over kids
    if k~like \== .nil then self~applyLike(k, f)
    n = .directory~new
    n~name = k~name
    n~line = k~line
    n~level = k~level
    if k~dims \== .nil then n~dims = k~dims
    if k~kids \== .nil then n~kids = self~indicators(k~kids, f)
    else do
      n~scale = "FIXED"
      n~base = "BIN"
      n~prec = 15
      n~arith = 1
    end
    list~append(n)
  end
  return list

/* NOINIT: no INITIAL counts; NULLINIT: what has none begins with 0, '' or NULL. Once for each declaration */
::method initAttributes
  use arg d, off = (d~noInit == 1), zero = (d~nullInit == 1)
  if d~noInit == 1 then do
    off = .true
    zero = .false
  end
  if d~kids \== .nil then do
    /* the members may be those of another variable, by LIKE */
    kids = .array~new
    do k over d~kids
      k = k~copy
      self~initAttributes(k, off, zero)
      kids~append(k)
    end
    d~kids = kids
  end
  else do
    if off then d~initList = .nil
    if zero & d~initList == .nil then do
      v = .nil
      if d~ptr == 1 | d~offsetAttr == 1 then v = .PlVal~new((d~ptr == 1 & (self~dialect~nullInit == "SYSNULL" | self~dialect~nullText \== "NULL"))~?(self~sysNull, "NULL"), .PlType~other("PTR"))
      else if d~str == "BIT" then v = .PlVal~new("", .PlType~bit(0))
      else if d~str \== .nil | d~pic \== .nil then v = .PlVal~new("", .PlType~char(0))
      else if d~lbl \== 1 & d~isEntry \== 1 & d~file \== 1 & d~areaAttr \== 1 & d~structType == .nil & d~ordSet == .nil then v = .PlVal~new(0, .PlType~fixed("DEC", 1, 0))
      if d~pic \== .nil then if .PlPic~new(d~pic)~numeric then v = .PlVal~new(0, .PlType~fixed("DEC", 1, 0))
      if v \== .nil then do
        x = .directory~new
        x~kind = "NUM"
        x~val = v~v
        x~pv = v
        one = .directory~new
        one~expr = x
        it = .directory~new
        it~toTheEnd = 1
        it~sub = .array~of(one)
        d~initList = .array~of(it)
      end
    end
  end
  d~noInit = .nil
  d~nullInit = .nil

::method initScalar
  use arg st, list, f
  it = list[1]
  if it~star == 1 then return
  if it~toTheEnd == 1 then do
    self~initScalar(st, it~sub, f)
    return
  end
  if it~factor \== .nil then do
    one = it~sub[1]
    if it~sub~items = 1 & one~expr \== .nil then do
      v = self~scalar(self~ev(one~expr, f))
      if v~t~isString then do
        s = v~v~copies(self~intOf(self~ev(it~factor, f)))
        self~store(st, .PlVal~new(s, (v~t~kind == "BIT")~?(.PlType~bit(s~length), .PlType~char(s~length))))
        return
      end
      self~store(st, v)
    end
    return
  end
  self~store(st, self~ev(it~expr, f))

::method initArray
  use arg arr, list, f
  vals = .array~new
  self~initLeft = .false
  self~flattenInit(list, f, vals, arr~cells~items)
  if self~initLeft then self~note("INITIAL_TOO_MANY", "INITIAL of the array" arr~name "has more values than the" arr~cells~items "elements: the rest is passed over and nothing is said (LR, INITIAL attribute)")
  if list~items = 1 & arr~cells~items > 1 then if list[1]~repeated \== .nil then if list[1]~repeated > 1 then,
    self~note("INIT_ONE_STRING", "INITIAL(("list[1]~repeated")'...') of the array" arr~name "is one string, repeated" list[1]~repeated "times, and goes into the first element only; the other elements have no value. For each element write INITIAL(("list[1]~repeated")(1)'...')")
  i = 0
  do v over vals
    i = i + 1
    if i > arr~cells~items then leave
    if v \== "SKIP" then self~store(arr~cells[i], v)
  end

/* INITIAL that gives an array its size: the factors are constants, and none is * */
::method countable
  use arg d, list
  do it over list
    if it~toTheEnd == 1 then self~refuseAt(d~line, "DECLARE", d~name "has * for its bound, and (*) in INITIAL: nothing says how many elements it has")
    if it~factor \== .nil then if it~factor~kind \== "NUM" then self~refuseAt(d~line, "DECLARE", d~name "has * for its bound: a factor in INITIAL must then be a constant (LR, DIMENSION attribute)")
    if it~sub \== .nil then self~countable(d, it~sub)
  end

::method flattenInit
  use arg list, f, vals, limit
  do it over list
    if vals~items >= limit then do
      if it~toTheEnd \== 1 then self~initLeft = .true
      return
    end
    select
      when it~star == 1 then vals~append("SKIP")
      when it~factor \== .nil | it~toTheEnd == 1 then do
        if it~toTheEnd == 1 then n = limit
        else n = max(0, self~intOf(self~ev(it~factor, f)))
        do n
          if vals~items >= limit then do
            if it~toTheEnd \== 1 then self~initLeft = .true
            leave
          end
          self~flattenInit(it~sub, f, vals, limit)
        end
      end
      otherwise vals~append(self~ev(it~expr, f))
    end
  end

/* DEFAULT ... VALUE: the length or precision of a name that is given none */
::method defaultValue
  expose dialect
  use arg d, name
  if d~valued == 1 then return d
  str = d~str
  if str == .nil then do
    if d~pic \== .nil | d~ptr == 1 | d~lbl == 1 | d~isEvent == 1 | d~isEntry == 1 | d~file == 1 | d~prec \== .nil then return d
    base = d~base
    scale = d~scale
    if base == .nil & scale == .nil & d~arith \== 1 then do
      if dialect~ansDefaults then do; base = "BIN"; scale = "FIXED"; end
      else if "IJKLMN"~pos(name~left(1)) > 0 then do; base = "BIN"; scale = "FIXED"; end
      else do; base = "DEC"; scale = "FLOAT"; end
    end
    if base == .nil then base = (dialect~ansDefaults)~?("BIN", "DEC")
    if scale == .nil then scale = (d~scaleQ == .nil & \dialect~ansDefaults)~?("FLOAT", "FIXED")
  end
  else if d~lenE \== .nil | d~lenStar == 1 then return d
  got = .nil
  do r over d~valueRules
    do one over r
      if str == .nil then do
        if one~str \== .nil then iterate
        if one~base \== base | one~scale \== scale then iterate
        this = one~prec one~scaleQ
      end
      else do
        if one~str \== str then iterate
        this = self~intOf(self~ev(one~lenE, .nil))
      end
      if got \== .nil then if this \== seen then self~refuseAt(d~line, "DECLARE", "two DEFAULT statements give" name "different values; which of them holds is not worked out here")
      got = one
      seen = this
    end
  end
  if got == .nil then return d
  if dialect~name == "f" | dialect~subsetG then self~refuseAt(d~line, "FLAVOUR", "the VALUE option of DEFAULT is not modelled in this flavour")
  d2 = d~copy
  d2~valued = 1
  if str == .nil then do
    /* a name with no attribute at all has both from its first letter */
    if d~base == .nil & d~scale == .nil & d~arith \== 1 then do
      d2~base = base
      d2~scale = scale
    end
    d2~prec = got~prec
    if got~scaleQ \== .nil & d2~scaleQ == .nil then d2~scaleQ = got~scaleQ
  end
  else d2~lenE = got~lenE
  return d2

/* the declaration of a name that has none, completed by the DEFAULT statements of a block */
::method impliedDecl
  use arg name, block
  d = .directory~new
  d~name = name
  d~line = block~line
  what = self~contexts[name]
  if what \== .nil then if \self~dialect~subsetG then do
    if what == "POINTER" then d~ptr = 1
    else d~areaAttr = 1
    return d
  end
  if self~defaultRules~items > 0 then if block~defaultScope \== .nil then call plApplyDefaults d, block~defaultScope
  return d

::method typeOf
  expose dialect
  use arg d, f, hint = .nil
  if d~tcache \== .nil then return d~tcache
  if d~datePat \== .nil then return self~dateType(d, f, hint)
  if d~ordSet \== .nil then return d~ordSet~type
  name = d~name
  if d~valueRules \== .nil then d = self~defaultValue(d, name)
  if d~pic \== .nil then do
    pic = .PlPic~new(d~pic)
    pic~blanksGo = self~dialect~subsetG
    if self~dialect~subsetG then if pic~numeric then if pic~p > 15 then self~refuseAt(d~line, "FLAVOUR", name": a picture has at most 15 digit positions in AS/400 PL/I (manual p. 12-20), and '"d~pic"' has" pic~p)
    if pic~problem \== "" then self~refuseAt(d~line, "PICTURE", pic~problem)
    if pic~pointNoV then self~noteAt(d~line, "PICTURE_POINT", "picture '"d~pic"' of" name "has a point and no V: the point is only printed, the number has no fraction")
    t = .PlType~picture(pic)
    d~tcache = t
    return t
  end
  if d~str \== .nil then do
    const = .false
    if d~lenStar == 1 then do
      if hint == .nil then self~refuse("DECLARE", "the length * of" name "can only be used for a parameter")
      len = hint
    end
    else if d~lenE == .nil then do
      len = 1
      const = .true
    end
    else do
      len = self~intOf(self~ev(d~lenE, f))
      const = (d~lenE~kind == "NUM")
      if d~lenRefer \== .nil then do
        len = self~referExtent(d~lenRefer, len, 0)
        const = .false
      end
    end
    if len < 0 then self~refuse("DECLARE", "the length" len "of" name "is negative")
    if len > 32767 & self~dialect~name == "f" then self~noteAt(d~line, "NOT_IN_F", "the length" len "of" name": a string has at most 32767 in PL/I (F)")
    vary = (d~varying == 1)
    if d~str == "CHAR" then t = .PlType~char(len, vary, (d~varKind == .nil)~?("", d~varKind))
    else t = .PlType~bit(len, vary)
    if const then d~tcache = t
    return t
  end
  if d~areaAttr == 1 then do
    if d~stg == "CTL" then self~refuseAt(d~line, "DECLARE", name": a CONTROLLED AREA is not supported")
    if d~dims \== .nil then self~refuseAt(d~line, "DECLARE", name": an array of areas is not supported")
    size = 1000
    if d~areaSize \== .nil then size = self~intOf(self~ev(d~areaSize, f))
    if size < 0 then self~refuseAt(d~line, "DECLARE", name": the size of an AREA cannot be below 0")
    if size > 32767 & self~dialect~name == "f" then self~noteAt(d~line, "NOT_IN_F", name": an AREA has at most 32767 bytes in PL/I (F)")
    return .PlType~area(size)
  end
  if d~offsetAttr == 1 then return .PlType~offsetOf(d~areaRef, f)
  if d~cplx == 1 then do
    if d~unsigned == 1 then self~refuseAt(d~line, "DECLARE", name": COMPLEX and UNSIGNED together are not supported")
    if d~pic \== .nil then self~refuseAt(d~line, "DECLARE", name": COMPLEX with a PICTURE is not supported")
    if d~str \== .nil | d~ptr == 1 then self~refuseAt(d~line, "DECLARE", name": COMPLEX is an attribute of arithmetic data")
    d2 = d~copy
    d2~remove("CPLX")
    t = .PlType~complexOf(self~typeOf(d2, f, hint))
    d~tcache = t
    return t
  end
  if d~unsigned == 1 then do
    if d~scale \== "FIXED" | d~base \== "BIN" | d~pic \== .nil | d~str \== .nil then,
      self~refuseAt(d~line, "DECLARE", name": UNSIGNED is taken with FIXED BINARY only; write both")
    p = d~prec
    if p == .nil then self~refuseAt(d~line, "DECLARE", name": give the precision of UNSIGNED FIXED BINARY")
    if d~scaleQ \== .nil then if d~scaleQ \= 0 then self~refuseAt(d~line, "DECLARE", name": a scale factor on UNSIGNED FIXED BINARY is not modelled")
    mp = self~maxP("BIN") + 1
    if p < 1 | p > mp then self~refuseAt(d~line, "DECLARE", name": UNSIGNED FIXED BINARY precision" p "is outside 1 to" mp)
    t = .PlType~ufixed(p)
    d~tcache = t
    return t
  end
  select
    when d~handleSet \== .nil then t = .PlType~handleTo(d~handleSet)
    when d~ptr == 1 then t = .PlType~other("PTR")
    when d~lbl == 1 then do
      if d~lblNames == .nil then t = .PlType~other("LABEL")
      else do
        t = .PlType~new("LABEL")
        t~labelNames = d~lblNames
      end
    end
    when d~isEntry == 1 then t = .PlType~other("ENTRY")
    when d~isEvent == 1 then t = .PlType~other("EVENT")
    when d~file == 1 then t = .PlType~other("FILE")
    when dialect~subsetG then do
      /* SC09-1156 p. 12-10, 12-11 and figure 12-1: a base or a scale must be given; BINARY and FIXED are the defaults */
      base = d~base
      scale = d~scale
      if base == .nil & scale == .nil then self~refuseAt(d~line, "DECLARE", name "has no data attribute. In this flavour ("dialect~name") there is no default by the first letter: give a base or a scale")
      if base == .nil then base = "BIN"
      if scale == .nil then scale = "FIXED"
      p = d~prec
      q = d~scaleQ
      if q == .nil then q = 0
      if scale == "FIXED" then do
        if p == .nil then p = (base == "BIN")~?(15, 5)
        if base == "BIN" & q \= 0 then self~refuseAt(d~line, "DECLARE", name": the scale factor of FIXED BINARY must be 0 in this flavour")
        if q < 0 | q > p then self~refuseAt(d~line, "DECLARE", name": the scale factor" q "must lie between 0 and the number of digits" p)
        if p < 1 | p > self~maxP(base) then self~refuseAt(d~line, "DECLARE", name": FIXED" base "precision" p "is outside 1 to" self~maxP(base))
        t = .PlType~fixed(base, p, q)
      end
      else do
        if p == .nil then p = (base == "BIN")~?(24, 7)
        if p > (base == "BIN")~?(53, 16) then self~refuseAt(d~line, "DECLARE", name": FLOAT" base "precision" p "is more than" (base == "BIN")~?(53, 16))
        mp = self~dialect~floatLimit(base)
        if p < 1 | p > mp then self~refuseAt(d~line, "DECLARE", name": FLOAT" base "precision" p "is outside 1 to" mp", the most this flavour ("self~dialect~name") has")
        t = .PlType~float(base, p)
      end
    end
    when d~scale == .nil & d~base == .nil & d~prec == .nil & d~arith \== 1 then do
      if dialect~ansDefaults then t = .PlType~fixed("BIN", 31, 0)
      else if "IJKLMN"~pos(name~left(1)) > 0 then t = .PlType~fixed("BIN", 15, 0)
      else t = .PlType~float("DEC", 6)
    end
    otherwise
      base = d~base
      if base == .nil then base = (dialect~ansDefaults)~?("BIN", "DEC")
      scale = d~scale
      if scale == .nil then do
        if d~scaleQ \== .nil | dialect~ansDefaults then scale = "FIXED"
        else do
          scale = "FLOAT"
          self~noteAt(d~line, "SCALE_DEFAULTED", name "is declared" (base == "BIN")~?("BINARY", "DECIMAL") "without FIXED or FLOAT: by the defaults of IBM it is FLOAT (other compilers make it FIXED). Say which is meant")
        end
      end
      if scale == "FIXED" then do
        p = d~prec
        if p == .nil then p = (base == "BIN")~?((dialect~ansDefaults)~?(31, 15), (dialect~ansDefaults)~?(10, 5))
        q = d~scaleQ
        if q == .nil then q = 0
        if q < 0 | q > p then if \dialect~lax("SCALE") then self~noteAt(d~line, "SCALE_OUTSIDE", name": the scale factor" q "lies outside 0 to the precision" p". The compiler flags it by default, which is RULES(NOLAXSCALE)")
        mp = self~maxP(base)
        if p > mp | p < 1 then self~refuseAt(d~line, "DECLARE", name": FIXED" base "precision" p "is outside 1 to" mp", the most this flavour ("dialect~name") allows")
        t = .PlType~fixed(base, p, q)
      end
      else do
        p = d~prec
        if p == .nil then p = (base == "BIN")~?(21, 6)
        mp = self~dialect~floatLimit(base)
        if p < 1 | p > mp then self~refuseAt(d~line, "DECLARE", name": FLOAT" base "precision" p "is outside 1 to" mp", the most this flavour ("self~dialect~name") has")
        t = .PlType~float(base, p)
      end
  end
  d~tcache = t
  return t

::method intOf
  use arg val
  return self~arithOf(self~scalar(val))~v~trunc

::method scalar
  use arg x
  if x~isA(.PlVal) then return x
  if x~isA(.PlVar) then return self~load(x)
  self~refuse("AGGREGATE", "an array or structure is used where one value is needed; array and structure expressions are not supported")

/* ------------------------------------------------------- name lookup */
/* block by block outwards. A member of a structure of an inner block, named by itself, comes before */
/* what an outer block has under that name (LR, Structure and union qualification): .nil then, and   */
/* findMemberPath gives it                                                                           */
::method lookup
  use arg f, name
  g = f
  do while g \== .nil
    t = g~vars[name]
    if t \== .nil then return t
    if g~pending \== .nil then do
      t = self~declareEarly(g, name)
      if t \== .nil then return t
    end
    mi = g~block~memberIndex
    if mi \== .nil then if mi~hasIndex(name) then return .nil
    g = g~parent
  end
  return .nil

/* where only a procedure, a label, a file or a condition can be meant */
::method lookupAny
  use arg f, name
  g = f
  do while g \== .nil
    t = g~vars[name]
    if t == .nil then if g~pending \== .nil then t = self~declareEarly(g, name)
    if t \== .nil then return t
    g = g~parent
  end
  return .nil

/* a structure member by its unqualified name: (root thing, path of names) */
::method findMemberPath
  use arg f, name
  g = f
  do while g \== .nil
    mi = g~block~memberIndex
    if mi \== .nil then do
      paths = mi[name]
      if paths \== .nil then do
        if paths~items > 1 then self~refuse("AMBIGUOUS", name "is a member of more than one structure here; qualify it, as in" paths[1][1]"."name)
        root = g~vars[paths[1][1]]
        if root == .nil then if g~pending \== .nil then root = self~declareEarly(g, paths[1][1])
        if root \== .nil then return .array~of(root, paths[1])
      end
    end
    g = g~parent
  end
  return .nil

::method findMember
  use arg f, name, ptrNode
  mp = self~findMemberPath(f, name)
  if mp == .nil then return .nil
  st = self~rootStorage(mp[1], ptrNode, f)
  path = mp[2]
  do i = 2 to path~items
    if st~isA(.PlArray) then return st
    st = st~kids[path[i]]
  end
  return st

/* the storage behind a declared thing; BASED goes through its pointer */
::method rootStorage
  use arg thing, ptrNode, f
  if thing~isA(.PlBased) then do
    d = thing~decl
    pn = ptrNode
    pf = f
    if pn == .nil then do
      pn = d~basedRef
      pf = thing~frame
      if pn == .nil then self~refuse("BASED", d~name "is BASED with no pointer named, and is used without one (P->"d~name")")
    end
    pv = self~scalar(self~ev(pn, pf))
    if pv~t~kind == "OFFSET" then tgt = self~offsetTarget(pv, d~name)
    else do
      if pv~t~kind \== "PTR" then self~refuse("TYPE", "what stands before -> is" pv~t~text", not a POINTER")
      if pv~t~handleOf \== .nil then self~refuse("TYPE", "what stands before -> is" pv~t~text": a handle is followed by =>, or made a pointer by PTRVALUE")
      tgt = pv~v
    end
    if tgt~isA(.String) then self~refuse("NULL_POINTER", d~name "is reached through a pointer that is NULL")
    if tgt~freed = 1 then do
      why = "that has been freed"
      ended = tgt
      if tgt~isA(.PlPlace) then ended = tgt~top
      if self~endedStorage[ended] \== .nil then why = "of a block that has ended: AUTOMATIC storage goes when its block does"
      self~refuse("USE_AFTER_FREE", d~name "is reached through a pointer to storage" why)
    end
    if tgt~isA(.PlPlace) then return self~atPlace(tgt, d, thing~frame)
    if tgt~origin == d then return tgt
    if tgt~sig \== self~declSig(d, thing~frame) then return self~viewOf(thing, tgt, 0, .true, .false)
    /* the buffer of READ SET, a COMMAREA or a PCB has its value in bytes, also when it is of just this type */
    if tgt~isA(.PlVar) then if tgt~recBytes \== .nil then return self~overlayView(tgt, d, thing~frame, 0, .true)
    return tgt
  end
  if thing~isA(.PlDefined) then do
    d = thing~decl
    off = 0
    if d~baseFound \== 1 then self~noCircle(thing)
    if d~isub == 1 then return self~isubArray(d, thing~frame)
    if d~posE \== .nil then off = self~intOf(self~ev(d~posE, thing~frame)) - 1
    if off < 0 then self~refuse("OVERLAY", d~name": POSITION must be 1 or more")
    base = self~resolveRef(d~defRef, thing~frame)
    if d~varying == 1 then self~refuse("OVERLAY", d~name "is DEFINED and VARYING: neither it nor its base can be (LR, String overlay defining)")
    if base~isA(.PlVar) then if base~t~varying = 1 then self~refuse("OVERLAY", d~name "is DEFINED on" base~name", which is VARYING: its first bytes are its length and not characters (LR, String overlay defining)")
    if self~bitClass(d) then if self~bitStorage(base) then return self~viewOf(thing, base, off, .false, .true)
    return self~viewOf(thing, base, off, .false, .false)
  end
  if ptrNode \== .nil then self~refuse("BASED", "-> is used with a name that is not declared BASED")
  if thing~isA(.PlCtl) then do
    if thing~stack~items = 0 then self~refuse("CONTROLLED", thing~decl~name "is CONTROLLED and has not been allocated")
    return thing~stack[thing~stack~items]
  end
  return thing

/* ------------------------------------------------- one layout over another */
/* The bytes of storage are those of a record: characters, pictures, packed   */
/* decimal, binary in the byte order of the flavour. A view is fresh storage  */
/* of the other declaration, filled from those bytes; a store into the view   */
/* writes the bytes back.                                                     */
::method layoutable
  use arg st
  leaves = .array~new
  self~leaves(st, leaves)
  do v over leaves
    k = v~t~kind
    if k == "BIT" then do
      if v~bitRun == .nil then return .false
      iterate
    end
    if k == "RAW" then iterate
    if k == "CPLX" then do
      if v~t~partType~kind == "FLOAT" then if self~dialect~floatBytes(v~t~partType) = 0 then return .false
      iterate
    end
    if k \== "CHAR" & k \== "PIC" & k \== "FIXED" & k \== "FLOAT" & k \== "PTR" & k \== "OFFSET" then return .false
    if k == "FLOAT" then if self~dialect~floatBytes(v~t) = 0 then return .false
  end
  return .true

/* (bytes, mask): mask has 1 for a byte that holds a value and 0 for one never set */
::method rawBytes
  use arg st, asRecord = .false
  leaves = .array~new
  self~leaves(st, leaves)
  bytes = .mutableBuffer~new
  mask = .mutableBuffer~new
  pads = .mutableBuffer~new
  self~storageView = \asRecord
  /* padding in front of a member belongs to the structure, not to the member */
  at = 0
  do v over leaves
    n = self~recordSize(v)
    at = at + 1
    if at > 1 then if v~pad > 0 then do
      pads~append("."~copies(bytes~length - pads~length))
      bytes~append("00"x~copies(v~pad))
      mask~append("1"~copies(v~pad))
      pads~append("P"~copies(v~pad))
    end
    if v~t~kind == "BIT" then do
      if n > 0 then do
        ri = self~runImage(v)
        bytes~append(ri[1])
        mask~append(ri[2])
      end
      iterate
    end
    if v~freed = 1 then self~refuse("USE_AFTER_FREE", v~name "lies in storage that has been freed")
    if v~bad \== .nil then do
      bytes~append(self~badBytes(v))
      mask~append("1"~copies(n))
    end
    else if v~v == .nil & v~part \== .nil then do
      if asRecord & v~part~items > 2 then bytes~append(v~part[3])
      else if asRecord & v~t~kind == "CHAR" & v~t~varying \= 1 then bytes~append(self~dialect~toRecord(self~dialect~fromStorage(v~part[1])))
      else bytes~append(v~part[1])
      mask~append(v~part[2])
    end
    else if v~v == .nil then do
      bytes~append("00"x~copies(n))
      mask~append("0"~copies(n))
    end
    else do
      bytes~append(self~serialize(v))
      mask~append("1"~copies(n))
    end
  end
  self~storageView = .false
  pads~append("."~copies(bytes~length - pads~length))
  /* the third item marks the padding with P; it is as long as the others */
  return .array~of(bytes~string, mask~string, pads~string)

/* Where the characters of records are ASCII and those of storage EBCDIC, the same bytes have two images. */
/* rawBytes gives that of storage. This gives the other, as a record would have them, and a mask: 1 for    */
/* the bytes that are the same on the machine whatever the code (numbers, and what came out of a record    */
/* into a CHARACTER variable), 0 for characters that the program made itself. .nil: nothing to tell apart. */
::method recImage
  use arg st, always = .false
  if \self~twoCodes then return .nil
  if \always & \self~pairSeen then return .nil
  leaves = .array~new
  self~leaves(st, leaves)
  live = .false
  mask = .mutableBuffer~new
  at = 0
  do v over leaves
    n = self~recordSize(v)
    at = at + 1
    if at > 1 then mask~append("1"~copies(v~pad))
    k = v~t~kind
    select
      when k == "CHAR" & v~t~varying = 1 then mask~append("1"~copies(v~t~extraBytes) || "0"~copies(n - v~t~extraBytes))
      when k == "CHAR" then do
        one = "0"~copies(n)
        if v~v \== .nil then do
          if v~recAs \== .nil then if v~recAs[1] == v~v then one = v~recAs[3]
        end
        else if v~part \== .nil then if v~part~items > 2 then one = v~part[4]
        if one~pos("1") > 0 then live = .true
        mask~append(one)
      end
      when k == "PIC" then mask~append("0"~copies(n))
      otherwise mask~append("1"~copies(n))
    end
  end
  if \always & \live then return .nil
  self~quietImage = .true
  bytes = self~rawBytes(st, .true)[1]~string
  self~quietImage = .false
  return .array~of(bytes, mask~string)

/* the bytes as a number wants them: those of the record where the mask has 1, else those of storage */
::method recMixed
  use arg bytes, rec
  if rec[2]~pos("0") = 0 then return rec[1]
  out = bytes
  a = rec[2]~pos("1")
  do while a > 0
    z = rec[2]~pos("0", a)
    if z = 0 then z = rec[2]~length + 1
    out = out~overlay(rec[1]~substr(a, z - a), a)
    a = rec[2]~pos("1", z)
  end
  return out

/* does it have a CHARACTER variable of fixed length? */
::method hasText
  use arg st
  leaves = .array~new
  self~leaves(st, leaves)
  do v over leaves
    if v~t~kind == "CHAR" then return .true
  end
  return .false

/* A = B where B holds bytes of a record: A holds them too. Only for plain names, which can be looked up twice. */
::method recAlong
  use arg s, f
  n = s~rhs
  if n~kind \== "REF" then return
  if \self~recName(n) then return
  if \self~isVarRef(n, f) then return
  do t over s~targets
    if \self~recName(t) then return
    if \self~isVarRef(t, f) then return
  end
  from = .array~new
  src = self~resolveRef(n, f)
  if \(src~isA(.PlVar) | src~isA(.PlStruct) | src~isA(.PlArray)) then return
  self~leaves(src, from)
  do t over s~targets
    dest = .array~new
    st = self~resolveRef(t, f)
    if \(st~isA(.PlVar) | st~isA(.PlStruct) | st~isA(.PlArray)) then iterate
    self~leaves(st, dest)
    if dest~items \= from~items then iterate
    do i = 1 to dest~items
      a = from[i]
      b = dest[i]
      if a~recAs == .nil then iterate
      if b~t~kind \== "CHAR" | b~t~varying = 1 | a~v == .nil then iterate
      if a~recAs[1] \== a~v | b~v \== a~v~left(b~t~len) then iterate
      b~recAs = .array~of(b~v, a~recAs[2]~left(b~t~len, self~dialect~toRecord(" ")), a~recAs[3]~left(b~t~len, "0"))
      if b~overlay \== .nil then self~flushOverlay(b~overlay, b)
    end
  end

::method recName
  use arg n
  if n~kind \== "REF" then return .false
  if n~ptr \== .nil then if \self~recName(n~ptr) then return .false
  if n~callArgs \== .nil then return .false
  do p over n~parts
    if p~args \== .nil then do a over p~args
      if a~kind \== "NUM" then do
        if a~kind \== "REF" then return .false
        if a~parts~items > 1 | a~parts[1]~args \== .nil | a~ptr \== .nil then return .false
      end
    end
  end
  return .true

/* fill the leaves of st that touch the bytes from..to; pos is where st begins. REC: what recImage gave of the same bytes */
::method fillFrom
  use arg st, bytes, mask, pos, from, to, asRecord = .false, rec = .nil
  text = bytes
  if rec \== .nil then bytes = self~recMixed(bytes, rec)
  leaves = .array~new
  self~leaves(st, leaves)
  self~storageView = \asRecord
  at = 0
  do v over leaves
    n = self~recordSize(v)
    at = at + 1
    if at > 1 then pos = pos + v~pad
    if v~t~kind == "BIT" then do
      if n > 0 then if pos + n - 1 >= from & pos <= to then self~runFill(v, bytes~substr(pos, n), mask~substr(pos, n))
      pos = pos + n
      iterate
    end
    if pos + n - 1 >= from & pos <= to then do
      /* a value with even one byte never set is a value never set */
      isText = (rec \== .nil)
      if isText then isText = (v~t~kind == "PIC" | (v~t~kind == "CHAR" & v~t~varying \= 1))
      if mask~substr(pos, n)~pos("0") = 0 then do
        if isText then do
          self~deserialize(v, text, pos)
          if v~t~kind == "CHAR" then if rec[2]~substr(pos, n)~pos("1") > 0 then do
            v~recAs = .array~of(v~v, rec[1]~substr(pos, n), rec[2]~substr(pos, n))
            self~pairSeen = .true
          end
        end
        else if rec \== .nil & v~t~kind == "CHAR" then self~deserialize(v, text~overlay(bytes~substr(pos, v~t~extraBytes), pos), pos)
        else self~deserialize(v, bytes, pos)
        v~part = .nil
      end
      else do
        v~v = .nil
        v~bad = .nil
        v~part = .nil
        if mask~substr(pos, n)~pos("1") > 0 then do
          if isText & v~t~kind == "CHAR" then v~part = .array~of(text~substr(pos, n), mask~substr(pos, n), rec[1]~substr(pos, n), rec[2]~substr(pos, n))
          else v~part = .array~of(bytes~substr(pos, n), mask~substr(pos, n))
          self~partSeen = .true
        end
      end
    end
    pos = pos + n
  end
  self~storageView = .false

/* String overlay defining of the bit class (LR, DEFINED): the defined variable and the */
/* base are strings of bits, and POSITION counts bits. No bytes are looked at.           */
/* iSUB defining (LR, DEFINED): an array whose elements are elements of the base array, */
/* each found by working out the subscripts of the base with 1SUB, 2SUB ... put in       */
::method isubArray
  use arg d, f
  if d~posE \== .nil then self~refuse("OVERLAY", d~name": POSITION does not go with iSUB defining")
  if d~dims == .nil then self~refuse("OVERLAY", d~name "is DEFINED with iSUB and must be an array")
  parts = d~defRef~parts
  args = parts[parts~items]~args
  bare = d~defRef~copy
  last = parts[parts~items]~copy
  last~args = .nil
  list = parts~section(1, parts~items - 1)
  list~append(last)
  bare~parts = list
  base = self~resolveRef(bare, f)
  if \base~isA(.PlArray) then self~refuse("OVERLAY", d~name "is DEFINED with iSUB: the base must be an array of single values")
  keep = d~initList
  d~initList = .nil
  view = self~alloc(d, f)
  d~initList = keep
  if args~items \= base~dims~items then self~refuse("OVERLAY", d~name":" base~name "has" base~dims~items "dimensions and" args~items "subscripts are written")
  if view~cells[1]~sig \== base~cells[1]~sig | \base~cells[1]~isA(.PlVar) then self~refuse("OVERLAY", d~name "and" base~name "must be arrays of single values with the same attributes, for iSUB defining")
  nd = view~dims~items
  at = .array~new
  do b over view~dims
    at~append(b[1])
  end
  held = self~isubs
  cells = .array~new(view~cells~items)
  do i = 1 to view~cells~items
    self~isubs = at
    subs = .array~new
    do a over args
      subs~append(self~intOf(self~ev(a, f)))
    end
    off = base~offset(subs)
    if off > 0 then cells[i] = base~cells[off]
    else do
      /* an element that falls outside the base: an error only when it is used */
      none = .PlVar~new(view~cells[1]~t, d~name"("at~makeString("L", ",")"), which iSUB places outside" base~name",")
      none~freed = 1
      cells[i] = none
    end
    /* the next element, the last subscript moving first */
    do j = nd to 1 by -1
      at[j] = at[j] + 1
      if at[j] <= view~dims[j][2] then leave
      at[j] = view~dims[j][1]
    end
  end
  self~isubs = held
  return .PlArray~new(d~name, view~dims, cells)

::method bitClass
  use arg d
  if d~kids \== .nil then do
    do k over d~kids
      if \self~bitClass(k) then return .false
    end
    return .true
  end
  return d~str == "BIT" & d~varying \== 1 & d~aligned \== 1

::method bitStorage
  use arg st
  if \st~isA(.PlVar) & \st~isA(.PlArray) & \st~isA(.PlStruct) then return .false
  lv = .array~new
  self~leaves(st, lv)
  do v over lv
    if v~t~kind \== "BIT" then return .false
    if v~t~varying = 1 then return .false
    if v~bitBox > v~t~len then return .false
  end
  return lv~items > 0

/* the bits of storage of the bit class: a bit never set is a dot */
::method bitsOf
  use arg st
  lv = .array~new
  self~leaves(st, lv)
  s = .mutableBuffer~new
  do v over lv
    if v~freed = 1 then self~refuse("USE_AFTER_FREE", v~name "lies in storage that has been freed")
    if v~v == .nil then s~append("."~copies(v~t~len))
    else s~append(v~v~left(v~t~len, "0"))
  end
  return s~string

::method setBits
  use arg st, bits, from, to
  lv = .array~new
  self~leaves(st, lv)
  pos = 1
  do v over lv
    n = v~t~len
    if pos <= to & pos + n - 1 >= from then do
      new = bits~substr(pos, n)
      if new~pos(".") > 0 then new = .nil
      v~v = new
      v~bad = .nil
    end
    pos = pos + n
  end

::method bitView
  use arg base, d, f, off
  self~notConstant(base, "nothing can be DEFINED on it", .true)
  keep = d~initList
  d~initList = .nil
  view = self~alloc(d, f)
  d~initList = keep
  bits = self~bitsOf(base)
  lv = .array~new
  self~leaves(view, lv)
  need = 0
  do v over lv
    need = need + v~t~len
  end
  if off + need > bits~length then self~refuse("OVERLAY", d~name "needs" need "bits from position" (off + 1) "and" base~name "has" bits~length)
  self~setBits(view, bits~substr(off + 1, need), 1, need)
  link = .array~of(base, off, view, "BITS")
  do v over lv
    v~overlay = link
  end
  return view

/* A DEFINED on B and B on A: there is no storage anywhere */
::method noCircle
  use arg thing
  way = ""
  t = thing
  do while t~isA(.PlDefined)
    nm = t~decl~name
    if way~wordPos(nm) > 0 then self~refuse("OVERLAY", thing~decl~name "is DEFINED in a circle:" way~changeStr(" ", ", ") "and" nm "again")
    way = (way nm)~strip
    t = self~lookup(t~frame, t~decl~defRef~parts[1]~name)
  end
  thing~decl~baseFound = 1

/* One element of a view is asked for again and again, in a loop over a string as an array for example. The */
/* view is kept with the bytes that it was made from, and only what has changed since is read anew. Not kept: */
/* a view whose bounds and lengths are not constants, a record of READ SET, a UNION, and one that runs on   */
/* beyond its base                                                                                          */
::method viewOf
  use arg thing, base, off, pointed, bits
  d = thing~decl
  k = thing~kept
  if k \== .nil then if k[1] == base & k[2] = off then do
    if bits then now = .array~of(self~bitsOf(base), "")
    else now = self~rawBytes(base)
    rec = .nil
    if \bits then if self~twoCodes then rec = self~recImage(base, k[7])
    key = ""
    if rec \== .nil then key = rec[1] || rec[2]
    if now[1] == k[3] & now[2] == k[4] & key == k[8] then return k[5]
    if key \== k[8] then do
      from = off + 1
      to = off + k[6]
      if key~length = k[8]~length then do
        /* the two halves of the key: only the bytes that changed */
        half = key~length / 2
        a = 1
        do a = 1 while a <= half
          if key~subchar(a) \== k[8]~subchar(a) | key~subchar(half + a) \== k[8]~subchar(half + a) then leave
        end
        z = half
        do z = half to a by -1
          if key~subchar(z) \== k[8]~subchar(z) | key~subchar(half + z) \== k[8]~subchar(half + z) then leave
        end
        do i = 1 to 2
          at = now[i]~compare(k[2 + i])
          if at = 0 then iterate
          a = min(a, at)
          z = max(z, now[i]~length + 1 - now[i]~reverse~compare(k[2 + i]~reverse))
        end
        from = max(from, a)
        to = min(to, z)
      end
      if from <= to then self~fillFrom(k[5], now[1], now[2], off + 1, from, to, .false, rec)
      k[3] = now[1]
      k[4] = now[2]
      k[8] = key
      return k[5]
    end
    if now[1]~length = k[3]~length then do
      from = now[1]~length + 1
      to = 0
      do i = 1 to 2
        at = now[i]~compare(k[2 + i])
        if at = 0 then iterate
        from = min(from, at)
        to = max(to, now[i]~length + 1 - now[i]~reverse~compare(k[2 + i]~reverse))
      end
      from = max(from, off + 1)
      to = min(to, off + k[6])
      if from <= to then do
        if bits then self~setBits(k[5], now[1]~substr(off + 1, k[6]), from - off, to - off)
        else self~fillFrom(k[5], now[1], now[2], off + 1, from, to, .false, rec)
      end
      k[3] = now[1]
      k[4] = now[2]
      return k[5]
    end
  end
  self~plainView = .true
  if bits then view = self~bitView(base, d, thing~frame, off)
  else view = self~overlayView(base, d, thing~frame, off, pointed)
  thing~kept = .nil
  if d~fixedShape == .nil then d~fixedShape = self~fixedShape(d)
  if \d~fixedShape | \self~plainView then return view
  if base~isA(.PlVar) then if base~recBytes \== .nil then return view
  if self~hasUnion(base) | self~hasUnion(view) then return view
  if bits then do
    now = .array~of(self~bitsOf(base), "")
    need = self~bitsOf(view)~length
  end
  else do
    if self~bitHome(base) \== .nil then return view
    now = self~rawBytes(base)
    need = self~recordSize(view)
  end
  always = .false
  key = ""
  if \bits then if self~twoCodes then do
    always = self~hasText(view)
    rec = self~recImage(base, always)
    if rec \== .nil then key = rec[1] || rec[2]
  end
  thing~kept = .array~of(base, off, now[1], now[2], view, need, always, key)
  leaves = .array~new
  self~leaves(view, leaves)
  if leaves~items > 0 then leaves[1]~overlay[5] = thing~kept
  return view

/* .true when every bound and length of a declaration is written as a number */
::method fixedShape
  use arg d
  if d~like \== .nil | d~lenRefer \== .nil then return .false
  if d~lenE \== .nil then if d~lenE~kind \== "NUM" then return .false
  if d~dims \== .nil then do b over d~dims
    if b~star == 1 | b~hi == .nil | b~refer \== .nil then return .false
    if b~hi~kind \== "NUM" then return .false
    if b~lo \== .nil then if b~lo~kind \== "NUM" & b~lo~kind \== "UN" then return .false
  end
  if d~kids \== .nil then do k over d~kids
    if \self~fixedShape(k) then return .false
  end
  return .true

/* .true: a structure whose first member still lies inside what is under it. A record description as  */
/* long as the longest record is laid over shorter ones in this way, and only the members that are   */
/* there are used. The others are refused when they are used.                                        */
::method beginsInside
  use arg view, off, size
  if \view~isA(.PlStruct) then return .false
  if view~isUnion then return .false
  lv = .array~new
  self~leaves(view, lv)
  if lv~items = 0 then return .false
  return (off + self~recordSize(lv[1]) <= size)

::method longerView
  use arg d, need, have, under
  self~plainView = .false
  self~partSeen = .true
  self~note("VIEW_LONGER", d~name "takes" need "bytes, and from where its pointer stands there are" have "in" under": only the members inside can be used")

/* what an element of a view has beyond the end of what it is laid over: bytes, 0 for none */
::method bytesBeyond
  use arg st
  link = st~overlay
  if link == .nil then return 0
  if link~hasIndex(4) then return 0
  last = link[2] + self~leafStart(link[3], st) + self~recordSize(st)
  return min(self~recordSize(st), max(0, last - self~topSize(link[1])))

/* (the array or structure, offset) for storage that begins with a bit string whose bytes another carries; else .nil */
::method bitHome
  use arg base
  first = base
  do while \first~isA(.PlVar)
    if first~isA(.PlArray) then do
      if first~cells~items = 0 then return .nil
      first = first~cells[1]
    end
    else if first~isA(.PlStruct) then do
      if first~isUnion then return .nil
      first = first~kids[first~names[1]]
    end
    else return .nil
  end
  if first~t~kind \== "BIT" | first~bitRun == .nil | first~home == .nil then return .nil
  head = first~bitRun[1]
  if head == first then return .nil
  if first~bitPos // 8 > 0 then self~refuse("OVERLAY", base~name "begins inside a byte: what is laid over it would not stand on a byte")
  vars = .array~new
  self~leaves(first~home, vars)
  pos = 0
  k = 0
  do v over vars
    k = k + 1
    if k > 1 then pos = pos + v~pad
    if v == head then return .array~of(first~home, pos + first~bitPos % 8)
    pos = pos + self~recordSize(v)
  end
  return .nil

::method overlayView
  use arg base, d, f, off, pointed = .false
  self~notConstant(base, "nothing can be DEFINED on it", .true)
  if base~isA(.PlEntry) | base~isA(.PlLabel) | base~isA(.PlFile) then self~refuse("OVERLAY", d~name "cannot be laid over a constant")
  /* bit strings that share bytes: the first of them carries these, so what is looked at is the whole with an offset */
  w = self~bitHome(base)
  if w \== .nil then return self~overlayView(w[1], d, f, off + w[2], pointed)
  isRec = .false
  if base~isA(.PlVar) then if base~recBytes \== .nil then isRec = .true
  if isRec then view = self~allocView(d, f, base~recBytes, "1"~copies(base~recBytes~length), off, .true)
  else do
    bm = .nil
    if self~layoutable(base) then bm = self~rawBytes(base)
    rec = .nil
    if bm == .nil then bm = .array~of("", "")
    else rec = self~recImage(base)
    view = self~allocView(d, f, bm[1], bm[2], off, .false, rec)
  end
  if base~isA(.PlVar) then if base~recBytes \== .nil then do
    /* the buffer of READ ... SET: the bytes are those of the record */
    if \self~layoutable(view) then,
      self~refuse("OVERLAY", d~name "is laid over a record: only CHARACTER, PICTURE, FIXED, FLOAT, COMPLEX, POINTER and BIT of fixed length have their bytes modelled")
    need = self~recordSize(view)
    bytes = base~recBytes
    mask = "1"~copies(bytes~length)
    if off + need > bytes~length then do
      if \self~beginsInside(view, off, bytes~length) then,
        self~refuse("OVERLAY", d~name "needs" need "bytes and the record that was read has" bytes~length": the real program would read beyond the record")
      self~longerView(d, need, bytes~length - off, "the record that was read")
      bytes = bytes~left(off + need, "00"x)
      mask = mask~left(off + need, "0")
    end
    self~fillFrom(view, bytes, mask, off + 1, off + 1, off + need, .true)
    leaves = .array~new
    self~leaves(view, leaves)
    link = .array~of(base, off, view)
    do v over leaves
      v~overlay = link
    end
    return view
  end
  if \self~layoutable(base) | \self~layoutable(view) then,
    self~refuse("OVERLAY", d~name "is laid over" base~name": only CHARACTER, PICTURE, FIXED, FLOAT, COMPLEX, POINTER and BIT of fixed length have their bytes modelled")
  bm = self~rawBytes(base)
  need = self~recordSize(view)
  if off + need > bm[1]~length & pointed then do
    w = self~within(base)
    if w \== .nil then do
      top = w[1]
      tb = self~rawBytes(top)
      if w[2] + off + need <= tb[1]~length then do
        self~plainView = .false
        self~note("BEYOND_ELEMENT", d~name "runs on past" base~name "into what follows it in" top~name)
        base = top
        off = off + w[2]
        bm = tb
      end
    end
  end
  if off + need > bm[1]~length then do
    if \pointed | \self~beginsInside(view, off, bm[1]~length) then,
    self~refuse("OVERLAY", d~name "needs" need "bytes from position" (off + 1) "and" base~name "has" bm[1]~length": storage beyond the variable, or the element, that the pointer was made from is not modelled")
    self~longerView(d, need, bm[1]~length - off, base~name)
    inside = bm[1]~length
    bm = bm~copy
    bm[1] = bm[1]~string~left(off + need, "00"x)
    bm[2] = bm[2]~string~left(off + need, "0")
    if bm~hasIndex(3) then bm[3] = bm[3]~string~left(off + need, " ")
  end
  rec = .nil
  if self~twoCodes then rec = self~recImage(base, self~hasText(view))
  if rec \== .nil then if rec[1]~length < off + need then rec = .array~of(rec[1]~left(off + need, "00"x), rec[2]~left(off + need, "0"))
  self~fillFrom(view, bm[1], bm[2], off + 1, off + 1, off + need, .false, rec)
  if bm~hasIndex(3) then do
    /* padding of what lies under, seen by the view through something that is not its own padding */
    mine = self~rawBytes(view)[3]
    under = bm[3]~substr(off + 1, need)
    q = under~pos("P")
    do while q > 0
      if mine~substr(q, 1) \== "P" then do
        self~plainView = .false
        self~notePadding(d~name "laid over" base~name)
        leave
      end
      q = under~pos("P", q + 1)
    end
  end
  leaves = .array~new
  self~leaves(view, leaves)
  link = .array~of(base, off, view)
  do v over leaves
    v~overlay = link
  end
  return view

/* a store went into a view: write its bytes back to what lies under it */
/* Only the bytes of the variable stored into are written; with no variable  */
/* named, all the bytes of the view are.                                     */
::method flushOverlay
  use arg link, stored = .nil
  base = link[1]
  off = link[2]
  view = link[3]
  if link~hasIndex(4) then if link[4] == "UNION" then do
    /* a member of a UNION: its bytes go into the storage of the union, from there on outwards */
    if self~unionHold > 0 then return
    if base~unionOf \== .nil then self~refreshUnion(base)
    self~unionHold = self~unionHold + 1
    if stored \== .nil then self~intoCell(base, view, stored)
    else do
      lv = .array~new
      self~leaves(view, lv)
      do v over lv
        self~intoCell(base, view, v)
      end
    end
    self~unionHold = self~unionHold - 1
    if base~overlay \== .nil then self~flushOverlay(base~overlay, base)
    return
  end
  if link~hasIndex(4) then do
    /* bits over bits: only those of the variable stored into go back */
    mine = self~bitsOf(view)
    from = 1
    n = mine~length
    if stored \== .nil then do
      lv = .array~new
      self~leaves(view, lv)
      do v over lv
        if v == stored then leave
        from = from + v~t~len
      end
      n = stored~t~len
    end
    all = self~bitsOf(base)~overlay(mine~substr(from, n), off + from)
    self~setBits(base, all, off + from, off + from + n - 1)
    k = link[5]
    if k \== .nil then k[3] = k[3]~overlay(mine~substr(from, n), off + from)
    self~flushStorage(base)
    return
  end
  if base~isA(.PlVar) then if base~recBytes \== .nil then do
    /* a store into the buffer of READ ... SET changes the copy of the record in hand */
    vb = self~rawBytes(view, .true)
    /* bytes the view does not know (padding, a field never set) stay as the record has them */
    a = 1
    do while a <= vb[1]~length
      a = vb[2]~pos("1", a)
      if a = 0 then leave
      if off + a > base~recBytes~length then self~refuse("OVERLAY", view~name": a store behind the end of the record that was read, which has" base~recBytes~length "bytes")
      z = vb[2]~pos("0", a)
      if z = 0 then z = vb[1]~length + 1
      base~recBytes = base~recBytes~overlay(vb[1]~substr(a, z - a), off + a)
      a = z
    end
    return
  end
  vb = self~rawBytes(view)
  bb = self~rawBytes(base)
  at = 1
  n = vb[1]~length
  /* a bit string shares its bytes: they are those of the first of its run */
  if stored \== .nil then if stored~bitRun \== .nil then stored = stored~bitRun[1]
  if stored \== .nil then do
    leaves = .array~new
    self~leaves(view, leaves)
    do v over leaves
      if v == stored then leave
      at = at + v~pad + self~recordSize(v)
    end
    at = at + stored~pad
    n = self~recordSize(stored)
  end
  if off + at + n - 1 > bb[1]~length then self~refuse("OVERLAY", (stored == .nil)~?(view, stored)~name "reaches beyond the end of" base~name", which has" bb[1]~length "bytes: a store there would change other storage")
  if bb~hasIndex(3) then self~padStore(base~name, bb[3]~substr(off + at, n), vb[1]~substr(at, n))
  bytes = bb[1]~overlay(vb[1]~substr(at, n), off + at)
  mask = bb[2]~overlay(vb[2]~substr(at, n), off + at)
  rec = .nil
  if self~twoCodes & n > 0 then do
    /* numbers that go into characters, or anything that goes where bytes of a record are */
    isText = .false
    if stored \== .nil then if stored~t~kind == "CHAR" | stored~t~kind == "PIC" then do
      isText = .true
      if stored~recAs \== .nil then isText = (stored~recAs[1] \== stored~v)
      if stored~part \== .nil then isText = .false
    end
    need = self~pairSeen
    if \need & \isText then need = self~hasText(base)
    if need then do
      rec = self~recImage(base, .true)
      mine = self~recImage(view, .true)
      rec = .array~of(rec[1]~overlay(mine[1]~substr(at, n), off + at), rec[2]~overlay(mine[2]~substr(at, n), off + at))
    end
  end
  self~fillFrom(base, bytes, mask, 1, off + at, off + at + n - 1, .false, rec)
  /* a view that is kept (viewOf) knows what was stored through it */
  k = link[5]
  if k \== .nil then do
    k[3] = k[3]~overlay(vb[1]~substr(at, n), off + at)
    k[4] = k[4]~overlay(vb[2]~substr(at, n), off + at)
    if self~twoCodes then do
      k[8] = ""
      if rec == .nil then rec = self~recImage(base, k[7])
      if rec \== .nil then k[8] = rec[1] || rec[2]
    end
  end
  self~flushStorage(base)

/* if this storage is itself a view, write it through */
::method flushStorage
  use arg st
  leaves = .array~new
  self~leaves(st, leaves)
  do v over leaves
    if v~overlay \== .nil then do
      self~flushOverlay(v~overlay)
      return
    end
  end

/* an EXTERNAL variable as one declaration of it sees it. The attributes must be   */
/* the same in every declaration; the names of the members of a structure need not */
::method externalAs
  use arg d, f, st
  if d~extOf == st then return d~extView
  model = self~alloc(d, f)
  if self~externalShape(model) \== self~externalShape(st) then,
    self~refuseAt(d~line, "DECLARE", d~name "is EXTERNAL and is declared elsewhere with other attributes: all its declarations mean one piece of storage and must agree")
  view = st
  if model~sig \== st~sig then view = self~externalNames(model, st)
  d~extOf = st
  d~extView = view
  return view

/* what PL/I (F) does not take in a declaration, by its Reference Manual (C28-8201-1, section I) and the appendices B */
/* and H of its Programmer's Guide (C28-6594-4)                                                                        */
::method declaredInF
  use arg d, f
  if d~stg == "BASED" then do
    why = "in PL/I (F) a BASED variable names its pointer: BASED(P), where P is a POINTER that is no array element, no member and no expression"
    if \self~plainName(d~basedRef) then self~noteAt(d~line, "NOT_IN_F", d~name":" why)
    if self~hasInitial(d) then self~noteAt(d~line, "NOT_IN_F", d~name "is BASED and has INITIAL: PL/I (F) does not take that")
    if self~hasVarying(d) then self~noteAt(d~line, "NOT_IN_F", d~name "is BASED and VARYING: PL/I (F) has no such strings in based storage")
  end
  if d~lbl == 1 & d~stg == "STATIC" & d~initList \== .nil then self~noteAt(d~line, "NOT_IN_F", d~name "is a STATIC LABEL with INITIAL: PL/I (F) does not take that")
  if d~variable == 1 & d~isEntry == 1 then self~noteAt(d~line, "NOT_IN_F", d~name": PL/I (F) has no ENTRY variables")
  if d~offsetAttr == 1 then do
    why = "in PL/I (F) OFFSET names its area, which is a BASED one at level 1 without subscripts"
    good = self~plainName(d~areaRef)
    if good then good = self~lookup(f, d~areaRef~parts[1]~name)~isA(.PlBased)
    if \good then self~noteAt(d~line, "NOT_IN_F", d~name":" why)
  end
  if d~defRef \== .nil & d~isub \== 1 then do
    base = self~lookup(f, d~defRef~parts[1]~name)
    if base~isA(.PlCtl) | base~isA(.PlBased) then self~noteAt(d~line, "NOT_IN_F", d~name "is DEFINED on" d~defRef~parts[1]~name", which is" (base~isA(.PlCtl))~?("CONTROLLED", "BASED")": PL/I (F) does not take that")
    do q over d~defRef~parts
      if q~args \== .nil then self~noteAt(d~line, "NOT_IN_F", d~name "is DEFINED on a subscripted variable: PL/I (F) does not take that; POSITION says where it begins")
    end
  end
  if d~kids \== .nil then do k over d~kids
    self~declaredInF(k, f)
  end
::method plainName
  use arg r
  if r == .nil then return .false
  if r~kind \== "REF" then return .false
  return (r~ptr == .nil) & (r~parts~items = 1) & (r~parts[1]~args == .nil)
::method hasInitial
  use arg d
  if d~initList \== .nil | d~initCall \== .nil then return .true
  if d~kids \== .nil then do k over d~kids
    if self~hasInitial(k) then return .true
  end
  return .false

::method hasVarying
  use arg d
  if d~varying == 1 then return .true
  if d~kids \== .nil then do k over d~kids
    if self~hasVarying(k) then return .true
  end
  return .false

::method externalShape
  use arg st
  if st~isA(.PlArray) then do
    s = "ARRAY"
    do bd over st~dims
      s = s bd[1]":"bd[2]
    end
    if st~cells~items > 0 then s = s "OF" self~externalShape(st~cells[1])
    return s
  end
  if st~isA(.PlStruct) then do
    s = "STRUCT("
    do n over st~names
      s = s || self~externalShape(st~kids[n])";"
    end
    return s")"
  end
  return st~sig

/* the storage st under the member names of model */
::method externalNames
  use arg model, st
  if st~isA(.PlStruct) then do
    v = .PlStruct~new(st~name)
    i = 0
    do n over st~names
      i = i + 1
      mine = model~names[i]
      v~add(mine, self~externalNames(model~kids[mine], st~kids[n]))
    end
    return v
  end
  if st~isA(.PlArray) then if st~cells~items > 0 then if st~cells[1]~isA(.PlStruct) then do
    cells = .array~new
    do i = 1 to st~cells~items
      cells~append(self~externalNames(model~cells[i], st~cells[i]))
    end
    return .PlArray~new(st~name, st~dims, cells)
  end
  return st

::method declSig
  use arg d, f
  if d~sigCache \== .nil then return d~sigCache
  keep = d~initList
  d~initList = .nil
  st = self~alloc(d, f)
  d~initList = keep
  d~sigCache = st~sig
  return d~sigCache

/* H => M: the handle is valued here, and the rest is M in a BASED structure of its type. */
/* The type name itself after => is the whole structure (LR, Using handles).              */
::method handled
  use arg n, f
  v = self~scalar(self~ev(n~ptr, f))
  set = v~t~handleOf
  if set == .nil then self~refuse("TYPE", "what stands before => is" v~t~text", not a HANDLE: => follows a handle, and -> a pointer")
  new = .directory~new
  new~kind = "REF"
  new~line = n~line
  new~parts = n~parts
  if n~parts[1]~name \== set~name then do
    root = .directory~new
    root~name = set~name
    new~parts = .array~of(root)
    new~parts~appendAll(n~parts)
  end
  new~callArgs = n~callArgs
  at = .directory~new
  at~kind = "NUM"
  at~pv = .PlVal~new(v~v, .PlType~other("PTR"))
  new~ptr = at
  new~thing = self~locatedBy(set, f)
  return new

/* a structure type as a BASED variable */
::method locatedBy
  use arg set, f
  if set~kids == .nil then self~refuse("TYPE", "a HANDLE to" set~name "is followed, and" set~name "is an unspecified structure")
  if set~located == .nil then do
    d = .directory~new
    d~name = set~name
    d~line = set~line
    d~kids = set~kids
    d~structType = set
    d~stg = "BASED"
    if set~isUnion = 1 then d~unionAttr = 1
    set~located = .PlBased~new(d, f)
  end
  return set~located

/* NEW(:t:), SIZE(:t:), BIND(:t, pointer:) and CAST(:t, x:) */
::method typeFunction
  expose allocs
  use arg n, f
  set = n~structType
  select case n~name
    when "NEW" then do
      st = self~alloc(self~locatedBy(set, f)~decl, f)
      st~origin = set~located~decl
      allocs~append(st)
      self~heap[st] = 1          -- NEW(:t:) is BIND(:t, ALLOC(SIZE(:t:)):), which PLIFREE frees too
      return .PlVal~new(st, .PlType~handleTo(set))
    end
    when "SIZE" then return .PlVal~new(self~sizeOf(self~alloc(self~locatedBy(set, f)~decl, f)), .PlType~fixed("BIN", 31, 0))
    when "BIND" then do
      v = self~scalar(self~ev(n~rhs, f))
      if v~t~kind \== "PTR" | v~t~handleOf \== .nil then self~refuse("TYPE", "BIND takes a POINTER as its second argument, and is given" v~t~text)
      return .PlVal~new(v~v, .PlType~handleTo(set))
    end
    otherwise return self~castTo(n, f)
  end

/* CAST(:t, x:): the conversion of C: the fraction is cut off, and what is too large for an integer */
/* loses its high bits. SIZE is never raised (LR, CAST)                                             */
::method castTo
  use arg n, f
  if n~toDecl == .nil then do
    if n~toType~isA(.PlOrdinalSet) then n~castType = n~toType~type
    else do
      n~toDecl = n~toType~copy
      n~toDecl~name = "CAST"
      n~castType = self~typeOf(n~toDecl, f, .nil)
    end
  end
  t = n~castType
  v = self~scalar(self~ev(n~rhs, f))
  s = v~t
  if s~kind \== "FIXED" & s~kind \== "FLOAT" & s~kind \== "ORD" then self~refuse("TYPE", "CAST of" s~text": it is modelled for FIXED, FLOAT and ORDINAL values")
  if s~kind == "FIXED" & s~base == "BIN" & s~q \= 0 then self~refuse("TYPE", "CAST of" s~text": a FIXED BINARY value must have the scale factor 0")
  x = v~v
  if t~kind == "ORD" then do
    x = x~trunc
    if t~ordSet~place(x) = 0 then self~refuse("UNDEFINED", "CAST:" x "is the value of no member of ORDINAL" t~ordSet~name)
    return .PlVal~new(x, t)
  end
  if t~kind == "FIXED" & t~base == "BIN" then do
    if t~q \= 0 then self~refuse("TYPE", "CAST to" t~text": the scale factor must be 0")
    x = x~trunc
    bits = 64
    if t~unsigned = 1 then do b over .array~of(32, 16, 8)
      if t~p <= b then bits = b
    end
    else do b over .array~of(32, 16, 8)
      if t~p < b then bits = b
    end
    numeric digits 60
    x = x // (2 ** bits)
    if x < 0 then x = x + 2 ** bits
    if t~unsigned \= 1 then if x >= 2 ** (bits - 1) then x = x - 2 ** bits
    return .PlVal~new(x, t)
  end
  if t~kind \== "FLOAT" & t~kind \== "FIXED" then self~refuse("TYPE", "CAST to" t~text": it is modelled for FIXED, FLOAT and ORDINAL types")
  if s~kind == "ORD" then v = .PlVal~new(x, .PlType~fixed("BIN", 31, 0))
  if t~kind == "FIXED" then if abs(x) >= 10 ** (t~p - t~q) then self~refuse("UNDEFINED", "CAST:" self~plain(x) "does not fit" t~text)
  return .PlVal~new(self~convert(v, t), t)

/* the storage a reference names */
::method resolveRef
  use arg n, f
  thing = .nil
  if n~handle == 1 then do
    n = self~handled(n, f)
    thing = n~thing
  end
  parts = n~parts
  first = parts[1]
  name = first~name
  if thing == .nil then thing = self~lookup(f, name)
  path = .nil
  if thing == .nil then do
    mp = self~findMemberPath(f, name)
    if mp \== .nil then do
      thing = mp[1]
      path = mp[2]
    end
    else do
      if name == "TYPE" & first~args \== .nil & n~ptr == .nil then return self~typeBehind(n, f)
      if first~args \== .nil then self~refuse("UNKNOWN", name "is used with a list in parentheses and is not an array, a procedure or a built-in function that this interpreter knows")
      thing = self~implicit(f, name)
    end
  end
  if thing~isA(.PlVar) then if first~args == .nil then if n~ptr == .nil then if path == .nil then if parts~items = 1 then return thing
  if thing~isA(.PlEntry) | thing~isA(.PlLabel) | thing~isA(.PlFile) then return thing
  if thing~isA(.PlOmitted) then self~refuse("ARGUMENTS", "the parameter" thing~name "is used and the call gave no argument for it: ask OMITTED("thing~name") first")
  if thing == "BUILTIN" then self~refuse("TYPE", name "is a built-in function and cannot be used as a variable here")
  st = self~rootStorage(thing, n~ptr, f)
  subs = .array~new
  names = .array~new
  if path \== .nil then do i = 2 to path~items
    names~append(path[i])
  end
  i = 0
  given = .array~of(0)      -- the subscripts written up to and with each name
  right = self~dialect~subscriptsAtRight
  do part over parts
    i = i + 1
    if i > 1 then names~append(part~name)
    if part~args \== .nil then do
      if right then if i < parts~items then,
        self~refuse("FLAVOUR", "in AS/400 PL/I the subscripts stand to the right of the whole qualified name (manual p. 5-6): write" name".member(i, j), not" name"(i).member(j)")
      do a over part~args
        if a~kind == "STAR" then do
          if right then self~refuse("FLAVOUR", "AS/400 PL/I has no cross-sections: the manual (chapter 5) describes no * as a subscript")
          subs~append("*")
        end
        else subs~append(self~intOf(self~ev(a, f)))
      end
    end
    given[names~items + 1] = subs~items
  end
  /* S.X for S.R.X: the names left out are put in, once for each reference in the source */
  if parts~items > 1 then do
    if n~allNames == .nil then n~allNames = self~completeNames(st, names)
    names = n~allNames
  end
  used = 0
  strict = .false
  level = 0
  do nm over names
    level = level + 1
    /* in a structure of a TYPE each name has its own subscripts: x(1).b(2) */
    if st~isA(.PlArray) then if st~cells~items > 0 then if st~cells[1]~isA(.PlStruct) then if st~cells[1]~structType \== .nil then strict = .true
    if strict & st~isA(.PlArray) then do
      here = given[level]
      if here == .nil then here = used
      if here - used \= st~dims~items then self~refuse("SUBSCRIPT", st~name "lies in a structure of a TYPE: its subscripts are written beside its own name, as in X(1).B(2)")
    end
    do while st~isA(.PlArray)
      if subs~items = used then do
        if right then self~refuse("FLAVOUR", "in AS/400 PL/I a member of an array of structures must have its subscripts (manual p. 5-6):" name)
        /* A.B.X where more than one level has dimensions: one array of all of them, as A.B.X(*,*) */
        total = self~dimsOnPath(st, names, level)
        if total > st~dims~items & \strict then do
          do k = 1 to total
            subs~append("*")
          end
          iterate
        end
        /* A.X where A is an array of structures: the X of every element, as an array */
        rest = .array~new
        seen = .false
        do r over names
          if r == nm then seen = .true
          if seen then rest~append(r)
        end
        cells = .array~new
        do c over st~cells
          m = c
          do r over rest
            nx = .nil
            if m~isA(.PlStruct) then do
              nx = m~kids[r]
              if nx == .nil then nx = self~descend(m, r)
            end
            if nx == .nil then self~refuse("UNKNOWN", r "is not a member of" st~name)
            m = nx
          end
          cells~append(m)
        end
        return .PlArray~new(name, st~dims, cells)
      end
      if subs~items - used < st~dims~items then self~refuse("AGGREGATE", name "is an array of structures and is used without its subscript(s)")
      nd = st~dims~items
      starred = .false
      do k = 1 to nd
        if subs[used + k] == "*" then starred = .true
      end
      if starred then do
        if strict then self~refuse("AGGREGATE", "a cross-section (*) of" name", an array of structures of a TYPE, is not supported")
        /* S(*).D(1): the member of every structure that the other subscripts choose */
        rest = .array~new
        do r = level to names~items
          rest~append(names[r])
        end
        later = .array~new
        do r = used + nd + 1 to subs~items
          later~append(subs[r])
        end
        return self~starredMembers(self~crossSection(st, subs, used), rest, later, name)
      end
      st = self~element(st, subs, used)
      used = used + nd
    end
    nxt = .nil
    if st~isA(.PlStruct) then do
      if st~structType \== .nil then strict = .true
      nxt = st~kids[nm]
      if nxt == .nil & \strict then nxt = self~descend(st, nm)
    end
    if nxt == .nil then self~refuse("UNKNOWN", nm "is not a member of" st~name || (strict)~?(" (in a structure of a TYPE the whole path is written)", ""))
    st = nxt
    if strict then do
      here = given[level]
      if here == .nil then here = used
      if here \= used then self~refuse("SUBSCRIPT", "a name before" nm "in a structure of a TYPE has subscripts that are not its own")
    end
  end
  do while st~isA(.PlArray) & used < subs~items
    if subs~items - used < st~dims~items then self~refuse("SUBSCRIPT", st~name "has" st~dims~items "dimension(s) and" (subs~items - used) "subscript(s) are given")
    nd = st~dims~items
    star = .false
    do k = 1 to nd
      if subs[used + k] == "*" then star = .true
    end
    if star then st = self~crossSection(st, subs, used)
    else st = self~element(st, subs, used)
    used = used + nd
  end
  if used < subs~items then self~refuse("SUBSCRIPT", name "is given" subs~items "subscript(s) and has room for" used)
  return st

/* the names of a reference with the levels that it leaves out; as they are in a structure of a TYPE */
/* and where a name is not found, which is said when the reference is followed                       */
::method completeNames
  use arg st, names
  whole = .array~new
  do nm over names
    st = self~oneOf(st)
    if \st~isA(.PlStruct) then return names
    if st~structType \== .nil then return names
    chain = self~memberChain(st, nm)
    if chain == .nil then return names
    do k over chain
      whole~append(k)
      st = self~oneOf(st)~kids[k]
    end
  end
  return whole

/* how many dimensions stand on the way from st along the names, its own and those of the last one included */
::method dimsOnPath
  use arg st, names, level
  total = 0
  do i = level to names~items + 1
    do while st~isA(.PlArray)
      total = total + st~dims~items
      if st~cells~items = 0 then return total
      st = st~cells[1]
    end
    if i > names~items then leave
    nx = .nil
    if st~isA(.PlStruct) then do
      nx = st~kids[names[i]]
      if nx == .nil then nx = self~descend(st, names[i])
    end
    if nx == .nil then return 0
    st = nx
  end
  return total

/* the members "names", with the subscripts "subs", of all the structures in an array: an array whose */
/* dimensions are those of the array and then those that the member still has                         */
::method starredMembers
  use arg arr, names, subs, name
  cells = .array~new
  inner = .nil
  do c over arr~cells
    st = c
    used = 0
    at = 0
    do nm over names
      at = at + 1
      if st~isA(.PlArray) then do
        nd = st~dims~items
        if subs~items - used < nd then self~refuse("AGGREGATE", st~name "is an array of structures and has no subscripts of its own here: write them, or * for all")
        starred = .false
        do k = 1 to nd
          if subs[used + k] == "*" then starred = .true
        end
        if starred then do
          rest = names~section(at)
          st = self~starredMembers(self~crossSection(st, subs, used), rest, subs~section(used + nd + 1), name)
          used = subs~items
          leave
        end
        st = self~element(st, subs, used)
        used = used + nd
      end
      nxt = .nil
      if st~isA(.PlStruct) then do
        nxt = st~kids[nm]
        if nxt == .nil then nxt = self~descend(st, nm)
      end
      if nxt == .nil then self~refuse("UNKNOWN", nm "is not a member of" st~name)
      st = nxt
    end
    if st~isA(.PlArray) & used < subs~items then do
      nd = st~dims~items
      if subs~items - used \= nd then self~refuse("SUBSCRIPT", st~name "has" nd "dimension(s) and" (subs~items - used) "subscript(s) are given")
      starred = .false
      do k = 1 to nd
        if subs[used + k] == "*" then starred = .true
      end
      if starred then st = self~crossSection(st, subs, used)
      else st = self~element(st, subs, used)
      used = subs~items
    end
    if used < subs~items then self~refuse("SUBSCRIPT", name "is given too many subscripts")
    if st~isA(.PlArray) then do
      inner = st~dims
      do x over st~cells
        cells~append(x)
      end
    end
    else cells~append(st)
  end
  dims = arr~dims~copy
  if inner \== .nil then do d over inner
    dims~append(d)
  end
  return .PlArray~new(name, dims, cells)

/* A(2,*): the elements of the array that the fixed subscripts choose, as an  */
/* array of the starred dimensions. The elements are those of A, not copies. */
::method crossSection
  use arg arr, subs, used
  nd = arr~dims~items
  dims = .array~new
  do k = 1 to nd
    if subs[used + k] == "*" then dims~append(arr~dims[k])
  end
  cells = .array~new
  mine = .array~new
  do k = 1 to nd
    if subs[used + k] == "*" then mine[k] = arr~dims[k][1]
    else mine[k] = subs[used + k]
  end
  do forever
    off = arr~offset(mine)
    if off = 0 then do
      b = arr~dims[arr~badDim]
      what = "subscript" mine[arr~badDim] "of" arr~name "is outside its bounds" b[1] || ":" || b[2]
      if self~isEnabled("SUBSCRIPTRANGE") then self~raiseCond("SUBSCRIPTRANGE", 520, what)
      self~refuse("SUBSCRIPT", what"; SUBSCRIPTRANGE is not enabled, so the real program would read or write storage outside the array")
    end
    cells~append(arr~cells[off])
    /* the next element: the last starred subscript moves first */
    k = nd
    do while k >= 1
      if subs[used + k] == "*" then do
        if mine[k] < arr~dims[k][2] then do
          mine[k] = mine[k] + 1
          leave
        end
        mine[k] = arr~dims[k][1]
      end
      k = k - 1
    end
    if k < 1 then leave
  end
  return .PlArray~new(arr~name, dims, cells)

::method element
  use arg arr, subs, used
  mine = .array~new
  nd = arr~dims~items
  do i = 1 to nd
    mine~append(subs[used + i])
  end
  off = arr~offset(mine)
  if off = 0 then do
    b = arr~dims[arr~badDim]
    what = "subscript" mine[arr~badDim] "of" arr~name "is outside its bounds" b[1] || ":" || b[2]
    if self~isEnabled("SUBSCRIPTRANGE") then self~raiseCond("SUBSCRIPTRANGE", 520, what)
    self~refuse("SUBSCRIPT", what"; SUBSCRIPTRANGE is not enabled, so the real program would read or write storage outside the array")
  end
  return arr~cells[off]

/* a member some levels down, named without its parents */
::method descend
  use arg st, nm
  found = .nil
  if st~structType \== .nil then return .nil
  do k over st~names
    kid = st~kids[k]
    if kid~isA(.PlArray) then if kid~cells~items > 0 then kid = kid~cells[1]
    if kid~isA(.PlStruct) then if kid~structType == .nil then do
      c = kid~kids[nm]
      if c == .nil then c = self~descend(kid, nm)
      if c \== .nil then do
        if found \== .nil then self~refuse("AMBIGUOUS", nm "is found more than once under" st~name"; qualify it")
        if st~kids[k]~isA(.PlArray) then self~refuse("AGGREGATE", nm "lies under the array" k"; write" k"(i)."nm)
        found = c
      end
    end
  end
  return found

/* an undeclared name becomes a variable of the outermost procedure */
/* every name that the block or one around it knows, but the one that is left out */
::method namesInReach
  use arg f, but = ""
  list = .array~new
  g = f
  do while g \== .nil
    do n over g~vars~allIndexes~sort
      if n \== but then list~append(n)
    end
    g = g~parent
  end
  return list

::method implicit
  use arg f, name
  if \self~dialect~implicitDeclare then,
    self~refuse("UNDECLARED", name "is not declared. In this flavour ("self~dialect~name") every name is declared; only built-in functions are known without it")
  g = f
  do while g~parent \== .nil
    if g~parent~parent == .nil then leave
    if g~parent~block~kind == "PACKAGE" then leave
    g = g~parent
  end
  /* declared as ENTRY, and the procedure is nowhere */
  e = f
  do while e \== .nil
    d = .nil
    if e~block~declMap \== .nil then d = e~block~declMap[name]
    if d \== .nil then if d~isEntry == 1 then self~refuse("UNKNOWN", name "is declared ENTRY and no procedure of that name is in the source: give the file that has it too, as in pl1 MAIN.pli SUB.pli")
    e = e~parent
  end
  /* the two files every program has are files without a declaration */
  if name == "SYSPRINT" | name == "SYSIN" then do
    g~vars[name] = self~fileFor(name)
    return g~vars[name]
  end
  d = self~impliedDecl(name, g~block)
  d~line = f~line
  st = self~alloc(d, g)
  g~vars[name] = st
  how = "by the rule of the first letter"
  if self~defaultRules~items > 0 then how = "by a DEFAULT statement of the program, or by the rule of the first letter where none names it"
  if self~contexts~hasIndex(name) then how = "by its use as" (self~contexts[name] == "AREA")~?("an area", "a pointer")
  near = plMeant(name, self~namesInReach(f, name))
  self~note("IMPLICIT_DECLARATION", name "is not declared: it becomes" st~t~text "in" g~procName how || (near == "")~?(". A misspelt name does this too", near) || (self~dialect~lax("DCL"))~?("", ". The compiler rejects it by default, which is RULES(NOLAXDCL)"))
  return st

/* -------------------------------------------------- loading, storing */
::method load
  expose strictInit
  use arg st
  if st~freed = 1 then self~refuse("USE_AFTER_FREE", st~name "lies in storage that has been freed")
  if st~unionOf \== .nil then self~refreshUnion(st)
  if st~bad \== .nil then do
    hx = st~bad
    if st~t~kind == "PIC" then hx = self~dialect~toStorage(st~bad~x2c)~c2x
    what = st~name "holds the bytes X'" || hx || "', which are not a" st~t~text "value"
    if st~t~kind == "PTR" then self~refuse("BAD_POINTER", st~name "holds the bytes X'" || st~bad || "', which are not the address of any storage of this run: bytes that were never a pointer, or an address that another run wrote")
    if st~t~kind == "PIC" then do
      if \st~t~pic~numeric then return .PlVal~new(st~bad~x2c, st~t)
      return .PlBadPic~new(self, st~t, st~bad~x2c, what)
    end
    if st~t~kind == "FIXED" then if st~t~base == "DEC" then return .PlBadNumber~new(self, st~t, st~bad, what)
    self~raiseError(8097, "data exception:" what)
  end
  v = st~v
  if v == .nil then do
    if self~partSeen then do
      n = self~bytesBeyond(st)
      if n > 0 then self~refuse("OVERLAY", st~name":" n "of its" self~recordSize(st) "bytes lie behind the end of" st~overlay[1]~name": the real program would read other storage")
    end
    if st~part \== .nil then,
      self~refuse("UNINITIALIZED", st~name "is used when only" st~part[2]~countStr("1") "of its" st~part[2]~length "bytes have been given a value; the rest would be whatever lay in storage")
    if st~holes \== .nil then if st~t~kind \== "CPLX" then,
      self~refuse("UNINITIALIZED", st~name "is used when only" st~holes[2]~countStr("1") "of its" st~holes[2]~length (st~t~kind == "BIT")~?("bits", "characters") "have been given a value, by SUBSTR; the rest would be whatever lay in storage")
    else self~refuse("UNINITIALIZED", st~name "is used when only its" (st~holes[1] == .nil)~?("imaginary", "real") "part has been given a value")
    if strictInit & \self~dialect~initAuto then self~refuse("UNINITIALIZED", st~name "is used before it is given a value")
    self~note("UNINITIALIZED", st~name "is used before it is given a value; zero or blanks are taken (--lax or INITAUTO is on)")
    t = st~t
    select
      when t~kind == "CHAR" then v = (t~varying = 1)~?("", " "~copies(t~len))
      when t~kind == "BIT" then v = (t~varying = 1)~?("", "0"~copies(t~len))
      when t~kind == "PIC" then v = (t~pic~numeric)~?(0, " "~copies(t~len))
      when t~kind == "PTR" then v = self~sysNull
      when t~isArith then v = 0
      when t~kind == "CPLX" then v = "0 0"
      otherwise self~refuse("UNINITIALIZED", st~name "is used before it is given a value")
    end
  end
  if st~asIs \== .nil then if st~t~kind == "PIC" then if st~asIs[2] = v~identityHash then do
    x = .PlPicVal~new(v, st~t)
    x~text = st~asIs[1]
    return x
  end
  if st~asIs \== .nil then if st~t~kind == "FIXED" then if st~asIs[2] = v~identityHash then if self~dialect~movesAlike then return .PlKeptNumber~new(v, st~t, st~asIs[1])
  return .PlVal~new(v, st~t)

/* the number of a numeric picture is asked for, and its characters are none */
::method badPicture
  use arg what, text
  extra = .directory~new
  extra~onsource = text
  extra~onchar = ""
  self~raiseCond("CONVERSION", 8097, what, extra)
  self~raiseError(8097, "data exception:" what)

::method badNumber
  use arg what
  self~raiseError(8097, "data exception:" what)

/* Between two FIXED DECIMAL variables or pictures with the same attributes the compiler moves the bytes      */
/* (Programming Guide, DECIMAL, FORCEDSIGN: an MVC instruction, which raises no data exception). .true when    */
/* that made a difference and st has its value: bytes that are no number, or a sign F                          */
::method movedAlike
  use arg st, val
  if val~t~kind == "CPLX" | st~t~text \== val~t~text then return .false
  if val~isA(.PlBadPic) then do
    shown = (val~t~kind == "PIC")~?("the characters '"val~text"'", "the bytes X'"val~raw"'")
    self~note((val~t~kind == "PIC")~?("PICTURE_MOVED", "DECIMAL_MOVED"), st~name "is given" shown", which are not a" st~t~text "value: between two variables with the same attributes they are moved as they are, and nothing is said")
    st~v = .nil
    st~asIs = .nil
    st~bad = val~raw
    return .true
  end
  if \self~dialect~movesAlike then return .false
  st~v = val~v
  st~bad = .nil
  st~asIs = .array~of((val~isA(.PlKeptNumber))~?(val~raw, val~text), st~v~identityHash)
  return .true

::method store
  expose watchNames watchLog cur stopChanges steps armAfter pauseAfter
  use arg st, val
  /* the short way for the common case: a single value into a variable that nobody watches */
  if st~isA(.PlVar) then if val~isA(.PlVal) then if st~constant = 0 then if st~freed \= 1 then if st~overlay == .nil then if st~unionOf == .nil then,
    if stopChanges~items = 0 then if watchNames~items = 0 then if st~t~kind \== "AREA" then do
      if val~isA(.PlPicVal) then if self~movedAlike(st, val) then return
      st~v = self~convert(val, st~t)
      st~bad = .nil
      return
    end
  self~notConstant(st, "it cannot be given another value")
  if st~isA(.PlVar) then if st~t~kind == "AREA" then do
    self~assignArea(st, val)
    return
  end
  if st~isA(.PlVar) then if stopChanges~hasIndex(st~name) then if steps > armAfter then do
    was = self~describe(st)
    st~v = self~convert(self~scalar(val), st~t)
    st~bad = .nil
    if self~describe(st) \== was then pauseAfter = "CHANGE:"st~name was "->" self~describe(st)
    if st~overlay \== .nil then self~flushOverlay(st~overlay, st)
    return
  end
  if st~isA(.PlVar) then do
    if st~freed = 1 then self~refuse("USE_AFTER_FREE", st~name "lies in storage that has been freed")
    if \val~isA(.PlVal) then do
      if val~isA(.PlVar) then val = self~load(val)
      else self~refuse("AGGREGATE", "an array or structure cannot be assigned to the single variable" st~name)
    end
    if val~isA(.PlPicVal) then if \watchNames~hasIndex(st~name) then do
      if st~unionOf \== .nil then self~refreshUnion(st)
      if self~movedAlike(st, val) then do
        if st~overlay \== .nil then self~flushOverlay(st~overlay, st)
        return
      end
    end
    new = self~convert(val, st~t)
    if st~unionOf \== .nil then self~refreshUnion(st)
    if watchNames~hasIndex(st~name) then do
      old = self~describe(st)
      st~v = new
      st~bad = .nil
      watchLog~append("line" cur~line":" st~name old "->" self~describe(st))
      if st~overlay \== .nil then self~flushOverlay(st~overlay, st)
      return
    end
    st~v = new
    st~bad = .nil
    if st~overlay \== .nil then self~flushOverlay(st~overlay, st)
    return
  end
  if st~isA(.PlArray) then do
    if val~isA(.PlArray) then do
      if val~cells~items \= st~cells~items then self~refuse("AGGREGATE", "arrays" val~name "and" st~name "have different numbers of elements")
      why = self~boundsDiffer(val~dims, st~dims)
      if why \== "" then self~refuse("AGGREGATE", "the array" val~name "has the bounds" why "of" st~name": an array is assigned to one with the same bounds (LR, Array targets)")
      i = 0
      do c over st~cells
        i = i + 1
        self~store(c, self~whole(val~cells[i]))
      end
      return
    end
    if val~isA(.PlStruct) then do
      /* each element of an array of structures gets the structure */
      do c over st~cells
        if \c~isA(.PlStruct) then self~refuse("AGGREGATE", "a structure cannot be assigned to the array" st~name", whose elements are single values")
        self~store(c, val)
      end
      return
    end
    if \val~isA(.PlVal) then self~refuse("AGGREGATE", "a structure cannot be assigned to the array" st~name)
    do c over st~cells
      self~store(c, val)
    end
    return
  end
  if st~isA(.PlStruct) then if st~isUnion then do
    /* LR, Assignments to UNIONs: a copy of the bytes, from a UNION with the same attributes */
    if \val~isA(.PlStruct) then self~refuse("AGGREGATE", st~name "is a UNION: only another UNION with the same members can be assigned to it")
    if st~sig \== val~sig then self~refuse("AGGREGATE", st~name "is a UNION and" val~name "is not a UNION with the same members and attributes")
    if val~cell~unionOf \== .nil then self~refreshUnion(val~cell)
    if st~cell~unionOf \== .nil then self~refreshUnion(st~cell)
    got = self~cellBytes(val~cell)
    self~setCell(st~cell, got[1], got[2])
    if st~cell~overlay \== .nil then self~flushOverlay(st~cell~overlay, st~cell)
    return
  end
  if st~isA(.PlStruct) then do
    if st~structType \== .nil then do
      if \val~isA(.PlStruct) then self~refuse("TYPE", st~name "is of" self~typeWords(st~structType)": only a structure of that type can be assigned to it")
    end
    if val~isA(.PlStruct) then do
      if st~structType \== val~structType then self~refuse("TYPE", "an assignment of" val~name", of" self~typeWords(val~structType)", to" st~name", of" self~typeWords(st~structType)": a structure TYPE goes only to its own type")
      if val~names~items \= st~names~items then self~refuse("AGGREGATE", "structures" val~name "and" st~name "have different numbers of members")
      i = 0
      do n over st~names
        i = i + 1
        self~store(st~kids[n], self~whole(val~kids[val~names[i]]))
      end
      return
    end
    if \val~isA(.PlVal) then self~refuse("AGGREGATE", "an array cannot be assigned to the structure" st~name)
    do n over st~names
      self~store(st~kids[n], val)
    end
    return
  end
  self~refuse("TYPE", "this name cannot be assigned to")

/* AS/400, p. 13-2: both sides have identical component data types; the example on p. 13-4 has not */
::method sameParts
  use arg a, b
  do while a~isA(.PlArray) & b~isA(.PlArray)
    if a~cells~items = 0 | b~cells~items = 0 then return
    a = a~cells[1]
    b = b~cells[1]
  end
  if a~isA(.PlVar) & b~isA(.PlVar) then do
    if a~t~text \== b~t~text then self~note("AGGREGATE_TYPES", a~name "is" a~t~text "and" b~name "is" b~t~text": the AS/400 manual asks for the same types in an assignment of arrays or structures (p. 13-2), and its own example on p. 13-4 has different ones. Here each value is converted")
    return
  end
  if a~isA(.PlStruct) & b~isA(.PlStruct) then do i = 1 to min(a~names~items, b~names~items)
    self~sameParts(a~kids[a~names[i]], b~kids[b~names[i]])
  end

::method whole
  use arg st
  if st~isA(.PlVar) then return self~load(st)
  return st

/* -------------------------------------------------------- expressions */
::method ev
  use arg n, f
  k = n~kind
  select
    when k == "REF" then return self~evRef(n, f)
    when k == "NUM" then do
      if n~pv == .nil then do
        if n~scale == "FLOAT" then n~pv = .PlVal~new(n~val, .PlType~float(n~base, n~p))
        else do
          /* shared types: never set anything in one */
          if n~unsigned == 1 then nt = .PlType~ufixed(n~p)
          else nt = .PlType~fixed(n~base, n~p, n~q)
          n~pv = .PlVal~new(n~val, nt)
        end
      end
      return n~pv
    end
    when k == "TYPEF" then return self~typeFunction(n, f)
    when k == "TVAL" then return self~typedValue(n~structType, f)
    when k == "ISUB" then do
      if self~isubs == .nil then self~refuse("SUBSCRIPT", n~val"SUB stands outside iSUB defining")
      if n~val < 1 | n~val > self~isubs~items then self~refuse("OVERLAY", n~val"SUB: the defined array has" self~isubs~items "dimensions")
      return .PlVal~new(self~isubs[n~val], .PlType~fixed("BIN", 31, 0))
    end
    when k == "ORDC" then return .PlVal~new(n~val, n~ordSet~type)
    when k == "IMAG" then do
      if n~pv == .nil then do
        if n~scale == "FLOAT" then pt = .PlType~float(n~base, n~p)
        else pt = .PlType~fixed(n~base, n~p, n~q)
        n~pv = self~cplxOf(0, n~val, pt)
      end
      return n~pv
    end
    when k == "STR" then do
      if n~pv == .nil then n~pv = .PlVal~new(n~val, .PlType~char(n~val~length))
      return n~pv
    end
    when k == "BITC" then do
      if n~pv == .nil then n~pv = .PlVal~new(n~val, .PlType~bit(n~val~length))
      return n~pv
    end
    when k == "PAREN" then return self~ev(n~rhs, f)
    when k == "BIN" then do
      a = self~ev(n~lhs, f)
      if a~isA(.PlArray) then return self~arrayExpr(n, f, a)
      b = self~ev(n~rhs, f)
      if b~isA(.PlArray) then return self~arrayExpr(n, f, b)
      a = self~scalar(a)
      b = self~scalar(b)
      self~cur~line = n~line
      return self~binop(n~op, a, b, n~rhs~kind == "NUM")
    end
    when k == "UN" then do
      a = self~ev(n~rhs, f)
      if a~isA(.PlArray) then return self~arrayExpr(n, f, a)
      return self~unop(n~op, self~scalar(a))
    end
    otherwise self~refuse("SYNTAX", "a * stands where a value is needed")
  end

/* An expression with an array in it, where no array is assigned to:        */
/* PUT LIST(A + 1), SUM(A * B). The result is a new array of the same       */
/* bounds, worked out element by element.                                    */
::method arrayExpr
  use arg n, f, like
  if self~dialect~scalarOperands then,
    self~refuse("FLAVOUR", "the operands of an operation must be single values in AS/400 PL/I (manual p. 9-4):" like~name "is an array")
  count = like~cells~items
  cells = .array~new
  self~elemCount = count
  self~elemDims = like
  do i = 1 to count
    if \like~cells[i]~isA(.PlVar) then do
      self~elemAt = 0
      self~refuse("AGGREGATE", like~name "is an array of structures and cannot stand in an expression")
    end
    self~elemAt = i
    v = self~scalar(self~ev(n, f))
    c = .PlVar~new(v~t, "the expression")
    c~v = v~v
    cells~append(c)
  end
  self~elemAt = 0
  return .PlArray~new("the expression", like~dims, cells)

/* .true when the expression n has an array in it that is taken element by element */
::method givesArray
  use arg n, f
  k = n~kind
  if k == "PAREN" | k == "UN" then return self~givesArray(n~rhs, f)
  if k == "BIN" then do
    if self~givesArray(n~lhs, f) then return .true
    return self~givesArray(n~rhs, f)
  end
  if k \== "REF" then return .false
  if self~isVarRef(n, f) then return self~resolveRef(n, f)~isA(.PlArray)
  name = n~parts[1]~name
  if n~parts[1]~args == .nil | \self~isBuiltinName(name) then return .false
  thing = self~lookup(f, name)
  if thing \== .nil then if thing \== "BUILTIN" then return .false
  if "SUM PROD ANY ALL POLY STRING ALLCOMPARE BINSEARCH BINSEARCHX HBOUND LBOUND DIM DIMENSION SIZE STORAGE STG CURRENTSIZE CURRENTSTORAGE CSTG ADDR HANDLE ADDRDATA ALLOCATION"~wordPos(name) > 0 | self~textNames~wordPos(name) > 0 then return .false
  do a over n~parts[1]~args
    if self~givesArray(a, f) then return .true
  end
  return .false

/* a structure in an expression has the structuring of the one that the expression is for */
::method sameShape
  use arg st
  if self~elemDims == .nil then return
  a = self~shapeOf(st)
  b = self~shapeOf(self~elemDims)
  if a \== b then self~refuse("AGGREGATE", st~name "and" self~elemDims~name "have the same number of single values and another structuring," a "and" b": structures in one expression need the same one (LR, Structure expressions)")

/* (.,(.,.)) for 1 A, 2 B, 2 C, 3 D, 3 E; [1:2] in front of what is an array */
::method shapeOf
  use arg st
  if st~isA(.PlArray) then do
    t = .array~new
    do d over st~dims
      t~append(d[1]":"d[2])
    end
    inner = "."
    if st~cells~items > 0 then inner = self~shapeOf(st~cells[1])
    return "["t~makeString("L", ",")"]"inner
  end
  if \st~isA(.PlStruct) then return "."
  t = .array~new
  do k over st~names
    t~append(self~shapeOf(st~kids[k]))
  end
  return "("t~makeString("L", ",")")"

/* "" when two arrays have the same bounds, else both in words: "(1:3) and not (0:2)" */
::method boundsDiffer
  use arg a, b
  if a == b then return ""
  same = (a~items = b~items)
  if same then do i = 1 to a~items
    if a[i][1] \= b[i][1] | a[i][2] \= b[i][2] then same = .false
  end
  if same then return ""
  words = .array~new
  do x over .array~of(a, b)
    t = .array~new
    do d over x
      t~append(d[1]":"d[2])
    end
    words~append("("t~makeString("L", ", ")")")
  end
  return words[1] "and not" words[2]

::method evRef
  use arg n, f
  if n~callArgs \== .nil then return self~callFunction(self~entryElement(n, f), n~callArgs, f)
  first = n~parts[1]
  name = first~name
  if n~ptr == .nil then do
    thing = self~lookup(f, name)
    if thing == .nil then do
      if self~isBuiltinName(name) then if n~parts~items = 1 then if first~args \== .nil | self~isArgless(name) then if self~findMemberPath(f, name) == .nil then do
        if first~args == .nil & self~dialect~subsetG then self~refuse("FLAVOUR", name "is a built-in function only where it is declared BUILTIN or has () behind it, in AS/400 PL/I (manual, Empty argument lists)")
        if first~args == .nil then self~note("BUILTIN_NOT_DECLARED", name "is taken as the built-in function; it is not declared BUILTIN and has no ()" || (self~dialect~lax("BIF"))~?("", ". The compiler does not take it so by default, which is RULES(NOLAXBIF): write" name"()"))
        return self~builtin(name, first~args, f, n)
      end
    end
    else do
      /* the short way for the common case: a variable and nothing more */
      if thing~isA(.PlVar) then if first~args == .nil then if n~parts~items = 1 then return self~load(thing)
      if thing~isA(.PlFetchEntry) then self~refuse("UNSUPPORTED", name "is a fetchable procedure: it can be called by CALL; a function reference to it, or its use as an entry value, is not supported")
      if thing~isA(.PlGeneric) then thing = self~pickGeneric(thing, first~args, f)
      if thing~isA(.PlEntry) then do
        /* without a list of arguments: a procedure that has parameters, or that */
        /* returns nothing, cannot be meant as a function; it is the entry value */
        if first~args == .nil & self~dialect~subsetG then return .PlVal~new(thing, .PlType~other("ENTRY"))
        if first~args == .nil then if thing~proc~params~items > 0 | thing~proc~returns == .nil then return .PlVal~new(thing, .PlType~other("ENTRY"))
        if self~descsSeen then do
          ed = self~entryDeclOf(f, name)
          if ed \== .nil then self~checkEntry(ed, thing, .true, f)
        end
        return self~callFunction(thing, first~args, f)
      end
      if thing == "BUILTIN" then return self~builtin(name, first~args, f, n)
      if thing~isA(.PlLabel) then return .PlVal~new(thing, .PlType~other("LABEL"))
      if thing~isA(.PlFile) then return .PlVal~new(thing, .PlType~other("FILE"))
      if thing~isA(.PlVar) then if thing~t~kind == "ENTRY" & first~args \== .nil then do
        ed = thing~entryDecl
        thing = self~load(thing)~v
        self~entryLives(thing, name, f)
        if ed \== .nil then self~checkEntry(ed, thing, .true, f)
        return self~callFunction(thing, first~args, f)
      end
    end
  end
  st = self~resolveRef(n, f)
  /* SYSPRINT or SYSIN named without a declaration: the file as a value */
  if st~isA(.PlFile) then return .PlVal~new(st, .PlType~other("FILE"))
  if st~isA(.PlVar) then return self~load(st)
  /* an array of structures in an expression: its single values, matched one for one */
  if st~isA(.PlArray) then if self~elemAt > 0 then if st~cells~items > 0 then if \st~cells[1]~isA(.PlVar) then do
    sl = .array~new
    self~leaves(st, sl)
    if sl~items \= self~elemCount then,
      self~refuse("AGGREGATE", "the array of structures" st~name "has" sl~items "single value(s) and the aggregate assigned to has" self~elemCount": aggregates in one expression need the same shape")
    if self~elemAt = 1 then self~sameShape(st)
    return self~load(sl[self~elemAt])
  end
  if st~isA(.PlArray) then if self~elemAt > 0 then do
    if st~cells~items \= self~elemCount then,
      self~refuse("AGGREGATE", "the array" st~name "has" st~cells~items "elements and the array assigned to has" self~elemCount": arrays in one expression need the same bounds")
    if self~elemAt = 1 & self~elemDims~isA(.PlStruct) then self~refuse("AGGREGATE", "the array" st~name "stands in an expression with the structure" self~elemDims~name": a structure meets structures of the same shape and single values (LR, Structure expressions)")
    if self~elemAt = 1 & self~elemDims~isA(.PlArray) then do
      why = self~boundsDiffer(st~dims, self~elemDims~dims)
      if why \== "" then self~refuse("AGGREGATE", "the array" st~name "has the bounds" why "of the array it meets in this expression: all arrays of an expression need the same bounds (LR, Array expressions)")
    end
    c = st~cells[self~elemAt]
    if \c~isA(.PlVar) then self~refuse("AGGREGATE", st~name "is an array of structures and cannot stand in an expression")
    return self~load(c)
  end
  if st~isA(.PlStruct) then if self~elemAt > 0 then if st~isUnion then self~refuse("AGGREGATE", st~name "is a UNION and cannot stand in an expression of structures")
  if st~isA(.PlStruct) then if self~elemAt > 0 then do
    sl = .array~new
    self~leaves(st, sl)
    if sl~items \= self~elemCount then,
      self~refuse("AGGREGATE", "the structure" st~name "has" sl~items "single member(s) and the structure assigned to has" self~elemCount": structures in one expression need the same shape")
    if self~elemAt = 1 then self~sameShape(st)
    return self~load(sl[self~elemAt])
  end
  return st

::method callFunction
  expose pending
  use arg entry, argNodes, f
  if entry == "NULL" then self~refuse("NULL_POINTER", "an ENTRY variable that holds NULLENTRY() is used as a function")
  line = f~line
  at = self~elemAt
  count = self~elemCount
  dims = self~elemDims
  self~elemAt = 0
  r = self~invoke(entry, argNodes, f)
  self~elemAt = at
  self~elemCount = count
  self~elemDims = dims
  f~line = line
  if r == .nil then self~refuse("RETURN", entry~name "is used as a function and ended without RETURN(value)")
  if r~kind \== "RETURN" then do
    pending = r
    raise syntax 98.900 array("PLJUMP")
  end
  if r~val == .nil then self~refuse("RETURN", entry~name "is used as a function and its RETURN gives no value")
  proc = entry~proc
  if entry~alt \== .nil then proc = entry~alt
  if proc~rtype == .nil then do
    d = proc~returns
    if d == .nil then do
      d = .directory~new
      self~noteAt(proc~line, "RETURNS_MISSING", entry~name "returns a value and has no RETURNS(...): the type comes from the first letter of its name")
    end
    d~name = entry~name
    if self~defaultRules~items > 0 then if proc~defaultScope \== .nil then call plApplyDefaults d, proc~defaultScope
    /* RETURNS(CHARACTER(*)): the value comes back with the length it has */
    if d~lenStar == 1 then do
      got = self~scalar(r~val)
      if d~str == "BIT" then return .PlVal~new(self~toBit(got), .PlType~bit(self~toBit(got)~length))
      return .PlVal~new(self~toChar(got), .PlType~char(self~toChar(got)~length))
    end
    /* RETURNS(TYPE T): a copy of the structure */
    if d~structType \== .nil then do
      if \r~val~isA(.PlStruct) then self~refuse("TYPE", entry~name "returns" self~typeWords(d~structType)", and the value in RETURN is no structure")
      self~initHold = self~initHold + 1
      st = self~alloc(d, f)
      self~initHold = self~initHold - 1
      self~store(st, r~val)
      return st
    end
    proc~rtype = self~typeOf(d, f, .nil)
  end
  t = proc~rtype
  return .PlVal~new(self~convert(self~scalar(r~val), t), t)

::method truth
  use arg val, anyLength = .false
  if self~dialect~subsetG then do
    val = self~scalar(val)
    if val~t~kind \== "BIT" then self~refuse("FLAVOUR", "a condition must be a bit in this flavour, and it is" val~t~text "(manual p. 13-13, 5-33): write X ^= 0 or BIT(...)")
    if \anyLength & val~v~length \= 1 then self~refuse("FLAVOUR", "a condition must be BIT(1) in this flavour, and it has" val~v~length "bits (manual p. 13-13)")
  end
  if val~isA(.PlVal) then if val~t~kind == "BIT" then do
    if val~v~length \= 1 then if \self~dialect~lax("IF") then self~noteCondition(val)
    return val~v~pos("1") > 0
  end
  val = self~scalar(val)
  if \self~dialect~lax("IF") then if val~t~kind \== "BIT" | val~v~length \= 1 then self~noteCondition(val)
  yes = self~toBit(val)~pos("1") > 0
  if \yes then if val~t~isArith then if val~t~kind \== "CPLX" then if val~t~kind \== "PIC" then if val~v \= 0 then,
    self~note("FRACTION_IS_FALSE", "the number" self~plain(val~v) "stands as a condition and is not 0, and the condition is false: only its whole part becomes bits. Write X ^= 0")
  return yes

/* ---------------------------------------------------------- statements */
::method xNULL
  return .nil
::method xDCL
  return .nil
::method xPROC
  return .nil

/* A(F(x)) += 1: the subscripts once, then the assignment with their values */
::method subscriptsOnce
  use arg s, f
  t = s~targets[1]~copy
  parts = .array~new
  do part over t~parts
    part = part~copy
    if part~args \== .nil then do
      args = .array~new
      do a over part~args
        if a~kind == "STAR" | a~kind == "NUM" then args~append(a)
        else do
          v = self~scalar(self~ev(a, f))
          w = a~copy
          w~kind = "NUM"
          w~val = v~v
          w~pv = v
          args~append(w)
        end
      end
      part~args = args
    end
    parts~append(part)
  end
  t~parts = parts
  s2 = s~copy
  s2~remove("ONCE")
  s2~targets = .array~of(t)
  s2~rhs = s~rhs~copy
  s2~rhs~lhs = t
  return s2

::method xASSIGN
  expose steps
  use arg s, f
  if s~once == 1 then s = self~subscriptsOnce(s, f)
  /* NAME = expression with one single variable: the commonest statement */
  quick = s~quick
  if quick == .nil then do
    quick = self~quickAssign(s)
    s~quick = quick
  end
  self~poisonAt = steps
  self~poison = .nil
  self~lostQuotient = ""
  self~elemAt = 0
  signal on syntax name poisoned
  if quick then do
    thing = self~lookup(f, s~targets[1]~parts[1]~name)
    if thing~isA(.PlVar) then if thing~t~kind \== "AREA" then if thing~t~kind \== "ENTRY" then do
      self~store(thing, self~ev(s~rhs, f))
      if self~lostQuotient == "" then do
        signal off syntax
        self~poisonAt = -1
        return .nil
      end
      if thing~t~kind == "FLOAT" | (thing~t~kind == "FIXED" & thing~t~q > 0) then self~noteQuotient(thing~name)
      signal off syntax
      self~poisonAt = -1
      return .nil
    end
  end
  /* A = B + 1 with arrays: element by element, in order. An element of A   */
  /* that the expression names (A = A * A(1)) has its new value once it is  */
  /* stored, as on the machine.                                             */
  rk = s~rhs~kind
  byElement = (rk == "BIN" | rk == "UN" | rk == "PAREN")
  /* A = ABS(A - A(1)): a function of an array goes element by element too */
  if \byElement & rk == "REF" & s~byName \== 1 & s~targets~items = 1 then if s~rhs~parts[1]~args \== .nil then if \self~isVarRef(s~rhs, f) then byElement = self~givesArray(s~rhs, f)
  if s~byName \== 1 & s~targets~items = 1 & byElement then do
    t = s~targets[1]
    name = t~parts[1]~name
    thing = .nil
    if t~ptr == .nil then thing = self~lookup(f, name)
    if thing \== .nil then if thing~isA(.PlArray) | thing~isA(.PlStruct) | thing~isA(.PlBased) | thing~isA(.PlDefined) then do
      st = self~resolveRef(t, f)
      typed = st
      if typed~isA(.PlArray) then if typed~cells~items > 0 then typed = typed~cells[1]
      if typed~isA(.PlStruct) then if typed~structType \== .nil then self~refuse("TYPE", st~name "is of" self~typeWords(typed~structType)": there are no operations on whole structures of a TYPE")
      if st~isA(.PlArray) | st~isA(.PlStruct) then do
        if self~dialect~scalarOperands then self~scalarOnly(st~name, s~rhs, f)
        /* a structure is taken member by member, an array element by element */
        if st~isA(.PlStruct) then do
          tc = .array~new
          self~leaves(st, tc)
        end
        else tc = st~cells
        /* an array of structures: every single value of it, in the order of storage */
        if tc~items > 0 then if \tc[1]~isA(.PlVar) then do
          tc = .array~new
          self~leaves(st, tc)
        end
        n = tc~items
        self~elemCount = n
        self~elemDims = st
        do i = 1 to n
          if \tc[i]~isA(.PlVar) then self~refuse("AGGREGATE", "an expression cannot be assigned to" st~name", an array of structures")
          self~elemAt = i
          v = self~ev(s~rhs, f)
          self~store(tc[i], self~scalar(v))
        end
        self~elemAt = 0
        signal off syntax
        self~poisonAt = -1
        return .nil
      end
    end
  end
  v = .nil
  /* E = P for an ENTRY variable: the procedure itself, also when P is a function without parameters */
  /* (LR, Entry invocation or entry value)                                                           */
  if rk == "REF" & self~entryVars then if s~rhs~ptr == .nil & s~rhs~parts~items = 1 then if s~rhs~parts[1]~args == .nil & s~rhs~callArgs == .nil then do
    thing = self~lookup(f, s~rhs~parts[1]~name)
    if thing~isA(.PlEntry) then do
      st = self~resolveRef(s~targets[1], f)
      if st~isA(.PlVar) then if st~t~kind == "ENTRY" then v = .PlVal~new(thing, .PlType~other("ENTRY"))
    end
  end
  if v == .nil then v = self~ev(s~rhs, f)
  /* the guard stays up while the value is stored: SIZE and CONVERSION are */
  /* raised there, and an ON-unit that comes back is treated the same way   */
  if s~byName == 1 then do
    do t over s~targets
      st = self~resolveRef(t, f)
      if \self~oneOf(st)~isA(.PlStruct) | \self~oneOf(v)~isA(.PlStruct) then self~refuse("AGGREGATE", "BY NAME needs a structure on both sides")
      self~byNamePair(st, v)
      common = .false
      do nm over self~oneOf(st)~names
        if self~oneOf(v)~names~hasItem(nm) then common = .true
      end
      if \common then self~note("BY_NAME_NOTHING", "the structures" st~name "and" v~name "have no member name in common: this assignment BY NAME changes nothing")
    end
    signal off syntax
    self~poisonAt = -1
    return .nil
  end
  if s~targets~items > 1 then if v~isA(.PlStruct) then if self~hasUnion(v) then,
    self~refuse("AGGREGATE", v~name "has a UNION, and a structure with a UNION is not allowed in an assignment with more than one target (LR, Assignments to UNIONs). Write one assignment for each")
  do t over s~targets
    self~assignTo(t, v, f)
  end
  if self~lostQuotient \== "" then do
    tt = self~quietType(s~targets[1], f)
    if tt \== .nil then if tt~kind == "FLOAT" | (tt~kind == "FIXED" & tt~q > 0) then self~noteQuotient(s~targets[1]~parts[1]~name)
  end
  if rk == "BIN" then if "= ^= < > <= >="~wordPos(s~rhs~op) > 0 then do
    tt = self~quietType(s~targets[1], f)
    if tt \== .nil then if tt~kind == "FIXED" | tt~kind == "FLOAT" then,
      self~note("COMPARISON_STORED", "the result of a comparison, 0 or 1, is stored in the number" s~targets[1]~parts[1]~name": X = Y = Z compares Y with Z. To give Z to both write X, Y = Z")
  end
  signal off syntax
  self~poisonAt = -1
  return .nil
poisoned:
  self~elemAt = 0
  self~poisonAt = -1
  p = self~poison
  if p == .nil then raise propagate
  /* An ON-unit came back to the point of an arithmetic fault in this          */
  /* assignment. The compilers of IBM go on, and the target holds what the     */
  /* machine left (witness: PL/I (F), REQ-00016489). The engine goes on too    */
  /* and lets nobody use that value.                                           */
  self~poison = .nil
  self~lostQuotient = ""
  self~cur = f
  f~line = s~line
  names = ""
  do t over s~targets
    st = .nil
    if t~ptr == .nil & t~parts~items = 1 then if \self~isPseudo(t~parts[1]~name) | t~parts[1]~args == .nil then st = self~resolveRef(t, f)
    if st == .nil then self~refuse("UNDEFINED", p)
    if \st~isA(.PlVar) then self~refuse("UNDEFINED", p)
    st~v = .nil
    st~bad = .nil
    st~part = .nil
    if st~overlay \== .nil then self~flushOverlay(st~overlay, st)
    names = names st~name
  end
  self~note("UNDEFINED_VALUE", p". The program goes on, as the compilers of IBM do;" names~strip "has no defined value now and its use before a new assignment is refused")
  return .nil

::method noteQuotient
  use arg name
  self~note("WHOLE_QUOTIENT", self~lostQuotient "of FIXED BINARY numbers is a whole number by the rule, and its fraction is lost before it comes to" name", which has room for one. Use DECIMAL(...) or FLOAT(...) on one of them")

/* .true for NAME = expression, when nothing in the statement asks for more than that */
::method quickAssign
  use arg s
  if s~byName == 1 | s~targets~items \= 1 then return .false
  t = s~targets[1]
  if t~kind \== "REF" then return .false
  if t~ptr \== .nil | t~callArgs \== .nil | t~parts~items \= 1 then return .false
  if t~parts[1]~args \== .nil then return .false
  if "ONSOURCE ONCHAR"~wordPos(t~parts[1]~name) > 0 then return .false
  if s~rhs~kind == "BIN" then if "= ^= < > <= >="~wordPos(s~rhs~op) > 0 then return .false
  return .true

/* is there a UNION in this structure, at any level? */
::method hasUnion
  use arg st
  st = self~oneOf(st)
  if \st~isA(.PlStruct) then return .false
  if st~isUnion then return .true
  do n over st~names
    if self~hasUnion(st~kids[n]) then return .true
  end
  return .false

/* members of the same name are assigned; the others stay as they are */
::method byName
  use arg to, from
  if to~isUnion | from~isUnion then self~refuse("AGGREGATE", "BY NAME with a UNION is not allowed (LR, Assignments to UNIONs)")
  if to~structType \== .nil | from~structType \== .nil then self~refuse("TYPE", "BY NAME with a structure TYPE is not supported")
  do n over to~names
    if \from~kids~hasIndex(n) then iterate
    self~byNamePair(to~kids[n], from~kids[n])
  end

/* a generated assignment of BY NAME: of structures, of arrays of structures element by element */
/* (LR, Structure assignments using the BY NAME option, step 2), or of elements                 */
::method byNamePair
  use arg a, b
  toStruct = self~oneOf(a)~isA(.PlStruct)
  if toStruct \= self~oneOf(b)~isA(.PlStruct) then,
    self~refuse("AGGREGATE", "BY NAME:" a~name "is a structure on one side and no structure on the other")
  if \toStruct then do
    self~store(a, self~whole(b))
    return
  end
  if a~isA(.PlArray) then do
    if b~isA(.PlArray) then do
      if a~dims~items \= b~dims~items then self~refuse("AGGREGATE", "BY NAME: the arrays of structures" a~name "have" a~dims~items "and" b~dims~items "dimensions")
      do k = 1 to a~dims~items
        if a~dims[k][1] \= b~dims[k][1] | a~dims[k][2] \= b~dims[k][2] then,
          self~refuse("AGGREGATE", "BY NAME: the arrays of structures" a~name "have different bounds in dimension" k":" a~dims[k][1] || ":" || a~dims[k][2] "and" b~dims[k][1] || ":" || b~dims[k][2])
      end
    end
    do i = 1 to a~cells~items
      if b~isA(.PlArray) then self~byNamePair(a~cells[i], b~cells[i])
      else self~byNamePair(a~cells[i], b)
    end
    return
  end
  if b~isA(.PlArray) then self~refuse("AGGREGATE", "BY NAME: an array of structures cannot be assigned to the one structure" a~name)
  self~byName(a, b)

::method xFORMAT
  return .nil

/* a flavour without aggregate expressions: an operator in an assignment to  */
/* an array or structure is refused if an operand is an array or structure;  */
/* single values spread over the target are allowed                          */
::method scalarOnly
  use arg target, n, f
  k = n~kind
  if k == "PAREN" | k == "UN" then do
    self~scalarOnly(target, n~rhs, f)
    return
  end
  if k == "BIN" then do
    self~scalarOnly(target, n~lhs, f)
    self~scalarOnly(target, n~rhs, f)
    return
  end
  if k \== "REF" then return
  if n~ptr \== .nil then return
  thing = self~lookup(f, n~parts[1]~name)
  if thing == .nil then return
  if \(thing~isA(.PlArray) | thing~isA(.PlStruct)) then return
  st = self~resolveRef(n, f)
  if st~isA(.PlArray) | st~isA(.PlStruct) then,
    self~refuse("FLAVOUR", "the operands of an operation must be single values in AS/400 PL/I (manual p. 9-4):" st~name "is an array or a structure")

/* control that comes to an ENTRY statement passes it */
::method xENTRYPT
  return .nil

/* PL/I statements given as text, for the parts of the engine that have no parser of their own */
::method parseStatements
  use arg text
  return .PlParser~new(text, self~members, self~dialect)~injected

::method assignTo
  use arg t, v, f
  first = t~parts[1]
  name = first~name
  if t~ptr == .nil & first~args \== .nil & t~parts~items = 1 then if self~isPseudo(name) then do
    thing = self~lookup(f, name)
    if thing == .nil | thing == "BUILTIN" then do
      self~pseudo(name, first~args, self~scalar(v), f)
      return
    end
  end
  if t~ptr == .nil & first~args == .nil & t~parts~items = 1 then if name == "ONSOURCE" | name == "ONCHAR" then do
    thing = self~lookup(f, name)
    if thing == .nil | thing == "BUILTIN" then do
      self~pseudo(name, .array~new, self~scalar(v), f)
      return
    end
  end
  st = self~resolveRef(t, f)
  if self~dialect~subsetG then if \st~isA(.PlVar) then self~sameParts(st, v)
  if st~isA(.PlEntry) | st~isA(.PlLabel) | st~isA(.PlFile) then self~refuse("TYPE", name "is a constant and cannot be assigned to")
  if st~isA(.PlVar) then if st~t~kind == "AREA" then self~areaTarget = self~areaText(t)
  self~store(st, v)

::method noteCondition
  use arg val
  self~note("CONDITION_NOT_BIT1", "the condition is" val~t~text "and not BIT(1): it is true when any of its bits is 1. The compiler flags it by default, which is RULES(NOLAXIF). Write the comparison that is meant," (val~t~kind == "BIT")~?("^= ''B", (val~t~isArith)~?("^= 0", "= '1'B")))

/* LR, IF statement, Short-circuit evaluation: A & B with A false, A | B with A true, and B is not evaluated, */
/* when both are comparisons or what the manual lists beside them. It says so of IF only. WHILE, UNTIL and     */
/* WHEN are taken to do the same, and where B could go wrong or do something, the note SHORT_CIRCUIT tells it  */
::method condition
  use arg n, f, elsewhere = .false, anyLength = .false
  k = n~kind
  if k == "PAREN" then return self~condition(n~rhs, f, elsewhere, anyLength)
  if k == "BIN" then if n~op == "&" | n~op == "|" then if self~shortable(n, f) then do
    left = self~condition(n~lhs, f, elsewhere)
    if left == (n~op == "|") then do
      if elsewhere then if self~risky(n~rhs, f) then self~note("SHORT_CIRCUIT", "the first operand of" n~op "decides, and the second is not evaluated. The manual promises that for IF; for WHILE, UNTIL and WHEN it is taken to be the same")
      return left
    end
    return self~condition(n~rhs, f, elsewhere)
  end
  if k == "UN" then if n~op == "^" then if self~shortable(n~rhs, f) then return \self~condition(n~rhs, f, elsewhere)
  return self~truth(self~ev(n, f), anyLength)

/* .true when the manual lists every operand of the expression; kept in the node */
::method shortable
  use arg n, f
  if n~short \== .nil then return n~short
  n~short = self~findShortable(n, f)
  return n~short

::method findShortable
  use arg n, f
  if \self~dialect~shortCircuit then return .false
  k = n~kind
  if k == "PAREN" then return self~shortable(n~rhs, f)
  if k == "UN" then return n~op == "^" & self~shortable(n~rhs, f)
  if k == "BITC" then return n~val~length = 1
  if k == "BIN" then do
    if n~op == "&" | n~op == "|" then do
      if \self~shortable(n~lhs, f) then return .false
      return self~shortable(n~rhs, f)
    end
    return "= ^= < > <= >= ^< ^> <>"~wordPos(n~op) > 0
  end
  if k \== "REF" then return .false
  first = n~parts[1]
  name = first~name
  d = self~declarationOf(n, f)
  if d \== .nil then do
    if d~isEntry == 1 then do
      if first~args == .nil then return .false
      d = d~returns
      if d == .nil then return .false
    end
    return self~oneBit(d)
  end
  if n~parts~items > 1 | n~ptr \== .nil then return .false
  thing = self~lookup(f, name)
  if thing~isA(.PlEntry) then do
    if first~args == .nil then return .false
    d = thing~proc~returns
    if thing~alt \== .nil then d = thing~alt~returns
    if d == .nil then return .false
    return self~oneBit(d)
  end
  if thing \== .nil then if thing \== "BUILTIN" then return .false
  if \self~isBuiltinName(name) | first~args == .nil then return .false
  if name == "SUBSTR" then do
    if first~args~items \= 3 then return .false
    last = first~args[3]
    if last~kind \== "NUM" then return .false
    return last~val = 1
  end
  if name == "ALL" | name == "ANY" then do
    if first~args~items \= 1 then return .false
    return self~shortable(first~args[1], f)
  end
  return "CHECKSTG ENDFILE FILEOPEN ISFINITE ISINF ISMAIN ISNAN ISNORMAL ISZERO OMITTED PRESENT UNALLOCATED VALID VALIDDATE"~wordPos(name) > 0

/* BIT(1) that is not VARYING */
::method oneBit
  use arg d
  if d~str \== "BIT" | d~varying == 1 | d~lenStar == 1 then return .false
  if d~lenE == .nil then return .true
  if d~lenE~kind \== "NUM" then return .false
  return d~lenE~val = 1

/* the declaration a reference means, without looking at subscripts or pointers; .nil when it is not found */
::method declarationOf
  use arg n, f
  names = .array~new
  do x over n~parts
    names~append(x~name)
  end
  g = f
  do while g \== .nil
    dm = g~block~declMap
    d = .nil
    if dm \== .nil then d = dm[names[1]]
    if d \== .nil then do i = 2 to names~items while d \== .nil
      d = self~declBelow(d, names[i], n)
    end
    if d \== .nil then return d
    mi = g~block~memberIndex
    if mi \== .nil & dm \== .nil then do
      paths = mi[names[names~items]]
      if paths \== .nil then if paths~items = 1 then do
        d = dm[paths[1][1]]
        do i = 2 to paths[1]~items while d \== .nil
          nxt = .nil
          if d~kids \== .nil then do kid over d~kids
            if kid~name == paths[1][i] then nxt = kid
          end
          d = nxt
        end
        if d \== .nil then return d
      end
    end
    g = g~parent
  end
  return .nil

/* can the evaluation fail or do something: a subscript, a pointer, a function with arguments */
::method risky
  use arg n, f
  k = n~kind
  if k == "PAREN" | k == "UN" then return self~risky(n~rhs, f)
  if k == "BIN" then do
    if self~risky(n~lhs, f) then return .true
    return self~risky(n~rhs, f)
  end
  if k \== "REF" then return .false
  if n~ptr \== .nil | n~callArgs \== .nil then return .true
  do x over n~parts
    if x~args \== .nil then return .true
  end
  thing = self~lookup(f, n~parts[1]~name)
  if thing == .nil then do
    mp = self~findMemberPath(f, n~parts[1]~name)
    if mp \== .nil then thing = mp[1]
  end
  return thing~isA(.PlBased)

::method xIF
  expose checking
  use arg s, f
  c = s~cond
  if c~plainTest == .nil then do
    /* a comparison by itself needs no thought about its second operand */
    k = c~kind
    c~plainTest = (k == "REF")
    if k == "BIN" then c~plainTest = (c~op \== "&" & c~op \== "|")
  end
  if c~plainTest then yes = self~truth(self~ev(c, f))
  else yes = self~condition(c, f)
  if checking then self~checkDone(f)          -- what the condition passed to functions, before THEN
  if yes then return self~step(s~thenS, f)
  if s~elseS \== .nil then return self~step(s~elseS, f)
  return .nil

::method xGROUP
  use arg s, f
  return self~leaveGroup(self~runList(s~body, f), s)

/* what came of a plain group: LEAVE ends it */
::method leaveGroup
  use arg r, s
  if r \== .nil then if r~kind == "LEAVE" then if r~name == "" | s~labels~hasItem(r~name) then do
    if r~name == "" then self~note("LEAVE_PLAIN_GROUP", "LEAVE without a label leaves the nearest DO group, and that is this plain DO; ... END; not a loop around it")
    return .nil
  end
  return r

/* what a jump out of a loop body means for the loop: LEAVE, ITERATE or OUT */
::method loopJump
  use arg r, s
  if r~kind == "LEAVE" | r~kind == "ITERATE" then if r~name == "" | s~labels~hasItem(r~name) then return r~kind
  return "OUT"

/* a loop with nothing in it runs no statement: its turns are counted here, so that maxSteps ends it too */
::method emptyTurn
  expose emptyTurns maxSteps
  emptyTurns = emptyTurns + 1
  if emptyTurns > maxSteps then self~refuse("STEP_LIMIT", "a DO group with nothing in it has gone round" maxSteps "times; that is the limit (maxSteps)")

::method xLOOP
  expose checking
  use arg s, f
  if s~var == .nil then do
    do forever
      if s~whileE \== .nil then if \self~condition(s~whileE, f, .true) then leave
      if s~body~items = 0 then self~emptyTurn
      r = self~runList(s~body, f)
      if r \== .nil then do
        act = self~loopJump(r, s)
        if act == "LEAVE" then leave
        if act == "OUT" then return r
      end
      if s~untilE \== .nil then if self~condition(s~untilE, f, .true) then leave
    end
    return .nil
  end
  done = .false
  /* the variable is found once, before the first value is worked out (LR, DO, reference) */
  st = self~resolveRef(s~var, f)
  if \st~isA(.PlVar) then self~refuse("TYPE", "the control variable of a DO loop must be a single variable")
  if st~t~kind == "CPLX" then self~refuse("TYPE", st~name "is COMPLEX and controls a DO loop: not supported")
  do sp over s~specs
    /* the first value, the limit and the step are worked out before the variable changes: */
    /* DO I = 1 TO I goes to the old I                                                     */
    fromV = self~ev(sp~fromE, f)
    /* AS/400: the variable has its first value already when TO and BY are worked out (manual p. 13-7) */
    early = self~dialect~subsetG
    if early then self~store(st, fromV)
    toV = .nil
    byV = .nil
    thruV = .nil
    if sp~toE \== .nil then toV = self~arithOf(self~scalar(self~ev(sp~toE, f)))
    if sp~byE \== .nil then byV = self~arithOf(self~scalar(self~ev(sp~byE, f)))
    else if toV \== .nil then byV = .PlVal~new(1, .PlType~fixed("DEC", 1, 0))
    if sp~thruE \== .nil then thruV = self~scalar(self~ev(sp~thruE, f))
    if \early then self~store(st, fromV)
    if checking then self~checkRef(s~var, f)
    if byV \== .nil then if st~t~kind == "FLOAT" then if byV~v * 1048576 \= (byV~v * 1048576)~trunc then,
      self~note("LOOP_FLOAT", "the FLOAT control variable" st~name "goes by steps of" self~plain(byV~v)": such a step is not exact on the machine, so the last turn may be missing there or be one too many. Count with a FIXED variable")
    do forever
      f~line = s~line
      if toV \== .nil then do
        if byV~v >= 0 then do
          if self~compare(">", self~load(st), toV) then leave
        end
        else if self~compare("<", self~load(st), toV) then leave
      end
      if sp~whileE \== .nil then if \self~condition(sp~whileE, f, .true) then leave
      if s~body~items = 0 then self~emptyTurn
      before = st~v
      r = self~runList(s~body, f)
      if toV \== .nil then if st~v \== before then if r == .nil then if st~v \== .nil & before \== .nil then if st~overlay == .nil then,
        self~note("LOOP_VARIABLE_CHANGED", st~name "controls the DO loop and is changed inside it, from" self~plain(before) "to" self~plain(st~v)": the loop goes on from the new value, so it makes more or fewer turns than its limits say")
      if r \== .nil then do
        act = self~loopJump(r, s)
        if act == "LEAVE" then do
          done = .true
          leave
        end
        if act == "OUT" then return r
      end
      f~line = s~line
      if sp~untilE \== .nil then if self~condition(sp~untilE, f, .true) then leave
      if thruV \== .nil then do
        if self~compare((sp~down)~?("<=", ">="), self~load(st), thruV) then leave
        self~store(st, self~nextValue(self~load(st), sp~down))
      end
      else if sp~repeatE \== .nil then self~store(st, self~ev(sp~repeatE, f))
      else if byV \== .nil then do
        old = self~load(st)
        self~store(st, self~binop("+", old, byV))
        new = self~load(st)
        if new~v = old~v then if byV~v \= 0 then,
          self~note("LOOP_STANDS", "the step" self~plain(byV~v) "does not change the control variable" st~name", which is" st~t~text": the loop never comes to its limit")
        /* past the end of its type the variable comes back at the other side */
        if old~t~kind == "FIXED" & new~t~kind == "FIXED" then if (byV~v > 0 & new~v < old~v) | (byV~v < 0 & new~v > old~v) then,
          self~note("LOOP_WRAPS", "the control variable" st~name "went from" self~plain(old~v) "to" self~plain(new~v)": its type holds no value beyond the limit, so the loop may never end")
      end
      else leave
      if checking then self~checkRef(s~var, f)
    end
    if done then leave
  end
  return .nil

::method ordinalStep
  use arg v, by
  set = v~t~ordSet
  at = set~place(v~v) + by
  if at < 1 | at > set~names~items then self~refuse("UNDEFINED", "the loop goes past the" (at < 1)~?("first", "last") "member of" set~name)
  return .PlVal~new(set~values[at], v~t)

/* UPTHRU and DOWNTHRU: the next or the last ordinal, or one more or less */
::method nextValue
  use arg v, down
  if v~t~kind == "ORD" then return self~ordinalStep(v, (down)~?(-1, 1))
  one = .PlVal~new(1, .PlType~fixed("DEC", 1, 0))
  return self~binop((down)~?("-", "+"), v, one)

::method xSELECT
  use arg s, f
  if s~expr \== .nil then do
    v = self~scalar(self~ev(s~expr, f))
    do w over s~whens
      do e over w~exprs
        if self~compare("=", v, self~scalar(self~ev(e, f))) then return self~step(w~body, f)
      end
    end
  end
  else do w over s~whens
    do e over w~exprs
      if self~condition(e, f, .true, .true) then return self~step(w~body, f)
    end
  end
  if s~other \== .nil then return self~step(s~other, f)
  self~raiseError(3, "no WHEN of the SELECT group is true and there is no OTHERWISE")
  return .nil

/* An entry value names a procedure and the activation of the block it is written in. */
/* It is good as long as that block is active (LR, Entry data).                       */
::method entryLives
  use arg entry, name, f
  if \entry~isA(.PlEntry) then return
  home = entry~frame
  if home == .nil then return
  if home~parent == .nil then return
  if home~block~kind == "PACKAGE" then return
  older = .false
  g = f
  do while g \== .nil
    if g == home then do
      if older then self~note("ENTRY_OLDER", name "holds" entry~name "of an earlier call of" home~procName", which has been called again since: the procedure sees the variables of the earlier call. The manual calls such a value valid only while that call is the current one (LR, Entry data)")
      return
    end
    if g~block == home~block then older = .true
    g = g~caller
  end
  self~refuse("ENTRY", name "holds the procedure" entry~name", and the block it is written in has ended: its variables are gone (LR, Entry data)")

/* the procedure that an element of an array of entry variables holds */
::method entryElement
  use arg n, f
  args = n~callArgs
  n~callArgs = .nil
  /* CALL FUN(13)(); what the function returns is called (SC09-1156 p. 14-9; LR, Entry data) */
  if n~ptr == .nil & n~parts~items = 1 & n~parts[1]~args \== .nil then if self~lookupAny(f, n~parts[1]~name)~isA(.PlEntry) then do
    got = self~ev(n, f)
    n~callArgs = args
    if \got~isA(.PlVal) then self~refuse("TYPE", n~parts[1]~name "gives no procedure to call")
    if got~t~kind \== "ENTRY" then self~refuse("TYPE", n~parts[1]~name "returns" got~t~text "and its value is called like a procedure")
    self~entryLives(got~v, n~parts[1]~name, f)
    return got~v
  end
  st = self~resolveRef(n, f)
  n~callArgs = args
  if \st~isA(.PlVar) then self~refuse("TYPE", n~parts[1]~name "with two lists in parentheses: the first must pick one entry variable")
  if st~t~kind \== "ENTRY" then self~refuse("TYPE", st~name "is" st~t~text "and is called like a procedure")
  v = self~load(st)~v
  if v == "NULL" then self~refuse("NULL_POINTER", st~name "holds NULLENTRY(), and no procedure")
  self~entryLives(v, st~name, f)
  if st~entryDecl \== .nil then self~checkEntry(st~entryDecl, v, .false, f)
  return v

/* the declaration DCL name ENTRY(...) that holds in the block of f, .nil when there is none */
::method entryDeclOf
  use arg f, name
  g = f
  do while g \== .nil
    if g~vars~hasIndex(name) then return .nil
    if g~block~declMap \== .nil then do
      d = g~block~declMap[name]
      if d \== .nil then if d~isEntry == 1 then return d
      if d \== .nil then return .nil
    end
    g = g~parent
  end
  return .nil

/* What ENTRY(...) RETURNS(...) says of a procedure must be what the procedure is: the real  */
/* program makes the argument after the one and reads it after the other. Once for each pair. */
::method checkEntry
  use arg ed, entry, asFunction, f
  if \entry~isA(.PlEntry) then return
  if ed~checked == .nil then ed~checked = .IdentityTable~new
  key = entry~proc
  if entry~alt \== .nil then key = entry~alt
  was = ed~checked[key]
  if was == 2 | (was == 1 & \asFunction) then return
  ed~checked[key] = 1 + asFunction
  name = entry~name
  proc = entry~proc
  params = proc~params
  returns = proc~returns
  if entry~alt \== .nil then do
    params = entry~alt~params
    returns = entry~alt~returns
  end
  self~prepareBlock(proc)
  tf = .PlFrame~new(proc, entry~frame, .nil)
  if ed~descs \== .nil then do
    if ed~descs~items > params~items then self~refuse("ENTRY", ed~name "is declared with" ed~descs~items "parameter(s), and" name "has" params~items)
    do i = 1 to params~items
      pd = proc~declMap[params[i]]
      if i > ed~descs~items then do
        if pd \== .nil then if pd~optional == 1 then iterate
        self~refuse("ENTRY", ed~name "is declared with" ed~descs~items "parameter(s), and" name "has" params~items)
      end
      d = ed~descs[i]
      if d == .nil then iterate
      if pd == .nil then pd = self~impliedDecl(params[i], proc)
      self~checkDescriptor(ed, i, d, pd, name, params[i], f, tf)
    end
  end
  if \asFunction then return
  if ed~returns == .nil then self~refuse("ENTRY", ed~name "is used as a function, and its declaration has no RETURNS:" name "returns a value that would be taken for something else. Write ENTRY(...) RETURNS(...) as in" name)
  if returns == .nil then return
  if ed~returns~lenStar == 1 | returns~lenStar == 1 then return
  a = self~descType(ed~returns, ed~name, f)
  b = self~descType(returns, name, tf)
  if a~sig \== b~sig then self~refuse("ENTRY", ed~name "is declared with RETURNS("a~text"), and" name "returns" b~text)

::method descType
  use arg d, name, f
  d2 = d~copy
  d2~name = name
  return self~typeOf(d2, f, (d2~lenStar == 1)~?(1, .nil))

::method checkDescriptor
  use arg ed, i, d, pd, name, pn, f, tf
  where = "parameter" i "of" ed~name
  if pd~kids \== .nil | pd~like \== .nil then self~refuse("ENTRY", where "is declared as one value or an array, and" pn "of" name "is a structure")
  if (d~dims == .nil) \= (pd~dims == .nil) then self~refuse("ENTRY", where "is" (d~dims == .nil)~?("no array", "an array")", and" pn "of" name "is" (pd~dims == .nil)~?("none", "one"))
  if d~dims \== .nil then if d~dims~items \= pd~dims~items then self~refuse("ENTRY", where "has" d~dims~items "dimension(s), and" pn "of" name "has" pd~dims~items)
  if d~areaAttr == 1 | pd~areaAttr == 1 | d~offsetAttr == 1 | pd~offsetAttr == 1 then return
  a = self~descType(d, "ENTRY", f)
  if pd~extentsKnown \== 1 then self~paramExtents(tf~block, tf~parent, .array~of(pn))
  b = self~typeOf(pd, tf, (pd~lenStar == 1)~?(1, .nil))
  star = (d~lenStar == 1 | pd~lenStar == 1)
  if star then same = (a~kind == b~kind & a~varying = b~varying)
  else same = (a~sig == b~sig)
  if \same then self~refuse("ENTRY", where "is" a~text", and" pn "of" name "is" b~text": the argument would be made after the one and read after the other")

::method xCALL
  use arg s, f
  if s~ref~callArgs \== .nil then do
    r = self~invoke(self~entryElement(s~ref, f), s~ref~callArgs, f)
    f~line = s~line
    if r \== .nil then if r~kind \== "RETURN" then return r
    return .nil
  end
  first = s~ref~parts[1]
  name = first~name
  thing = self~lookupAny(f, name)
  if thing \== .nil then if thing~isA(.PlVar) then if thing~t~kind == "ENTRY" then do
    ed = thing~entryDecl
    thing = self~load(thing)~v
    self~entryLives(thing, name, f)
    if ed \== .nil then self~checkEntry(ed, thing, .false, f)
  end
  if self~descsSeen then if thing~isA(.PlEntry) then do
    ed = self~entryDeclOf(f, name)
    if ed \== .nil then self~checkEntry(ed, thing, .false, f)
  end
  cargs = first~args
  /* CALL E(2); picks an element of an array of entry variables, which has no arguments */
  if thing~isA(.PlArray) then if cargs \== .nil then do
    thing = self~entryElement(s~ref, f)
    cargs = .nil
    name = name"("s~ref~parts[1]~args~items "subscript(s))"
  end
  if thing \== .nil then if thing~isA(.PlGeneric) then thing = self~pickGeneric(thing, first~args, f)
  if thing \== .nil then if thing~isA(.PlFetchEntry) then do
    r = self~callFetched(thing, first~args, f)
    f~line = s~line
    return r
  end
  if thing == .nil | thing == "BUILTIN" then do
    if self~builtinCall(name, first~args, f) then return .nil
    if name == "PLITDLI" | name == "CEETDLI" then if self~commander == .nil | self~dliHost \== .nil then do
      self~dliCall(name, first~args, f)
      f~line = s~line
      return .nil
    end
    if self~commander \== .nil then if self~hostCall(name, first~args, f) then do
      f~line = s~line
      return .nil
    end
    self~refuse("UNKNOWN", "CALL" name": there is no procedure of that name in the source" || plMeant(name, self~namesInReach(f)) || (self~commander == .nil)~?("", ", and the host has no program of that name"))
  end
  if thing == "NULL" then self~refuse("NULL_POINTER", "CALL" name":" name "holds NULLENTRY(), and no procedure")
  if \thing~isA(.PlEntry) then self~refuse("TYPE", "CALL" name":" name "is not a procedure")
  r = self~invoke(thing, cargs, f)
  f~line = s~line
  if r == .nil then return .nil
  if r~kind == "RETURN" then do
    if r~val \== .nil then self~note("VALUE_DROPPED", name "returns a value and is called by CALL: the value is dropped")
    return .nil
  end
  return r

/* ----------------------------------------------- FETCH and RELEASE */
/* A procedure of another compilation unit is looked for only among what the */
/* caller gave: the table library (name to source) and the folder libraryDir. */
/* Nothing else is searched.                                                  */
::method nameFetchables
  use arg prog, g
  do n over prog~fetchNames
    t = g~vars[n]
    if t \== .nil then do
      if \t~isA(.PlFetchEntry) then self~refuse("UNSUPPORTED", "FETCH or RELEASE of" n", a procedure of this source: it is part of the same load module")
      iterate
    end
    g~vars[n] = .PlFetchEntry~new(n, g)
  end

/* the name that the system knows the entry constant by */
::method systemName
  use arg entry, f
  g = f
  do while g \== .nil
    d = .nil
    if g~block~declMap \== .nil then d = g~block~declMap[entry~name]
    if d \== .nil then do
      if d~variable == 1 | d~stg \== .nil then self~refuse("UNSUPPORTED", entry~name "is an entry variable: FETCH and RELEASE take entry constants")
      if d~extName \== .nil then return d~extName~upper
      leave
    end
    g = g~parent
  end
  return entry~name

::method xFETCH
  use arg s, f
  do it over s~fetches
    thing = self~lookupAny(f, it~name)
    if thing == .nil then self~refuse("UNSUPPORTED", "FETCH" it~name": the name is not an entry constant here")
    if \thing~isA(.PlFetchEntry) then self~refuse("UNSUPPORTED", "FETCH" it~name": the name is not that of a separately compiled procedure")
    if it~title \== .nil then name = self~toChar(self~scalar(self~ev(it~title, f)))~strip~upper
    else name = self~systemName(thing, f)
    self~loadModule(name)
    thing~loaded = name
  end
  return .nil

::method xRELEASE
  use arg s, f
  g = f
  do while g~parent \== .nil
    g = g~parent
  end
  do m over self~modules~allItems
    if m~frame == g then self~refuse("UNSUPPORTED", "RELEASE in a fetched procedure: the manual does not allow it")
  end
  if s~all == 1 then do
    do name over self~modules~allIndexes
      self~unload(name)
    end
    do t over g~vars~allItems
      if t~isA(.PlFetchEntry) then t~loaded = ""
    end
    return .nil
  end
  do it over s~fetches
    thing = self~lookupAny(f, it~name)
    if thing == .nil then iterate
    if \thing~isA(.PlFetchEntry) then self~refuse("UNSUPPORTED", "RELEASE" it~name": the name is not that of a separately compiled procedure")
    /* never fetched or already released: nothing is done and nothing is said */
    if thing~loaded == "" then iterate
    self~unload(thing~loaded)
    thing~loaded = ""
  end
  return .nil

::method unload
  expose statics
  use arg name
  m = self~modules[name]
  if m == .nil then return
  /* the STATIC storage of the module goes with it */
  do d over statics~allIndexes
    if d~line > m~first & d~line <= m~first + self~unitSpan then do
      st = statics[d]
      if st~isA(.PlVar) | st~isA(.PlArray) | st~isA(.PlStruct) then do
        self~markFreed(st)
        self~endedStorage[st] = 1
      end
      statics~remove(d)
    end
  end
  self~modules~remove(name)

/* the source of a load module, from what the caller gave and from nowhere else */
::method moduleSource
  use arg name
  if name == "" | name~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$") > 0 then return .nil
  if self~library~hasIndex(name) then return self~library[name]
  if self~libraryDir == "" then return .nil
  do file over .File~new(self~libraryDir)~listFiles
    if file~name~upper == name".PLI" then if file~isFile then do
      st = .Stream~new(file~absolutePath)
      text = st~charIn(1, st~chars)
      st~close
      return text
    end
  end
  return .nil

/* bring a load module into storage, if it is not there */
::method loadModule
  expose members dialect
  use arg name
  if self~modules~hasIndex(name) then return self~modules[name]
  source = self~moduleSource(name)
  if source == .nil then do
    self~raiseError(9250, "procedure to be fetched cannot be found:" name "is not among the programs that the caller gave (--fetch NAME=FILE, --fetchlib FOLDER)")
    self~refuse("UNSUPPORTED", "FETCH of" name", which cannot be found: going on after the ON-unit returns is not modelled")
  end
  if source~isA(.Array) then source = source~makeString("L", "0A"x)
  /* the lines of the module are counted from its own base, so that no line */
  /* of it can be taken for a line of the program                           */
  self~moduleLines = self~moduleLines + 1
  first = self~moduleLines * self~unitSpan
  source = self~cardImage(source, .true)
  parser = .PlParser~new("0A"x~copies(first) || source, members, dialect)
  prog = parser~program
  do nm over prog~contexts~allIndexes
    self~contexts[nm] = prog~contexts[nm]
  end
  if prog~pkg \== .nil then self~refuse("UNSUPPORTED", "module" name "is a PACKAGE: not supported in a fetched module")
  if prog~defaultRules~items > 0 | self~defaultRules~items > 0 then self~refuse("UNSUPPORTED", "DEFAULT statements together with FETCH are not supported")
  g = .PlFrame~new(prog, .nil, .nil)
  g~enabled = .directory~new
  do c over dialect~enabledAtStart~makeArray(" ")
    g~enabled[c] = 1
  end
  wanted = .nil
  do pr over prog~procs
    if pr~main = 1 then self~refuse("UNSUPPORTED", "module" name "has OPTIONS(MAIN): a fetchable procedure is not a main procedure")
    do pn over pr~names
      g~vars[pn] = .PlEntry~new(pr, g, pn)
      if pn == name then wanted = g~vars[pn]
    end
  end
  if wanted == .nil then do
    if prog~procs~items \= 1 then self~refuse("UNSUPPORTED", "module" name "holds several procedures and none of that name: which is its entry point is not known")
    wanted = g~vars[prog~procs[1]~names[1]]
  end
  self~checkModule(name, wanted~proc)
  self~nameFetchables(prog, g)
  m = .directory~new
  m~callee = wanted
  m~frame = g
  m~first = first
  self~modules[name] = m
  self~note("FETCHED", "module" name "is loaded; its lines are counted from" first + 1)
  return m

/* what a fetched module may not hold here */
::method checkModule
  use arg name, proc
  self~prepareBlock(proc)
  do d over proc~decls
    if d~ext == 1 & d~isEntry \== 1 & d~file \== 1 & d~cond \== 1 then self~refuse("UNSUPPORTED", "module" name "declares" d~name "EXTERNAL: data shared inside one load module only is not modelled")
  end
  do inner over proc~procs
    self~checkModule(name, inner)
  end

::method callFetched
  use arg thing, argNodes, f
  if thing~loaded == "" then do
    name = self~systemName(thing, f)
    self~loadModule(name)
    thing~loaded = name
  end
  m = self~loadModule(thing~loaded)
  entry = m~callee
  /* separately compiled procedures convert nothing: what is passed has to be */
  /* what the parameter says it is                                            */
  proc = entry~proc
  if argNodes == .nil then argNodes = .array~new
  if argNodes~items \= proc~params~items then,
    self~refuse("ARGUMENTS", thing~loaded "has" proc~params~items "parameter(s) and is called with" argNodes~items "argument(s)")
  i = 0
  do pn over proc~params
    i = i + 1
    d = proc~declMap[pn]
    if d == .nil then self~refuse("ARGUMENTS", "parameter" pn "of" thing~loaded "has no DECLARE: what is passed cannot be checked against it")
    if d~lenStar == 1 then self~refuse("ARGUMENTS", "parameter" pn "of" thing~loaded "takes its length from the argument, which needs a descriptor: not supported for a fetched procedure")
    an = argNodes[i]
    if \self~isVarRef(an, f) then self~refuse("ARGUMENTS", "argument" i "of" thing~loaded "is not a variable: how a constant or an expression is passed to a fetched procedure is not modelled")
    st = self~resolveRef(an, f)
    if \st~isA(.PlVar) | d~dims \== .nil | d~kids \== .nil then self~refuse("ARGUMENTS", "argument" i "of" thing~loaded": only single values are passed to a fetched procedure here")
    want = self~typeOf(d, f, .nil)
    if want~sig \== st~t~sig then self~refuse("ARGUMENTS", st~name "is" st~t~text "and parameter" pn "of" thing~loaded "is" want~text": a fetched procedure converts nothing, so the real program would read the wrong value")
  end
  r = self~invoke(entry, argNodes, f)
  if r == .nil then return .nil
  if r~kind == "RETURN" then do
    if r~val \== .nil then self~note("VALUE_DROPPED", thing~loaded "returns a value and is called by CALL: the value is dropped")
    return .nil
  end
  return r

/* a value as the host sees it: text */
::method hostText
  use arg val
  if val~t~kind == "PTR" then return (val~v~isA(.String))~?("NULL", "a pointer")
  t = val~t
  if t~kind == "FIXED" | t~kind == "FLOAT" then return self~plain(val~v)
  return self~toChar(val)

/* CALL of a program outside the source, through the host. The arguments go  */
/* as an array of text; what the host changes in it is stored back.           */
::method hostCall
  use arg name, argNodes, f
  if argNodes == .nil then argNodes = .array~new
  got = .array~new
  vals = .array~new
  do an over argNodes
    g = self~evArg(an, f)
    if g~isA(.PlVar) then vals~append(self~hostText(self~load(g)))
    else if g~isA(.PlVal) then vals~append(self~hostText(g))
    else self~refuse("AGGREGATE", "CALL" name": only single values can be passed to a program outside the source")
    got~append(g)
  end
  before = vals~copy
  ok = self~commander~callProgram(name, vals)
  self~cur = f
  /* the program of the host ended with an escape message that nobody       */
  /* monitored: a function check, ERROR with ONCODE 9000 (AS/400 manual     */
  /* p. D-10). The host answers the text ESCAPE and the message.            */
  if ok~isA(.String) then if ok~word(1) == "ESCAPE" then do
    self~raiseError(9000, "the program" name "ended with an escape message:" ok~subword(2))
    return .true
  end
  if ok \== .true then return .false
  i = 0
  do g over got
    i = i + 1
    if g~isA(.PlVar) then if vals[i] \== before[i] then do
      txt = vals[i]~string
      self~store(g, .PlVal~new(txt, .PlType~char(txt~length)))
    end
  end
  return .true

/* parse only: run nothing. outcome CHECKED, or REFUSE as run would give it  */
::method check
  expose dialect members
  use arg source
  self~dialectBack
  source = self~cardImage(source)
  signal on syntax name checkTrap
  prog = .PlParser~new(source, members, dialect)~program
  r = .directory~new
  r["outcome"] = "CHECKED"
  r["flavour"] = dialect~name
  r["files"] = .array~new
  r["externals"] = .array~new
  r["procedures"] = .array~new
  mainProc = .nil
  do pr over prog~procs
    r["procedures"]~append(pr~names[1])
    if pr~main = 1 & mainProc == .nil then mainProc = pr
  end
  if mainProc == .nil then mainProc = prog~procs[1]
  r["main"] = mainProc~names[1]
  r["parameters"] = mainProc~params
  if prog~pkg \== .nil then self~checkList(prog~pkg~body, r)
  else self~checkList(prog~procs, r)
  return r
checkTrap:
  co = condition("O")
  a = condition("A")
  r = .directory~new
  r["flavour"] = dialect~name
  if co~code == 98.900 then if a[1] == "PLREFUSE" then do
    r["outcome"] = "REFUSE"
    r["code"] = a[2]
    r["line"] = a[3]
    r["what"] = a[4]
    return r
  end
  say "PlEngine: internal error rc="co~rc "sigl="sigl "condition("condition("C")")" condition("D")
  r["outcome"] = "INTERNAL"
  r["code"] = "INTERNAL"
  r["line"] = 0
  r["what"] = "the interpreter itself failed: Rexx error" co~code co~message "at line" co~position
  return r

::method checkList
  expose dialect
  use arg list, r
  do s over list
    why = dialect~checkStatement(s)
    if why \== "" then self~refuseAt(s~line, "FLAVOUR", why)
    if s~prefix \== .nil then if s~prefix["CHECKS"] \== .nil | s~prefix["CHECKBARE"] \== .nil then self~checkPlace(s)
    k = s~kind
    select
      when k == "DCL" then self~checkDecls(s~decls, r)
      when k == "PROC" | k == "BEGIN" | k == "GROUP" | k == "LOOP" then self~checkList(s~body, r)
      when k == "IF" then do
        self~checkList(.array~of(s~thenS), r)
        if s~elseS \== .nil then self~checkList(.array~of(s~elseS), r)
      end
      when k == "SELECT" then do
        do w over s~whens
          self~checkList(.array~of(w~body), r)
        end
        if s~other \== .nil then self~checkList(.array~of(s~other), r)
      end
      when k == "ON" then if s~body \== .nil then self~checkList(.array~of(s~body), r)
      otherwise nop
    end
  end

::method checkDecls
  use arg decls, r
  do d over decls
    if d~pic \== .nil then do
      pic = .PlPic~new(d~pic)
      if pic~problem \== "" then self~refuseAt(d~line, "PICTURE", pic~problem)
    end
    if d~file == 1 & d~variable \== 1 then if \r["files"]~hasItem(d~name) then r["files"]~append(d~name)
    if d~isEntry == 1 & d~variable \== 1 then if \r["externals"]~hasItem(d~name) then r["externals"]~append(d~name)
    if d~kids \== .nil then self~checkDecls(d~kids, r)
  end

::method xRETURN
  use arg s, f
  val = .nil
  if s~rhs \== .nil then val = self~ev(s~rhs, f)
  /* an AREA of this block is gone with the block: its contents are copied now */
  if val~isA(.PlVar) | val~isA(.PlVal) then if val~t~kind == "AREA" then do
    if val~isA(.PlVar) then val = self~load(val)
    if val~v~isA(.PlAreaData) then val = .PlVal~new(self~convert(val, .PlType~area(val~v~size)), val~t)
  end
  return .PlJump~new("RETURN", , , val)

::method xGOTO
  use arg s, f
  thing = self~labelOf(s~target, f, "GOTO", "GO TO")
  return .PlJump~new("GOTO", thing~name, thing~frame, s~line)

/* the label that a reference means: a label constant, one of CASE(1), CASE(2), or the value of a LABEL variable */
::method labelOf
  use arg target, f, code, what
  name = target~parts[1]~name
  thing = self~lookupAny(f, name)
  args = target~parts[1]~args
  if args \== .nil then do
    if thing == .nil then do
      /* GO TO CASE(I): one of the labels CASE(1), CASE(2), ... */
      i = ""
      do a over args
        i = i","self~intOf(self~ev(a, f))
      end
      i = i~substr(2)
      thing = self~lookupAny(f, name"("i")")
      if thing == .nil then self~refuse(code, what name"("i"): there is no label" name"("i") here; the real program would go to wherever the table pointed")
      name = name"("i")"
    end
    else do
      thing = self~resolveRef(target, f)
      if thing~isA(.PlVar) then if thing~t~kind == "LABEL" then thing = self~load(thing)~v
    end
  end
  if thing \== .nil then if thing~isA(.PlVar) then if thing~t~kind == "LABEL" then thing = self~load(thing)~v
  /* GO TO F(I); the function gives the label (LR, GO TO statement) */
  if thing~isA(.PlEntry) then if thing~proc~returns \== .nil then do
    got = self~ev(target, f)
    if got~isA(.PlVal) then if got~t~kind == "LABEL" then thing = got~v
  end
  if thing == .nil then self~refuse(code, what name": there is no label of that name here")
  if \thing~isA(.PlLabel) then self~refuse(code, what name":" name "is not a label")
  return thing

::method xLEAVE
  use arg s, f
  return .PlJump~new("LEAVE", s~name)

::method xITERATE
  use arg s, f
  return .PlJump~new("ITERATE", s~name)

::method xSTOP
  expose ending
  use arg s, f
  if self~eventsOpen~items > 0 then self~eventsEnd
  self~raiseFinish
  ending = .directory~new
  ending~outcome = "RETURN"
  ending~ended = "STOP"
  raise syntax 98.900 array("PLEND")

::method xBEGIN
  use arg s, f
  nf = .PlFrame~new(s, f, f)
  r = self~runBlock(nf)
  self~cur = f
  return r

::method xDISPLAY
  expose displayed replies replyAt waitForInput
  use arg s, f
  if s~event \== .nil then return self~startEvent(s, f)
  text = self~toChar(self~scalar(self~ev(s~rhs, f)))
  if self~dialect~name == "f" then if text~length > 126 then self~noteAt(s~line, "NOT_IN_F", "DISPLAY of" text~length "characters: PL/I (F) takes messages of at most 126")
  if s~reply \== .nil then do
    if replyAt >= replies~items then do
      if waitForInput then do
        displayed~append(text)
        self~pause("WAIT:REPLY", s~line)
      end
      self~refuse("REPLY", "DISPLAY with REPLY asks the operator, and the host gave no answer for it (e~replies)")
    end
    replyAt = replyAt + 1
    ans = replies[replyAt]~string
    displayed~append(text)
    self~store(self~resolveRef(s~reply, f), .PlVal~new(ans, .PlType~char(ans~length)))
    return .nil
  end
  displayed~append(text)
  return .nil

/* ------------------------------------------------------------- REFER */
/* DCL 1 R BASED(P), 2 N FIXED BIN(15), 2 T(M REFER(N)) CHAR(2);          */
/* At ALLOCATE the bound is M, and N is given that value. Wherever the     */
/* storage is seen through bytes (a record that was read, a view), the     */
/* bound is what N holds there.                                            */
::method referExtent
  use arg member, fromExpr, none
  self~referSeen~append(.array~of(member, fromExpr))
  if self~referVals == .nil then return fromExpr
  v = self~referVals[member]
  if v == .nil then return none
  return v

/* the member of that name in a structure, .nil when there is none */
::method memberNamed
  use arg st, name
  if st~isA(.PlStruct) then do nm over st~names
    kid = st~kids[nm]
    if nm == name then return kid
    got = self~memberNamed(kid, name)
    if got \== .nil then return got
  end
  return .nil

/* storage for a view of d: where d has REFER, first the part before the   */
/* members of unknown size is made and filled from the bytes, the members  */
/* that hold the sizes are read, and then the whole is made                */
::method allocView
  use arg d, f, bytes, mask, off, asRecord, rec = .nil
  keep = d~initList
  d~initList = .nil
  self~referSeen = .array~new
  self~referVals = .directory~new
  view = self~alloc(d, f)
  if self~referSeen~items > 0 then do
    seen = self~referSeen
    if \self~layoutable(view) then self~refuse("OVERLAY", d~name "has REFER and a member whose bytes are not modelled")
    need = self~recordSize(view)
    if off + need > bytes~length then self~refuse("OVERLAY", d~name "needs at least" need "bytes and there are" bytes~length - off)
    self~fillFrom(view, bytes, mask, off + 1, off + 1, off + need, asRecord, rec)
    vals = .directory~new
    do pair over seen
      m = self~memberNamed(view, pair[1])
      if m == .nil then self~refuse("DECLARE", "REFER("pair[1]"):" d~name "has no member of that name")
      if \m~isA(.PlVar) then self~refuse("DECLARE", "REFER("pair[1]"): the member is not a single value")
      if m~v == .nil then self~refuse("UNINITIALIZED", pair[1] "holds a bound or a length of" d~name "(REFER) and has no value in this storage")
      vals[pair[1]] = self~intOf(self~load(m))
    end
    self~referVals = vals
    view = self~alloc(d, f)
  end
  self~referVals = .nil
  d~initList = keep
  return view

/* GENERIC: the first choice whose descriptors fit the arguments, in number and in kind. */
/* An argument that is a variable is looked at without being worked out; another is      */
/* worked out once here to see its type, and once more when the procedure is called.     */
/* GENERIC of PL/I (F): the attributes of the arguments are those of one member and of one only; */
/* lengths and bounds do not count (C28-8201, GENERIC attribute)                                 */
::method pickExact
  use arg d, argNodes, f
  what = .array~new
  do an over argNodes
    thing = .nil
    if an~kind == "REF" then if self~isVarRef(an, f) then thing = self~resolveRef(an, f)
    if thing == .nil then thing = self~ev(an, f)
    n = 0
    if thing~isA(.PlArray) then do
      n = thing~dims~items
      thing = thing~cells[1]
    end
    if thing~isA(.PlStruct) then what~append(n "STRUCTURE")
    else if thing~isA(.PlEntry) then what~append(n "ENTRY")
    else if thing~isA(.PlLabel) then what~append(n "LABEL")
    else if thing~isA(.PlFile) then what~append(n "FILE")
    else if thing~isA(.PlVar) | thing~isA(.PlVal) then what~append(n self~genericSig(thing~t))
    else what~append(n "?")
  end
  chosen = .nil
  do ch over d~generic
    if ch~exact~items \= what~items then iterate
    fits = .true
    do i = 1 to what~items while fits
      ds = ch~exact[i]
      if ds == .nil then fits = (what[i]~word(2) == "STRUCTURE")
      else do
        n = 0
        if ds~dims \== .nil then n = ds~dims~items
        fits = (what[i] == n self~genericSig(self~descType(ds, d~name, f)))
      end
    end
    if \fits then iterate
    if chosen \== .nil then self~refuse("GENERIC", d~name": the arguments fit" chosen~procName "and" ch~procName", and they must fit one member only (C28-8201, GENERIC attribute)")
    chosen = ch
  end
  if chosen == .nil then do
    say1 = ""
    do w over what
      say1 = say1"," (w~word(1) > 0)~?("an array of ", "") || w~subword(2)
    end
    self~refuse("GENERIC", d~name": no member has the attributes of the arguments exactly:" say1~substr(3)". Base, scale, mode and precision must be the same, as nothing is converted here (C28-8201, GENERIC attribute)")
  end
  thing = self~lookupAny(f, chosen~procName)
  if thing == .nil then self~refuse("UNKNOWN", "GENERIC" d~name "names" chosen~procName", and there is no procedure of that name")
  if \thing~isA(.PlEntry) then self~refuse("TYPE", "GENERIC" d~name "names" chosen~procName", which is not a procedure")
  return thing

/* what counts of a type for GENERIC */
::method genericSig
  use arg t
  if t~kind == "CHAR" | t~kind == "BIT" then return t~kind || (t~varying = 1)~?(" VARYING", "")
  if t~kind == "FIXED" | t~kind == "FLOAT" then return t~base t~kind"("t~p || (t~kind == "FIXED")~?(","t~q, "")")"
  if t~kind == "AREA" | t~kind == "OFFSET" then return t~kind
  return t~sig

::method pickGeneric
  use arg g, argNodes, f
  d = g~decl
  if argNodes == .nil then argNodes = .array~new
  if d~generic[1]~exact \== .nil then return self~pickExact(d, argNodes, f)
  types = .array~new
  do an over argNodes
    t = .nil
    if an~kind == "REF" then if an~parts~items = 1 & an~parts[1]~args == .nil & an~ptr == .nil then do
      thing = self~lookup(f, an~parts[1]~name)
      if thing \== .nil then if thing~isA(.PlVar) then t = thing~t
    end
    if t == .nil then do
      v = self~ev(an, f)
      if v~isA(.PlVal) then t = v~t
    end
    types~append(t)
  end
  chosen = .nil
  do ch over d~generic
    if chosen \== .nil then leave
    if ch~other == 1 then chosen = ch
    else if ch~descs~items = types~items then do
      fits = .true
      i = 0
      do ds over ch~descs
        i = i + 1
        t = types[i]
        do w over ds~makeArray(" ")
          select
            when w == "*" then nop
            when t == .nil then fits = .false
            when w == "FIXED" | w == "FLOAT" then if t~kind \== w then fits = .false
            when w == "BINARY" | w == "BIN" then if \((t~kind == "FIXED" | t~kind == "FLOAT") & t~base == "BIN") then fits = .false
            when w == "DECIMAL" | w == "DEC" then if \((t~kind == "FIXED" | t~kind == "FLOAT") & t~base == "DEC") then fits = .false
            when w == "CHARACTER" | w == "CHAR" then if t~kind \== "CHAR" then fits = .false
            when w == "BIT" then if t~kind \== "BIT" then fits = .false
            when w == "POINTER" | w == "PTR" then if t~kind \== "PTR" then fits = .false
            when w == "PICTURE" | w == "PIC" then if t~kind \== "PIC" then fits = .false
            when w == "VARYING" | w == "VAR" then if t~varying \= 1 | t~varKind \== "" then fits = .false
            when w == "VARYINGZ" | w == "VARZ" then if t~varKind \== "Z" then fits = .false
            when w == "VARYING4" | w == "VAR4" then if t~varKind \== "4" then fits = .false
            when w == "LABEL" | w == "ENTRY" | w == "FILE" then if t~kind \== w then fits = .false
            otherwise self~refuseAt(d~line, "DECLARE", "GENERIC" d~name": the descriptor word" w "is not one this interpreter weighs (FIXED, FLOAT, BINARY, DECIMAL, CHARACTER, BIT, VARYING, POINTER, PICTURE, LABEL, ENTRY, FILE and * are)")
          end
        end
      end
      if fits then chosen = ch
    end
  end
  if chosen == .nil then self~refuse("GENERIC", d~name": none of its" d~generic~items "choices fits these" types~items "arguments")
  thing = self~lookupAny(f, chosen~procName)
  if thing == .nil then self~refuse("UNKNOWN", "GENERIC" d~name "names" chosen~procName", and there is no procedure of that name")
  if \thing~isA(.PlEntry) then self~refuse("TYPE", "GENERIC" d~name "names" chosen~procName", which is not a procedure")
  return thing

/* Stream input as the program meets it. On the mainframe a line of SYSIN is  */
/* a record of fixed length, a card of 80 columns, and GET EDIT with A(80)    */
/* reads one line. In a text file the lines end where they end, and the same  */
/* statement would run on into the next line. So each line is filled up with  */
/* blanks to the record length, where there is one.                           */
::method inputImage
  use arg text
  n = self~lrecl
  if n == .nil then n = self~dialect~inputRecordLength
  if n = 0 | text == .nil then return text
  if \text~isA(.String) then return text
  if text == "" then return text
  out = .mutableBuffer~new
  first = .true
  do line over text~makeArray("0A"x)
    if \first then out~append("0A"x)
    first = .false
    line = line~strip("T", "0D"x)
    if line~length < n then line = line~left(n)
    out~append(line)
  end
  return out~string

::method xDELAY
  use arg s, f
  ms = self~intOf(self~ev(s~expr, f))
  self~note("DELAY", "DELAY("ms") is passed over: the interpreter does not wait")
  return .nil

::method xALLOCATE
  expose allocs
  use arg s, f
  do it over s~refs
    name = it~ref~parts[1]~name
    thing = self~lookup(f, name)
    if thing == .nil then self~refuse("ALLOCATE", name "is not declared")
    /* no storage, when the caller has asked for that: the STORAGE condition. */
    /* When its ON-unit comes back the ALLOCATE is tried again, as the        */
    /* compilers after PL/I (F) do; with no ON-unit ERROR is raised.          */
    do while self~failAllocate = 0
      self~failAllocate = -1
      self~raiseCond("STORAGE", 450, "ALLOCATE" name "found no storage (the caller of the interpreter made it fail)")
      self~note("ALLOCATE_AGAIN", "the ON STORAGE unit came back: ALLOCATE" name "is tried again")
    end
    if self~failAllocate > 0 then self~failAllocate = self~failAllocate - 1
    if thing~isA(.PlCtl) then do
      if it~setRef \== .nil then self~refuse("ALLOCATE", name "is CONTROLLED and is allocated with SET: that is for BASED variables. Its storage is reached by its name")
      d = thing~decl
      if it~over \== .nil then d = self~allocateAs(thing, it~over, f)
      /* names in the DECLARE are those of its block */
      g = f
      do while g~parent \== .nil
        if g~vars[thing~decl~name] == thing then leave
        g = g~parent
      end
      thing~stack~append(self~alloc(d, g))
      if d~initCall \== .nil then self~step(d~initCall, g)
      iterate
    end
    if \thing~isA(.PlBased) then self~refuse("ALLOCATE", name "is neither BASED nor CONTROLLED")
    d = thing~decl
    if it~over \== .nil then self~refuse("ALLOCATE", name "is BASED: bounds, lengths and INITIAL in ALLOCATE are for CONTROLLED variables")
    self~referSeen = .array~new
    st = self~alloc(d, thing~frame)
    /* REFER: the members that hold the bounds and lengths get them now */
    held = .array~new
    do pair over self~referSeen
      m = self~memberNamed(st, pair[1])
      if m == .nil then self~refuse("DECLARE", "REFER("pair[1]"):" name "has no member of that name")
      self~store(m, .PlVal~new(pair[2], .PlType~fixed("BIN", 31, 0)))
      held~append(.array~of(m, pair[1], pair[2]))
    end
    if held~items > 0 then self~referHeld[st] = held
    st~origin = d
    pn = it~setRef
    pf = f
    if pn == .nil then do
      pn = d~basedRef
      pf = thing~frame
    end
    if pn == .nil then self~refuse("ALLOCATE", name "is BASED with no pointer named; write ALLOCATE" name "SET(pointer)")
    if \self~placeInArea(st, name, it~inRef, f, pn, pf) then iterate
    allocs~append(st)
    self~store(self~resolveRef(pn, pf), .PlVal~new(st, .PlType~other("PTR")))
    if d~initCall \== .nil then self~step(d~initCall, thing~frame)
  end
  return .nil

/* ALLOCATE X(N) CHARACTER(L) INITIAL(...): the DECLARE of X with what is written here in its place. */
/* An asterisk takes the extent of the current generation (LR, ALLOCATE for controlled variables).   */
::method allocateAs
  use arg thing, over, f
  now = .nil
  if thing~stack~items > 0 then now = thing~stack~lastItem
  if over~kids \== .nil then if thing~decl~like \== .nil then self~applyLike(thing~decl, f)
  return self~extentsAs(thing~decl, over, now, f)

/* a declaration, or a member of one, with what ALLOCATE writes for it */
::method extentsAs
  use arg was, over, now, f
  d = was~copy
  if over~kids \== .nil then do
    if d~kids == .nil then self~refuse("ALLOCATE", d~name "has no members in its DECLARE")
    kids = .array~new
    i = 0
    do k over d~kids
      i = i + 1
      part = .nil
      do o over over~kids
        if o~name == k~name then part = o
      end
      if part == .nil then self~refuse("ALLOCATE", "the member" k~name "of" d~name "is left out: with level numbers the whole structure is written")
      under = .nil
      if now \== .nil then do
        under = self~oneOf(now)
        if under~isA(.PlStruct) then under = under~kids[k~name]
      end
      kids~append(self~extentsAs(k, part, under, f))
    end
    if over~kids~items \= d~kids~items then self~refuse("ALLOCATE", d~name "has" d~kids~items "members and" over~kids~items "are written")
    d~kids = kids
  end
  none = "takes an asterisk in ALLOCATE and has no generation to take the extent from"
  do key over over~allIndexes
    if "NAME LINE LEVEL DIMS LENE LENSTAR INITLIST STR WORDS KIDS"~wordPos(key~upper) = 0 then if over[key] \== .nil then,
      self~refuse("ALLOCATE", d~name": only bounds, the length of a string and INITIAL can be written in ALLOCATE; this is" key)
  end
  if over~dims \== .nil then do
    if d~dims == .nil then self~refuse("ALLOCATE", d~name "is not declared as an array")
    if over~dims~items \= d~dims~items then self~refuse("ALLOCATE", d~name "is declared with" d~dims~items "dimensions")
    dims = .array~new
    i = 0
    do b over over~dims
      i = i + 1
      x = .directory~new
      if b~star == 1 then do
        if now == .nil then self~refuse("ALLOCATE", d~name none)
        x~lo = self~numberNode(now~dims[i][1])
        x~hi = self~numberNode(now~dims[i][2])
      end
      else do
        lo = 1
        if b~lo \== .nil then lo = self~intOf(self~ev(b~lo, f))
        x~lo = self~numberNode(lo)
        x~hi = self~numberNode(self~intOf(self~ev(b~hi, f)))
        self~constantExtent(d~name, was~dims[i]~hi, x~hi, "bound")
      end
      dims~append(x)
    end
    d~dims = dims
  end
  if over~str \== .nil then do
    if d~str \== over~str then self~refuse("ALLOCATE", d~name "is not declared" over~str)
    if over~lenStar == 1 then do
      if now == .nil then self~refuse("ALLOCATE", d~name none)
      if now~isA(.PlArray) then now = now~cells[1]
      d~lenE = self~numberNode(now~t~len)
    end
    else do
      d~lenE = self~numberNode(self~intOf(self~ev(over~lenE, f)))
      self~constantExtent(d~name, was~lenE, d~lenE, "length")
    end
    d~remove("LENSTAR")
  end
  if over~initList \== .nil then d~initList = over~initList
  return d

/* DECLARE A(5) CONTROLLED; ALLOCATE A(9); */
::method constantExtent
  use arg name, declared, now, word
  if declared == .nil | self~dialect~lax("CTL") then return
  if declared~kind \== "NUM" then return
  was = self~intOf(self~ev(declared, .nil))
  if was \= now~pv~v then self~note("CONSTANT_EXTENT", name "is declared with the constant" word was "and allocated with" now~pv~v". The compiler does not take it by default, which is RULES(NOLAXCTL): write * in the DECLARE")

::method numberNode
  use arg n
  x = .directory~new
  x~kind = "NUM"
  x~val = n
  x~pv = .PlVal~new(n, .PlType~fixed("BIN", 31, 0))
  return x

::method heapTaken
  expose allocs
  use arg st
  allocs~append(st)

::method xFREE
  use arg s, f
  i = 0
  do ref over s~refs
    i = i + 1
    thing = .nil
    if ref~handle == 1 then do
      ref = self~handled(ref, f)
      thing = ref~thing
      if ref~parts~items > 1 then self~refuse("FREE", "FREE takes the whole structure: write FREE H =>" ref~parts[1]~name)
    end
    name = ref~parts[1]~name
    if thing == .nil then thing = self~lookup(f, name)
    if thing == .nil then self~refuse("FREE", name "is not declared")
    if thing~isA(.PlCtl) then do
      if ref~ptr \== .nil then self~refuse("FREE", name "is CONTROLLED and has a pointer before it: FREE takes its newest generation, whatever the pointer says")
      if thing~stack~items = 0 then self~refuse("FREE", name "is CONTROLLED and has no allocation to free")
      thing~stack~delete(thing~stack~items)
      iterate
    end
    if \thing~isA(.PlBased) then self~refuse("FREE", name "is neither BASED nor CONTROLLED")
    st = self~rootStorage(thing, ref~ptr, f)
    if st~origin == .nil then self~refuse("FREE", name "lies in storage that was not made by ALLOCATE")
    if s~inRefs[i] \== .nil then do
      if st~areaData \== self~areaNamed(s~inRefs[i], f) then self~refuse("FREE", name "does not lie in the area that IN names")
    end
    /* REFER: the size that is given back is worked out from the members again */
    held = self~referHeld[st]
    if held \== .nil then do
      do h over held
        now = "nothing"
        if h[1]~v \== .nil then now = self~load(h[1])~v
        if now \= h[3] then self~refuse("UNDEFINED", "FREE" name":" h[2]", which REFER names, was" h[3] "at ALLOCATE and is" now "now: more or less storage than was taken would be given back. It is an error to free it then (LR, REFER option)")
      end
      self~referHeld~remove(st)
    end
    if st~areaData \== .nil then st~areaData~give(st~areaOff)
    self~markFreed(st)
  end
  return .nil

/* ------------------------------------------------------------- areas */
::method offsetTarget
  use arg pv, what
  if pv~v == "NULL" then return "NULL"
  area = self~areaOfType(pv~t)
  if area == .nil then self~refuse("TYPE", what "is reached through an OFFSET with no area: use POINTER(offset, area)")
  if \area~blocks~hasIndex(pv~v) then self~refuse("USE_AFTER_FREE", what "is reached through an offset at which the area holds nothing: it was freed, or the area emptied")
  return area~blocks[pv~v]

::method areaNamed
  use arg ref, f
  if ref~kind \== "REF" then self~refuse("ARGUMENTS", "an AREA variable is needed here, not an expression")
  st = self~resolveRef(ref, f)
  if \st~isA(.PlVar) then self~refuse("TYPE", "what stands in IN or OFFSET is not an AREA")
  if st~t~kind \== "AREA" then self~refuse("TYPE", st~name "is not an AREA")
  return self~load(st)~v

/* the area that an offset of this type refers to, or .nil */
::method areaOfType
  use arg t
  if t~areaData \== .nil then return t~areaData
  if t~areaRef == .nil then return .nil
  return self~areaNamed(t~areaRef, t~areaFrame)

/* ALLOCATE ... IN(area), or through an offset that has its area. .false: the */
/* AREA condition was raised and nothing is allocated.                       */
::method placeInArea
  expose addressTaken
  use arg st, name, inRef, f, pn, pf
  tries = 0
  do forever
    area = .nil
    if inRef \== .nil then area = self~areaNamed(inRef, f)
    else do
      target = self~resolveRef(pn, pf)
      if target~isA(.PlVar) then if target~t~kind == "OFFSET" then do
        area = self~areaOfType(target~t)
        if area == .nil then self~refuse("ALLOCATE", target~name "is an OFFSET with no area: write ALLOCATE" name "IN(area)")
      end
    end
    if area == .nil then return .true
    if \self~layoutable(st) then self~refuse("ALLOCATE", name "in an AREA: only CHARACTER, PICTURE, FIXED, FLOAT, COMPLEX, POINTER, OFFSET and BIT of fixed length have their size modelled")
    n = (self~sizeOf(st) + 7) % 8 * 8
    before = area~top area~blocks~items
    off = area~take(n, st)
    if off = -1 then self~refuse("UNSUPPORTED", "ALLOCATE" name": it does not fit at the end of the area and the freed places are of other sizes. Whether it fits then depends on the chain of free storage, which is not modelled")
    if off > 0 then do
      st~areaData = area
      st~areaOff = off
      addressTaken = .true
      return .true
    end
    unit = self~findUnit(f, "AREA")
    nullUnit = .false
    if unit \== .nil then if \unit~isA(.String) then nullUnit = (unit~body~kind == "NULL")
    extra = .directory~new
    if inRef \== .nil then extra~onarea = self~areaText(inRef)
    else extra~onarea = self~areaText(target~t~areaRef)
    self~raiseCond("AREA", 360, "ALLOCATE" name "needs" n "bytes and the area has" (area~size - area~top) "left", extra)
    if nullUnit then return .false
    tries = tries + 1
    if tries >= 20 then self~refuse("LOOP", "ALLOCATE" name": the ON AREA unit came back" tries "times and there is still no room; the real program would go on for ever")
  end

/* the name for ONAREA; a reference of several parts gives the null string */
::method areaText
  use arg ref
  if ref == .nil then return ""
  if ref~parts~items \= 1 | ref~ptr \== .nil then return ""
  return ref~parts[1]~name

::method emptyArea
  use arg area
  old = area~blocks~allItems
  area~reset
  do st over old
    self~markFreed(st)
  end

::method cloneStorage
  use arg st
  if st~isA(.PlArray) then do
    cells = .array~new(st~cells~items)
    i = 0
    do c over st~cells
      i = i + 1
      cells[i] = self~cloneStorage(c)
    end
    c = .PlArray~new(st~name, st~dims, cells)
  end
  else if st~isA(.PlStruct) then do
    if st~isUnion then self~refuse("UNSUPPORTED", "assignment of an AREA that holds a UNION is not modelled")
    c = .PlStruct~new(st~name)
    if st~structType \== .nil then c~structType = st~structType
    do k over st~names
      c~add(k, self~cloneStorage(st~kids[k]))
    end
  end
  else do
    if st~bitRun \== .nil | st~overlay \== .nil then self~refuse("UNSUPPORTED", "assignment of an AREA that holds BIT members or overlaid storage is not modelled")
    c = .PlVar~new(st~t, st~name)
    c~v = st~v
    c~bad = st~bad
    c~pad = st~pad
    c~padBits = st~padBits
    c~bitBox = st~bitBox
  end
  c~origin = st~origin
  return c

/* area = area, and area = EMPTY() (LR, Area assignment) */
::method assignArea
  use arg st, val
  if val~isA(.PlVar) then val = self~load(val)
  if \val~isA(.PlVal) then self~refuse("TYPE", "only an AREA or EMPTY() can be assigned to the AREA" st~name)
  if st~freed = 1 then self~refuse("USE_AFTER_FREE", st~name "lies in storage that has been freed")
  to = st~v
  if val~v == "EMPTY" then do
    self~emptyArea(to)
    return
  end
  if \val~v~isA(.PlAreaData) then self~refuse("TYPE", "only an AREA or EMPTY() can be assigned to the AREA" st~name)
  from = val~v
  if from == to then return
  if from~top > to~size then do
    extra = .directory~new
    extra~onarea = self~areaTarget
    self~raiseCond("AREA", 361, "assignment to" st~name": the source holds" from~top "bytes and the area takes" to~size, extra)
    return
  end
  self~emptyArea(to)
  do off over from~blocks~allIndexes
    c = self~cloneStorage(from~blocks[off])
    self~setHome(c)
    c~areaData = to
    c~areaOff = off
    to~blocks[off] = c
    to~lengths[off] = from~lengths[off]
  end
  do g over from~gaps~allIndexes
    to~gaps[g] = from~gaps[g]
  end
  to~top = from~top

::method markFreed
  use arg st
  st~freed = 1
  if st~isA(.PlVar) then if st~v~isA(.PlAreaData) then self~emptyArea(st~v)
  if st~isA(.PlArray) then do c over st~cells
    self~markFreed(c)
  end
  else if st~isA(.PlStruct) then do
    if st~isUnion then st~cell~freed = 1
    do n over st~names
      self~markFreed(st~kids[n])
    end
  end

/* --------------------------------------------------------- conditions */
::method condKey
  use arg c, f
  if c~arg == "" then return c~name
  if c~name == "CHECK" then return c~key
  if c~name == "CONDITION" then return c~key
  thing = self~lookupAny(f, c~arg)
  if thing \== .nil then do
    if thing~isA(.PlVar) then thing = self~load(thing)~v
    if thing~isA(.PlFile) then return c~name":"thing~name
  end
  return c~key

::method xON
  use arg s, f
  /* ON-units belong to the block activation: f is that frame */
  if self~dialect~name == "f" then self~onUnitInF(s)
  do c over self~checkSpread(s~conds, f)
    key = self~condKey(c, f)
    if c~name == "CONDITION" then do
      thing = self~lookup(f, c~arg)
      if thing~isA(.PlVar) | thing~isA(.PlArray) | thing~isA(.PlStruct) then self~refuse("TYPE", "CONDITION("c~arg"):" c~arg "is a variable, not a condition")
    end
    if s~system = 1 then f~onUnits[key] = "SYSTEM"
    else do
      u = .directory~new
      u~node = s
      u~frame = f
      u~body = s~body
      u~snap = s~snap
      u~active = 0
      f~onUnits[key] = u
    end
  end
  return .nil

/* the ON-units that PL/I (F) takes: one simple statement or a BEGIN block, without a label (C28-8201-1 p. 148) */
::method onUnitInF
  use arg s
  b = s~body
  if b == .nil then return
  what = b~kind
  if what == "GROUP" | what == "LOOP" then what = "DO"
  if "IF DO ON RETURN FORMAT DCL SELECT"~wordPos(what) > 0 then self~noteAt(s~line, "NOT_IN_F", "an ON-unit is one simple statement or a BEGIN block in PL/I (F), and not" what)
  if b~labels \== .nil then if b~labels~items > 0 then self~noteAt(s~line, "NOT_IN_F", "an ON-unit has no label in PL/I (F):" b~labels[1])

::method xREVERT
  use arg s, f
  do c over self~checkSpread(s~conds, f)
    f~onUnits~remove(self~condKey(c, f))
  end
  return .nil

::method condCode
  use arg name
  codes = "ZERODIVIDE 320 FIXEDOVERFLOW 310 OVERFLOW 300 UNDERFLOW 330 SIZE 340 STRINGRANGE 350 STRINGSIZE 150",
          "SUBSCRIPTRANGE 520 CONVERSION 600 ENDFILE 70 ENDPAGE 90 ERROR 9 FINISH 4 CONDITION 500 UNDEFINEDFILE 80",
          "KEY 50 RECORD 20 TRANSMIT 40 NAME 10 ATTENTION 400 AREA 360 STORAGE 450 INVALIDOP 290 ASSERTION 430"
  w = codes~wordPos(name)
  if w = 0 then return 0
  return codes~word(w + 1)

::method xRESIGNAL
  if self~condInfo == .nil then self~refuse("ON_UNIT", "RESIGNAL is valid only in an ON-unit or in what it calls")
  return .PlJump~new("RESIGNAL", "", .nil, .nil)

::method xFLUSH
  use arg s, f
  /* output is held as it is written, so there is nothing to force out; only */
  /* the file is looked at                                                  */
  if s~ref == .nil then return .nil
  fl = self~getFile(s~ref, f)
  if fl~name == "SYSPRINT" then return .nil
  if fl~isOpen \= 1 then self~refuse("FILE", "FLUSH of file" fl~name", which is not open: the manual gives FLUSH an open output file only")
  if fl~mode == "INPUT" then self~refuse("FILE", "FLUSH of file" fl~name", which is open for INPUT")
  return .nil

::method xREINIT
  use arg s, f
  if s~ref~parts~items \= 1 | s~ref~ptr \== .nil then self~refuse("UNSUPPORTED", "REINIT is modelled for a whole variable named at level 1 only")
  if s~ref~parts[1]~args \== .nil then self~refuse("REINIT", "the reference of REINIT has no subscripts")
  name = s~ref~parts[1]~name
  g = f
  d = .nil
  do while g \== .nil
    if g~block~declMap \== .nil then d = g~block~declMap[name]
    if d \== .nil then do
      if g~block~kind == "PROC" then if g~block~params~hasItem(name) then self~refuse("REINIT", name "is a parameter; REINIT takes AUTOMATIC, STATIC, CONTROLLED or BASED")
      leave
    end
    g = g~parent
  end
  if d == .nil then self~refuse("UNSUPPORTED", "REINIT" name": no declaration of a level-1 variable of that name is found")
  thing = self~lookup(f, name)
  if thing~isA(.PlCtl) then do
    if thing~stack~items = 0 then self~refuse("CONTROLLED", name "is CONTROLLED and has not been allocated")
    thing = thing~stack[thing~stack~items]
  end
  if \(thing~isA(.PlVar) | thing~isA(.PlArray) | thing~isA(.PlStruct)) then,
    self~refuse("UNSUPPORTED", "REINIT of" name": BASED and DEFINED variables are not modelled here")
  if self~reinit(d, thing, f) = 0 then self~note("REINIT_NOTHING", "REINIT" name": nothing in it has an INITIAL attribute, so nothing changes")
  return .nil

/* give again the INITIAL values of d to thing; the number of lists applied */
::method reinit
  use arg d, thing, f
  if d~kids == .nil then do
    if d~initList == .nil then return 0
    if thing~isA(.PlArray) then self~initArray(thing, d~initList, f)
    else self~initScalar(thing, d~initList, f)
    return 1
  end
  if thing~isA(.PlArray) then do
    n = self~initCount(d)
    if n > 0 then self~spreadInit(d, thing~cells, f)
    return n
  end
  n = 0
  i = 0
  do k over d~kids
    kn = k~name
    if kn == "*" then do
      i = i + 1
      kn = "*"i
    end
    n = n + self~reinit(k, thing~kids[kn], f)
  end
  return n

::method initCount
  use arg d
  if d~kids == .nil then return (d~initList \== .nil)
  n = 0
  do k over d~kids
    n = n + self~initCount(k)
  end
  return n

::method xUNLOCK
  use arg s, f
  if s~file == .nil then self~refuse("FILE", "UNLOCK needs FILE(name)")
  self~getFile(s~file, f)
  if s~keyE \== .nil then self~ev(s~keyE, f)
  return .nil

::method xASSERT
  use arg s, f
  holds = .true
  extra = .directory~new
  select
    when s~test == "UNREACHABLE" then do
      holds = .false
      code = 433
      what = "the statement ASSERT UNREACHABLE is reached"
    end
    when s~test == "COMPARE" then do
      a = self~scalar(self~ev(s~lhs, f))
      b = self~scalar(self~ev(s~rhs, f))
      holds = self~compare("= ^= < <= > >="~word("EQ NE LT LE GT GE"~wordPos(s~op)), a, b)
      code = 435
      if \holds then do
        extra["ONACTUAL"] = self~toChar(a)
        extra["ONEXPECTED"] = self~toChar(b)
        extra["ONOPERATOR"] = s~op
        what = "ASSERT COMPARE: '"extra["ONACTUAL"]"'" s~op "'"extra["ONEXPECTED"]"' does not hold"
      end
    end
    otherwise do
      bits = self~toBit(self~scalar(self~ev(s~lhs, f)))
      holds = (bits~pos("1") > 0)
      if s~test == "FALSE" then holds = \holds
      code = 431
      what = "ASSERT" s~test "fails"
    end
  end
  if holds then return .nil
  if s~text \== .nil then do
    extra["ONTEXT"] = self~toChar(self~scalar(self~ev(s~text, f)))
    what = what":" extra["ONTEXT"]
    code = code + 1
  end
  self~raiseCond("ASSERTION", code, what, extra)
  return .nil

::method xSIGNAL
  use arg s, f
  name = s~cond~name
  if name == "CHECK" then if s~cond~names \== .nil then if self~dialect~name == "f" then do
    self~signalCheck(s~cond, f)
    return .nil
  end
  key = self~condKey(s~cond, f)
  if self~condCode(name) = 0 then self~refuse("CONDITION", "SIGNAL" name":" name "is not a condition that this interpreter knows")
  /* LR, SIGNAL statement: of a condition that is disabled it is a null statement */
  if "SIZE SUBSCRIPTRANGE STRINGRANGE STRINGSIZE CONVERSION FIXEDOVERFLOW OVERFLOW UNDERFLOW ZERODIVIDE INVALIDOP"~wordPos(name) > 0 then if \self~isEnabled(name) then do
    self~note("SIGNAL_DISABLED", "SIGNAL" name "does nothing here:" name "is disabled at this statement; write ("name"): before it")
    return .nil
  end
  extra = .directory~new
  extra~signalled = 1
  code = self~condCode(name)
  if name == "AREA" then code = 362
  if s~cond~arg \== "" then extra~onfile = s~cond~arg
  self~raiseCond(key, code, "SIGNAL" key, extra)
  return .nil

/* raise a condition. It comes back only when the program is to go on at    */
/* the point of the raise; then the result is the information of the        */
/* condition (ONSOURCE may have been given a new value).                     */
::method raiseCond
  expose cur condStack pending stopConds steps armAfter
  use arg key, oncode, what, extra = .nil
  if self~eventNow \== .nil then if self~eventKeeps(key, oncode, what, extra) then return .directory~new
  f = cur
  inAssign = (self~poisonAt == steps)
  parse var key base ":" .
  if base \== "FINISH" & steps > armAfter then if stopConds~hasIndex(key) | stopConds~hasIndex(base) | stopConds~hasIndex("*") then,
    self~pause("CONDITION:"key "("what")", f~line, .false)
  info = .directory~new
  if extra \== .nil then do k over extra~allIndexes
    info[k] = extra[k]
  end
  if info~signalled \== 1 & info~cause == .nil then oncode = self~dialect~detectedCode(base, oncode)
  info~name = key
  info~oncode = oncode
  info~what = what
  if info~line == .nil then info~line = f~line
  if info~onloc == .nil then info~onloc = f~procName
  if info~cause == .nil then info~cause = key
  unit = self~findUnit(f, key)
  /* a unit that ends with RESIGNAL stays active, so that the search passes it by */
  passed = .array~new
  do while unit \== .nil
    if unit~isA(.String) then leave
    if unit~snap = 1 then self~note("SNAP", key "raised in" f~procName "("what")")
    of = .PlFrame~new(unit~node, unit~frame, f)
    of~isOnUnit = 1
    /* procName stays that of the procedure the condition came from: ONLOC for a condition raised in */
    /* the unit gives that one. Witnessed on PL/I (F), PLW11, REQ-00018421                            */
    of~enabled = unit~frame~enabled
    if unit~frame~blockEnabled \== .nil then of~enabled = unit~frame~blockEnabled
    of~line = unit~node~line
    /* The unit stays established while it runs: the same condition raised in  */
    /* it enters it again (LR, ERROR condition: "to prevent a loop ...").      */
    if condStack~items >= 60 then,
      self~refuse("ON_UNIT_LOOP", key "is raised again and again inside the ON-units that handle it, 60 deep: the real program loops until its storage is used up. Begin the ON-unit with ON" base "SYSTEM")
    condStack~append(info)
    at = self~elemAt
    count = self~elemCount
    dims = self~elemDims
    self~elemAt = 0
    r = self~step(unit~body, of)
    self~elemAt = at
    self~elemCount = count
    self~elemDims = dims
    condStack~delete(condStack~items)
    cur = f
    if r \== .nil then if r~kind == "RESIGNAL" then do
      unit~active = 1
      passed~append(unit)
      unit = self~findUnit(f, key)
      iterate
    end
    do u over passed
      u~active = 0
    end
    if r \== .nil then do
      if r~kind \== "GOTO" then self~refuse("ON_UNIT", "a" r~kind "statement tries to leave an ON-unit; only GO TO can")
      pending = r
      raise syntax 98.900 array("PLJUMP")
    end
    select
      when "ENDFILE ENDPAGE STRINGSIZE STRINGRANGE UNDERFLOW CONDITION FINISH NAME ATTENTION ASSERTION KEY RECORD STORAGE AREA UNDEFINEDFILE CHECK"~wordPos(base) > 0 then return info
      when base == "CONVERSION" then do
        if info~fixed == 1 then return info
        if info~signalled == 1 then return info
        info~what = what"; the ON-unit came back without giving ONSOURCE or ONCHAR a new value"
        self~raiseErrorFrom(info)
      end
      when base == "ERROR" then self~terminate(info)
      otherwise
        if info~signalled == 1 then return info
        cur~line = info~line
        /* Enterprise PL/I: the normal return raises ERROR; the older compilers went on with an undefined value */
        if self~dialect~faultReturnRaises & "ZERODIVIDE OVERFLOW INVALIDOP SUBSCRIPTRANGE"~wordPos(base) > 0 then do
          info~what = what"; the ON" base "unit came back, which raises ERROR"
          self~raiseErrorFrom(info)
        end
        if inAssign then do
          self~poison = what"; the ON" base "unit then came back to the point of the fault"
          raise syntax 98.900 array("PLPOISON")
        end
        self~refuse("UNDEFINED", what"; the ON" base "unit then came back to the point of the fault. There is no result there to go on with: the compilers of IBM go on with an undefined value, others raise ERROR. End the ON-unit with GO TO")
    end
  end
  do u over passed
    u~active = 0
  end
  select
    when base == "ENDPAGE" | base == "FINISH" then return info
    when base == "CHECK" then do
      self~checkShow(key~substr(7), f)
      return info
    end
    when "STRINGSIZE STRINGRANGE UNDERFLOW NAME ATTENTION CONDITION"~wordPos(base) > 0 then do
      self~note("CONDITION_NO_UNIT", key "is raised and no ON-unit is there for it: a message is printed and the program goes on")
      return info
    end
    when base == "ERROR" then self~terminate(info)
    otherwise self~raiseErrorFrom(info)
  end

/* block by block outwards: in each one the unit for the condition, and after */
/* it the unit for ANYCONDITION (LR, ANYCONDITION condition)                    */
::method findUnit
  use arg f, key
  g = f
  do while g \== .nil
    do k over .array~of(key, "ANYCONDITION")
      u = g~onUnits[k]
      if u == .nil then iterate
      if u~isA(.String) then return u
      if u~active \= 1 then return u
    end
    g = g~caller
  end
  return .nil

::method raiseErrorFrom
  use arg info
  self~raiseCond("ERROR", info~oncode, info~what, info)

::method raiseError
  use arg oncode, what
  self~raiseCond("ERROR", oncode, what)

::method raiseFinish
  expose finishing
  if finishing then return
  finishing = .true
  self~raiseCond("FINISH", 4, "the program ends")

/* the run ends here, as d says */
::method endHere
  expose ending
  use arg d
  ending = d
  raise syntax 98.900 array("PLEND")

::method terminate
  expose ending
  use arg info
  self~raiseFinish
  ending = .directory~new
  ending~outcome = "CONDITION"
  ending~name = info~cause
  ending~oncode = info~oncode
  ending~line = info~line
  ending~what = info~what
  raise syntax 98.900 array("PLEND")

::method condInfo
  expose condStack
  if condStack~items = 0 then return .nil
  return condStack[condStack~items]

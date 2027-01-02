#!/usr/bin/env rexx
/* pl1.rex - run a PL/I program in the Rexxmas PL/I interpreter.              */
/* Architecture: Tom Dyer. Code: Claude (Fable 5.2).                          */
/*                                                                            */
/*   rexx bin/pl1.rex FILE.pli [options]                                      */
/*     --zos | --f | --as400  flavour: Enterprise PL/I on z/OS, PL/I (F), or  */
/*                            AS/400 PL/I of 1988                             */
/*     --dec31 (--dec15)      LIMITS(FIXEDDEC(31)) or (15) for (15,31)        */
/*     --bin63 (--bin31)      LIMITS(FIXEDBIN(63)) or 31 only for (31,63)     */
/*                            (after --zos; both are LIMITS of the compiler)  */
/*     --input FILE           the text of SYSIN                               */
/*     --dd NAME=FILE         a dataset for the file NAME (lines are records) */
/*     --key NAME=START,LEN   where the key lies in the records of file NAME  */
/*           AS/400: behind it, if there are several, the length of each field */
/*     --regional NAME=KEYLEN,RECORDS,TRACKS[,LIMCT]   the disk of a file with */
/*                            REGIONAL(2) or (3): records on one track        */
/*     --include NAME=FILE    a member for %INCLUDE NAME                      */
/*     --includelib FOLDER    a folder of members: NAME, NAME.inc, NAME.cpy,  */
/*                            NAME.pli, NAME.bms (a map set of CICS); .inc,  */
/*                            .cpy and .bms beside FILE are found             */
/*                            without it                                      */
/*     --trace                print every statement as it runs                */
/*     --coverage             list the lines that never ran                   */
/*     --watch NAME           show each change of the variable NAME           */
/*     --inject LINE=STMT     run the PL/I statement STMT before line LINE    */
/*     --break LINE           pause before the statement on LINE              */
/*     --pause N              pause when N statements are done                */
/*     --wait                 an empty SYSIN pauses the program               */
/*     --ebcdic               CHARACTER and PICTURE in records are EBCDIC     */
/*                            (give it after --zos or --f)                    */
/*     --respect-date         RESPECT(DATE): the attribute DATE is honoured   */
/*                            (after --zos); *PROCESS WINDOW(n) is read too  */
/*     --char48               the source is in the 48-character set: GT for >, */
/*                            ,. for ; and so on (give it after --zos or --f) */
/*     --options TEXT         compiler options, as a *PROCESS line has them:   */
/*                            BIFPREC DECIMAL LIMITS RESPECT USAGE WINDOW      */
/*                            (give it after --zos)                           */
/*     --parm TEXT            PARM for the main procedure (after --zos or --f) */
/*     --clock now            what DATE and TIME give, or YYYYMMDDHHMMSS;     */
/*                            without it each run has 1 January 2000, 00:00   */
/*     --reply TEXT           the operator's answer to DISPLAY with REPLY;    */
/*                            once for each                                   */
/*     --margins L,R          the source is card images: text in columns L to */
/*                            R (2,72 is usual), sequence numbers ignored     */
/*     --fetch NAME=FILE      the source that FETCH NAME may load              */
/*     --fetchlib FOLDER      NAME.pli files there may be loaded by FETCH      */
/*     --lax                  a variable used before it is set is zero/blank  */
/*     --sql FILE             answers to EXEC SQL, as src/PlSql.cls tells     */
/*     --sql-log              show what EXEC SQL asked                        */
/*     --cics FILE            a CICS region, as src/PlCics.cls tells         */
/*     --program NAME=FILE    a program for LINK, XCTL and TRANS (after --cics) */
/*     --cics-log             show every EXEC CICS command                    */
/*     --dli FILE             DL/I databases, as src/PlDli.cls tells          */
/*     --dli-log              show every DL/I call and its status             */
/*     --dli-dump             show the databases after the run                */
/*     --vars                 show the variables of the main procedure        */
/*     --steps N              the most statements to run                      */
/*     --plain                plain lines, without oorexx_logging             */
/*     --lrecl N              lines of SYSIN are filled up with blanks to N   */
/*     --fail-allocate N      N more ALLOCATEs find storage, the next does not */
/*   Several FILEs are programs compiled one by one and linked together. One   */
/*   of them has the main procedure; lines are told with the name of the FILE. */
/* The package folder src must be on REXX_PATH.                               */
/* Program output goes to standard output; notes and verdict to standard      */
/* error. Exit 0 returned, 1 refused, 3 ended by a condition, 4 internal,     */
/* 5 paused (the active blocks and their variables are shown).                */
signal on syntax name failed
sqlLog = .false
dliLog = .false
dliDump = .false
cicsLog = .false
args = .sysCArgs
if args~items = 0 then args = .array~of("--help")
if args[1] == "--help" | args[1] == "-h" then do
  /* the lines at the head of this file */
  do i = 4 to sourceLine()
    line = sourceLine(i)
    if line~left(2) \== "/*" then leave
    say line~substr(3)~strip("T")~strip("T", "/")~strip("T", "*")~strip("T")
  end
  if sourceLine() = 0 then say "usage: rexx pl1.rex FILE.pli [--zos|--f|--as400] [options]; README.md has the options"
  exit 2
end
e = .PlEngine~new
files = .array~new
libs = .array~new
input = ""
showCoverage = .false
showVars = .false
logDiag = .true
i = 0
do while i < args~items
  i = i + 1
  a = args[i]
  select
    when a == "--zos" then e~dialect = .PlDialectEnterpriseZos~new
    when a == "--f" then e~dialect = .PlDialectF~new
    when a == "--as400" then e~dialect = .PlDialectAs400~new
    when a == "--dec31" | a == "--bin63" then do
      if e~dialect~name == "f" | e~dialect~subsetG then do
        .error~say("pl1:" a "is for the zos and workstation flavours: this compiler has no such limit")
        exit 2
      end
      if a == "--dec31" then e~dialect~maxFixedDec = 31
      else e~dialect~maxFixedBin = 63
    end
    when a == "--dec15" then e~dialect~maxFixedDec = 15
    when a == "--bin31" then e~dialect~maxFixedBin = 31
    when a == "--trace" then e~traceOn = .true
    when a == "--coverage" then showCoverage = .true
    when a == "--vars" then showVars = .true
    when a == "--fetch" then do
      i = i + 1
      parse value args[i] with mn "=" mf
      st = .Stream~new(mf)
      if st~query("exists") == "" then do
        .error~say("pl1: no file" mf "for --fetch" mn)
        exit 2
      end
      e~library[mn~upper] = st~charIn(1, st~chars)
      st~close
    end
    when a == "--fetchlib" then do
      i = i + 1
      e~libraryDir = args[i]
    end
    when a == "--lax" then e~strictInit = .false
    when a == "--wait" then e~waitForInput = .true
    when a == "--ebcdic" then e~dialect~ebcdicRecords = .true
    when a == "--respect-date" then e~dialect~respectDate = .true
    when a == "--clock" then do
      /* what DATE, TIME and DATETIME give: now, or YYYYMMDDHHMMSS */
      i = i + 1
      t = args[i]
      if t == "now" then t = date("S") || time("L")~changeStr(":", "")~changeStr(".", "")
      if t~verify("0123456789") > 0 | t~length < 8 then do
        .error~say("pl1: --clock takes now, or digits as YYYYMMDDHHMMSS, not" args[i])
        exit 2
      end
      e~clock = t~left(17, "0")
    end
    when a == "--parm" then do
      /* PARM of the EXEC statement: what stands before the first slash is for the run time of the later compilers */
      i = i + 1
      parm = args[i]
      if e~dialect~name \== "f" & parm~pos("/") > 0 then parm = parm~substr(parm~pos("/") + 1)
      e~parm = parm
    end
    when a == "--reply" then do
      /* the answer of the operator to the next DISPLAY with REPLY */
      i = i + 1
      e~replies~append(args[i])
    end
    when a == "--options" then do
      i = i + 1
      e~dialect~compilerOptions(args[i])
    end
    when a == "--char48" then e~dialect~char48 = .true
    when a == "--margins" then do
      i = i + 1
      parse value args[i] with ml "," mr
      e~margins = .array~of(ml, mr)
    end
    when a == "--break" then do
      i = i + 1
      e~breakAt(args[i])
    end
    when a == "--pause" then do
      i = i + 1
      e~pauseAtStep = args[i] + 1
    end
    when a == "--input" then do
      i = i + 1
      input = readAll(args[i])
    end
    when a == "--steps" then do
      i = i + 1
      e~maxSteps = args[i]
    end
    when a == "--lrecl" then do
      /* every line of stream input is filled up with blanks to this length; 0 for none */
      i = i + 1
      e~lrecl = args[i]
    end
    when a == "--fail-allocate" then do
      /* n more ALLOCATEs go right, the one after them finds no storage */
      i = i + 1
      e~failAllocate = args[i]
    end
    when a == "--watch" then do
      i = i + 1
      e~watch(args[i])
    end
    when a == "--dd" then do
      i = i + 1
      parse value args[i] with dd "=" path
      /* SYSIN is the standard stream input: the same as --input */
      if dd~upper == "SYSIN" then input = readAll(path)
      else e~datasets[dd~upper] = readAll(path)~makeArray("0A"x)
    end
    when a == "--key" then do
      i = i + 1
      parse value args[i] with dd "=" start "," len "," more
      fields = .nil
      if more \== "" then do
        fields = more~makeArray(",")
        sum = 0
        do w over fields
          if \w~dataType("W") then sum = -1
          if sum >= 0 then sum = sum + w
        end
        if sum \= len then do
          say "pl1: --key" args[i]": the fields do not add up to" len
          exit 2
        end
      end
      e~keyed(dd, start, len, fields)
    end
    when a == "--regional" then do
      /* how a REGIONAL(2) or (3) file lies on its disk */
      i = i + 1
      parse value args[i] with dd "=" kl "," per "," tracks "," limct
      if limct == "" then limct = 0
      bad = e~regional(dd, kl, per, tracks, limct)
      if bad \== "" then do
        say "pl1: --regional" args[i]":" bad
        exit 2
      end
    end
    when a == "--sql" then do
      /* prepared answers to EXEC SQL */
      i = i + 1
      e~sqlHost = .PlSqlAnswers~new(readAll(args[i]))
      if e~sqlHost~problem \== "" then do
        say "pl1: --sql" args[i]":" e~sqlHost~problem
        exit 2
      end
    end
    when a == "--cics" then do
      /* a CICS region made from a text */
      i = i + 1
      region = .PlCicsRegion~new(readAll(args[i]))
      if region~problem \== "" then do
        say "pl1: --cics" args[i]":" region~problem
        exit 2
      end
      e~cicsHost = region
    end
    when a == "--cics-log" then cicsLog = .true
    when a == "--program" then do
      i = i + 1
      parse value args[i] with mem "=" path
      if e~cicsHost == .nil then do
        say "pl1: --program stands behind --cics"
        exit 2
      end
      e~cicsHost~programs[mem~upper] = readAll(path)
    end
    when a == "--dli" then do
      /* DL/I databases made from a text */
      i = i + 1
      e~dliHost = .PlDliDatabases~new(readAll(args[i]))
      if e~dliHost~problem \== "" then do
        say "pl1: --dli" args[i]":" e~dliHost~problem
        exit 2
      end
    end
    when a == "--dli-log" then dliLog = .true
    when a == "--dli-dump" then dliDump = .true
    when a == "--sql-log" then sqlLog = .true
    when a == "--include" then do
      i = i + 1
      parse value args[i] with mem "=" path
      e~members[mem~upper] = readAll(path)
    end
    when a == "--includelib" then do
      i = i + 1
      libs~append(args[i])
    end
    when a == "--inject" then do
      i = i + 1
      parse value args[i] with ln "=" stmt
      e~injectAt(ln, stmt)
    end
    when a == "--log" then logDiag = .true
    when a == "--plain" then logDiag = .false
    when a~left(2) == "--" then do
      say "pl1: the option" a "is not known"
      exit 2
    end
    otherwise files~append(a)
  end
end
if files~items = 0 then do
  say "pl1: no source file is named"
  exit 2
end
/* several files: one text, and where each of them begins in it */
source = ""
starts = .array~new
do file over files
  starts~append(source~countStr("0A"x) + 1)
  text = readAll(file)
  if text~right(3)~pos("1A"x) > 0 then text = text~strip("T", "0A"x)~strip("T", "1A"x)
  source = source || text
  if files~items > 1 then if text~right(1) \== "0A"x then source = source || "0A"x
end
/* members of %INCLUDE: those given by name come first, then --includelib, then what lies beside the sources */
if source~caselessPos("INCLUDE") > 0 then do
  do lib over libs
    call addMembers e~members, lib, ". .inc .cpy .pli .bms"
  end
  do file over files
    call addMembers e~members, filespec("L", file), ".inc .cpy .bms"
  end
end
do h over .array~of(e~cicsHost, e~dliHost)
  if h \== .nil & e~dialect~ebcdicRecords then h~inRecordsOf(e~dialect)
end
if e~cicsHost == .nil then r = e~run(source, input)
else r = e~cicsHost~converse(e, source, input)
if cicsLog then if e~cicsHost \== .nil then do q over e~cicsHost~log
  .error~say("cics:" q)
end
if r["output"] \== "" then say r["output"]
do m over r["messages"]
  say "== message to" m[1]
  do q over m[2]
    say q
  end
end
if dliLog then do q over r["dli"]
  .error~say("dli: line" q[1]":" q[2]~left(4) q[3] "'"q[5]"'" q[6]":" q[4])
end
if dliDump then if e~dliHost \== .nil then do q over e~dliHost~dump
  .error~say("dli:" q)
end
if sqlLog then do q over r["sql"]
  .error~say("sql: line" q[1]", SQLCODE" q[3]", rows" q[4]":" q[2])
end
/* what the tool says about the run goes to the error stream as events of  */
/* the estate's logging framework; --plain gives the bare lines of v0.23   */
/* and before (--log is still taken: it is the default since v0.24)        */
err = .PlDiag~new(logDiag)
if e~traceOn then do t over r["trace"]
  err~say("trace:" t)
end
do w over r["watch"]
  err~say("watch:" w)
end
do d over r["display"]
  err~say("display:" d)
end
do n over r["notes"]
  err~say("note:" inFile(n, files, starts))
end
do fn over r["files"]~allIndexes~sort
  err~say("file" fn":")
  x = r["files"][fn]
  if x~isA(.String) then err~say(x)
  else do rec over x
    err~say("  |"rec"|")
  end
end
if showVars then do name over r["vars"]~allIndexes~sort
  err~say("var:" name "=" r["vars"][name])
end
if showCoverage then do
  src = source~makeArray("0A"x)
  cov = r["coverage"]
  parser = .PlParser~new(source, e~members, e~dialect)
  lines = .directory~new
  call collect parser~program~procs, lines
  never = ""
  do ln over lines~allIndexes~sortWith(.NumericComparator~new)
    if cov[ln] == .nil then never = never ln
  end
  if never == "" then err~say("coverage: every statement ran")
  else err~say("coverage: the statements on these lines never ran:" never~strip)
end
select
  when r["outcome"] == "RETURN" then do
    err~say("pl1: the program ended (" || r["steps"] "statements, return code" r["retcode"] || ")")
    exit 0
  end
  when r["outcome"] == "REFUSE" then do
    err~say("pl1: REFUSED" r["code"] "at" inFile("line" r["line"]":" r["what"], files, starts))
    exit 1
  end
  when r["outcome"] == "PAUSED" then do
    err~say("pl1: PAUSED" r["why"] "before line" r["line"] "(" || r["steps"] "statements done)")
    do fr over r["frames"]
      err~say("     in" fr["procedure"] "line" fr["line"] "("fr["block"]")")
      do name over fr["vars"]~allIndexes~sort
        err~say("        " name "=" fr["vars"][name])
      end
    end
    exit 5
  end
  when r["outcome"] == "CONDITION" then do
    err~say("pl1: ended by the condition" r["name"] "(ONCODE" r["oncode"]") at" inFile("line" r["line"]":" r["what"], files, starts))
    do c over r["calls"]
      err~say("     in" inFile(c, files, starts))
    end
    exit 3
  end
  otherwise
    err~say("pl1: INTERNAL" r["what"])
    exit 4
end

failed:
  say "pl1: failed, rc="rc "sigl="sigl "condition("condition("C")")" condition("D")
  exit 4

::requires "PlEngine.cls"
::requires "PlProgress.cls"

/* the lines of the tool itself. Each is a log event, unless --plain is given (INFO; an */
/* outcome that is not a normal end is WARN); the output of the PL/I      */
/* program is never among them.                                           */
::class PlDiag
::method init
  expose on lines
  use arg on
  lines = .nil
  if on then lines = .PlProgress~new("pl1", .error)
::method say
  expose on lines
  use arg text
  if \on then do
    .error~say(text)
    return
  end
  level = ""
  if text~left(5) == "pl1: " then do
    if text~left(22) \== "pl1: the program ended" then level = "WARN"
    /* the event carries the name of the tool already */
    text = text~substr(6)
  end
  lines~line(text, level)

::routine readAll
  use arg path
  s = .stream~new(path)
  if s~open("read") \== "READY:" then do
    .error~say("pl1: cannot read" path)
    exit 2
  end
  txt = s~charIn(, s~chars)
  s~close
  return txt~changeStr("0D0A"x, "0A"x)

/* "line 340: ..." with more than one source file: "line 26 of PSAM2.pli: ..." */
::routine inFile
  use arg text, files, starts
  if files~items < 2 then return text
  at = (" "text)~pos(" line ")
  if at = 0 then return text
  rest = text~substr(at + 5)
  n = rest~verify("0123456789")
  n = (n = 0)~?(rest, rest~left(max(n - 1, 0)))
  if n == "" then return text
  do i = files~items to 1 by -1
    if n >= starts[i] then return text~left(at + 4) || (n - starts[i] + 1) "of" filespec("N", files[i]) || rest~substr(n~length + 1)
  end
  return text

/* the files of a folder as members, where no member has the name yet */
::routine addMembers
  use arg members, folder, kinds
  if folder == "" then folder = "."
  if folder~right(1) \== "/" & folder~right(1) \== "\" then folder = folder"/"
  call sysFileTree folder"*", "found.", "FO"
  do kind over kinds~makeArray(" ")
    do i = 1 to found.0
      name = filespec("N", found.i)
      ext = filespec("E", name)
      if kind == "." then do
        if ext \== "" then iterate
      end
      else if ext~caselessEquals(kind~substr(2)) = 0 then iterate
      mem = name~upper
      if ext \== "" then mem = mem~left(mem~length - ext~length - 1)
      if members[mem] == .nil then members[mem] = readAll(found.i)
    end
  end

/* every line that holds a statement, for the coverage list */
::routine collect
  use arg list, lines
  do s over list
    k = s~kind
    if k \== "DCL" & k \== "NULL" & k \== "PROC" then lines[s~line] = 1
    select
      when k == "PROC" | k == "BEGIN" | k == "GROUP" | k == "LOOP" then call collect s~body, lines
      when k == "IF" then do
        call collect .array~of(s~thenS), lines
        if s~elseS \== .nil then call collect .array~of(s~elseS), lines
      end
      when k == "SELECT" then do
        do w over s~whens
          call collect .array~of(w~body), lines
        end
        if s~other \== .nil then call collect .array~of(s~other), lines
      end
      when k == "ON" then if s~body \== .nil then call collect .array~of(s~body), lines
      otherwise nop
    end
  end

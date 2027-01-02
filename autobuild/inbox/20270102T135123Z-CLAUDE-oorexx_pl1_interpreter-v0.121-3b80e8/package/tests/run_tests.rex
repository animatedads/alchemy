#!/usr/bin/env rexx
/* run_tests.rex - the test bench of the Rexxmas PL/I interpreter.            */
/* Architecture: Tom Dyer. Code: Claude (Fable 5.2).                          */
/*                                                                            */
/*   rexx tests/run_tests.rex [name ...] [--bless]                            */
/* Every tests/programs/NAME.pli is run. Lines  /*# key: value */  in it say  */
/* how: expect (RETURN, REFUSE code, CONDITION name), flavour (zos, f, as400),       */
/* input FILE, dd NAME=FILE, key NAME=START,LENGTH, include NAME=FILE,        */
/* inject LINE=STMT, note CODE, steps N, lax.                                 */
/* NAME.exp, when it is there, is the output the program must print.          */
/* --bless writes NAME.exp from what the program prints, where there is none. */
/* A progress line is said for each test, so the run is never a black box.    */
/* The package folder src must be on REXX_PATH.                               */
signal on syntax name failed
parse source . . me
dir = me~left(me~lastPos("/")) || "programs/"
only = .array~new
bless = .false
do a over .sysCArgs
  if a == "--bless" then bless = .true
  else only~append(a)
end
call sysFileTree dir"*.pli", "found.", "FO"
names = .array~new
do i = 1 to found.0
  n = found.i~substr(found.i~lastPos("/") + 1)
  n = n~left(n~length - 4)
  if only~items = 0 | only~hasItem(n) then names~append(n)
end
names = names~sort
call progress "pl1 test bench: PlEngine" .PlEngine~new~module_version", changed" .PlEngine~new~module_lastChanged", ooRexx" .RexxInfo~version", "names~items "tests"
passed = 0
failures = .array~new
do n over names
  t0 = time("E")
  why = runOne(dir, n, bless)
  ms = ((time("E") - t0) * 1000)~format(, 0)
  if why == "" then do
    passed = passed + 1
    call progress "PASS" n "("ms "ms)"
  end
  else do
    failures~append(n":" why)
    call progress "FAIL" n "("ms "ms):" why
  end
end
call progress passed "of" names~items "passed"
do f over failures
  call progress "FAIL in:" f
end
if failures~items > 0 then exit 1
exit 0

failed:
  say "run_tests: failed, rc="rc "sigl="sigl "condition("condition("C")")" condition("D")
  exit 4

::requires "PlEngine.cls"
::requires "rexxutil" LIBRARY

::routine readAll
  use arg path
  s = .stream~new(path)
  if s~open("read") \== "READY:" then return .nil
  txt = s~charIn(1, s~chars)
  s~close
  return txt~changeStr("0D0A"x, "0A"x)

/* "" when the test passes, else why it fails */
::routine runOne
  use arg dir, n, bless
  source = readAll(dir || n".pli")
  e = .PlEngine~new
  expect = "RETURN"
  input = ""
  wantNotes = .array~new
  hateNotes = .array~new
  wantSaid = .array~new
  hateSaid = .array~new
  do line over source~makeArray("0A"x)
    parse var line "/*#" key ":" value "*/"
    if line~pos("/*#") = 0 then iterate
    if key~strip == "lax */" | line~pos("/*# lax") > 0 then do
      e~strictInit = .false
      iterate
    end
    key = key~strip
    value = value~strip
    select
      when key == "expect" then expect = value
      when key == "flavour" then do
        if value == "zos" then e~dialect = .PlDialectEnterpriseZos~new
        else if value == "f" then e~dialect = .PlDialectF~new
        else if value == "as400" then e~dialect = .PlDialectAs400~new
        else return "unknown flavour" value
      end
      when key == "limits" then do
        if value~wordPos("dec31") > 0 then e~dialect~maxFixedDec = 31
        if value~wordPos("bin63") > 0 then e~dialect~maxFixedBin = 63
        if value~wordPos("dec15") > 0 then e~dialect~maxFixedDec = 15
        if value~wordPos("bin31") > 0 then e~dialect~maxFixedBin = 31
      end
      when key == "input" then input = readAll(dir || value)
      when key == "cics" then e~cicsHost = .PlCicsRegion~new(readAll(dir || value))
      when key == "program" then do
        parse var value mem "=" path
        e~cicsHost~programs[mem~strip~upper] = readAll(dir || path~strip)
      end
      when key == "dli" then e~dliHost = .PlDliDatabases~new(readAll(dir || value))
      when key == "sql" then e~sqlHost = .PlSqlAnswers~new(readAll(dir || value))
      when key == "dd" then do
        parse var value dd "=" path
        recs = readAll(dir || path~strip)~makeArray("0A"x)
        if path~strip~right(4) == ".hex" then do
          /* records given as hexadecimal, one a line: bytes that no text file can hold */
          bytes = .array~new
          do h over recs
            if h~strip \== "" then bytes~append(h~strip~x2c)
          end
          recs = bytes
        end
        e~datasets[dd~strip~upper] = recs
      end
      when key == "inject" then do
        parse var value ln "=" stmt
        e~injectAt(ln~strip, stmt)
      end
      when key == "regional" then do
        parse value value~space(0) with dd "=" kl "," per "," tracks "," limct
        if limct == "" then limct = 0
        bad = e~regional(dd, kl, per, tracks, limct)
        if bad \== "" then return bad
      end
      when key == "key" then do
        parse var value dd "=" start "," len "," fields
        if fields == "" then fields = .nil
        else fields = fields~space(0)~makeArray(",")
        e~keyed(dd~strip, start~strip, len~strip, fields)
      end
      when key == "fetch" then do
        /* NAME=file: a source that FETCH NAME may load */
        parse var value mem "=" path
        e~library[mem~strip~upper] = readAll(dir || path~strip)
      end
      when key == "include" then do
        parse var value mem "=" path
        e~members[mem~strip~upper] = readAll(dir || path~strip)
      end
      when key == "note" then wantNotes~append(value)
      when key == "nonote" then hateNotes~append(value)
      when key == "says" then wantSaid~append(value)
      when key == "saysnot" then hateSaid~append(value)
      when key == "steps" then e~maxSteps = value
      when key == "failallocate" then e~failAllocate = value
      when key == "lrecl" then e~lrecl = value
      when key == "ebcdic" then e~dialect~ebcdicRecords = .true
      when key == "respectdate" then e~dialect~respectDate = .true
      when key == "parm" then e~parm = value
      when key == "reply" then e~replies~append(value)
      when key == "options" then e~dialect~compilerOptions(value)
      when key == "char48" then e~dialect~char48 = .true
      when key == "margins" then do
        parse var value ml "," mr
        e~margins = .array~of(ml~strip, mr~strip)
      end
      otherwise return "unknown directive" key
    end
  end
  do h over .array~of(e~cicsHost, e~dliHost)
    if h \== .nil & e~dialect~ebcdicRecords then h~inRecordsOf(e~dialect)
  end
  if e~cicsHost == .nil then r = e~run(source, input)
  else r = e~cicsHost~converse(e, source, input)
  got = r["outcome"]
  if got == "REFUSE" then got = got r["code"]
  if got == "CONDITION" then got = got r["name"]
  if got \== expect then do
    extra = ""
    if r["what"] \== .nil then extra = " ("r["what"]", line" r["line"]")"
    return "expected" expect", got" got || extra
  end
  do w over wantNotes
    seen = .false
    do nt over r["notes"]
      if nt~word(1)~strip("T", ":") == w then seen = .true
    end
    if \seen then return "the note" w "was not given"
  end
  /* words that the refusal or one of the notes must hold */
  do w over wantSaid
    said = r["what"]
    if said == .nil then said = ""
    do nt over r["notes"]
      said = said || "0A"x || nt
    end
    if said~pos(w) = 0 then return "nothing says '"w"':" said
  end
  do w over hateSaid
    if r["what"] \== .nil then if r["what"]~pos(w) > 0 then return "the refusal says '"w"':" r["what"]
  end
  do w over hateNotes
    do nt over r["notes"]
      if nt~word(1)~strip("T", ":") == w then return "the note" w "was given and should not be"
    end
  end
  out = r["output"]
  do m over r["messages"]
    out = out || "0A"x || "== message to" m[1]
    do q over m[2]
      out = out || "0A"x || q~strip("T")
    end
  end
  do fn over r["files"]~allIndexes~sort
    x = r["files"][fn]
    out = out || "0A"x || "== file" fn "0A"x
    if x~isA(.String) then out = out || x
    else do rec over x
      out = out || rec~c2x || "0A"x
    end
  end
  expFile = dir || n".exp"
  /* only where there is none: to make one again, remove the old file and say so in the README */
  if bless & \havePrior(expFile) then do
    s = .stream~new(expFile)
    s~open("write replace")
    s~charOut(out)
    s~close
    return ""
  end
  if \havePrior(expFile) then return "there is no expected output" n".exp: look at the output, then run with --bless"
  want = readAll(expFile)
  if want == .nil then return ""
  if want \== out then do
    wl = want~makeArray("0A"x)
    gl = out~makeArray("0A"x)
    do i = 1 to max(wl~items, gl~items)
      a = wl[i]
      b = gl[i]
      if a == .nil then a = "(no line)"
      if b == .nil then b = "(no line)"
      if a \== b then return "output differs at line" i": expected [" || a || "] got [" || b || "]"
    end
    return "output differs in its line ends"
  end
  return ""
::requires "PlProgress.cls"

/* .true when the expected output is there already */
::routine havePrior
  use arg name
  return .File~new(name)~exists

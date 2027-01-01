/* oodnativesuite.rex: ooDialog/WASM's suite against ooDialog's NATIVE renderer on the
   stand-in.  For each test (a .rex with a .expect beside it) it runs tests/oodsteps.rex
   in hosttest, takes the program's own lines and sets them against the .expect file.
   A running line is printed for each test as it ends, so a run is never a black box;
   the full record of every test is written to the log.
   usage: rexx oodnativesuite.rex HOSTTEST LIBS FILES SAMPLES LOG TEST.rex [TEST.rex ...]
     HOSTTEST  the stand-in (out/x86_64/hosttest)      LIBS   its library folder
     FILES     the app's files folder (rexx.img, the classes, oodsteps.rex)
     SAMPLES   ooDialog's samples folder (upstream/examples): its bmp, res and rc
               folders are copied beside every test, which names pictures in them
     LOG       a file for the record
   Answers: SAME (the lines are the .expect's), DIFFERENT, HUNG (40 s), NO EXPECT.
   The last line: NATIVESUITE same N of M (different D, hung H); gaps named: ...
   Exit code 0 always: this is a measure, not a gate.
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                                  */
parse arg host libs files samples log tests
if tests = "" then do
  say "usage: rexx oodnativesuite.rex HOSTTEST LIBS FILES SAMPLES LOG TEST.rex [TEST.rex ...]"
  return 2
end
scratch = SysTempFileName("/tmp/oodnsuite?????")
limit = value("OODSUITE_SECONDS", , "ENVIRONMENT")    -- (a slow test: longer than 40)
if \limit~datatype("W") then limit = 40
record = .stream~new(log)
record~open("write replace")
same = 0; different = 0; hung = 0; count = 0
gaps = .table~new
do test over tests~makeArray(" ")
  if test == "" then iterate
  count = count + 1
  name = filespec("name", test)
  expect = test~left(test~lastPos(".") - 1) || ".expect"
  lines = .array~new
  /* a fresh folder for each test, as the page's /home/rexx: the program, its files
     beside it, its NAME.files, then the Windows file names its programs use (if the
     suite's winnames.rex is there).  /home/rexx in an expected output means this folder. */
  stem = name~left(name~lastPos(".") - 1)
  work = scratch"/"stem
  source = filespec("location", test)        -- (the test's own folder, ending in /)
  address system "mkdir -p" work "&& cp" source || stem".*" work"/ 2>/dev/null; [ -d" source || stem".files ] && cp -r" source || stem".files/." work"/"
  do folder over .array~of("bmp", "res", "rc")
    address system "[ -d" samples"/"folder "] && cp -r" samples"/"folder work"/"
  end
  /* a SAMPLES folder with no bmp folder is a program's own folder (the ooPaint demo):
     all of it goes beside the test, as the page's suite has it */
  if SysFileExists(samples"/bmp") == .false then address system "cp -r" samples"/." work"/"
  namer = source || "../tools/oodjava/winnames.rex"
  if SysFileExists(namer) then address system "rexx" namer work ">/dev/null 2>&1"
  command = "cd" work "&& OOD_RENDERER=native ANDROIDFAKE=1 LD_LIBRARY_PATH="libs "timeout -k 5" limit host files files"/oodsteps.rex --dir" work "--arg" work"/"name "2>&1"
  address system command with output using (lines)
  code = rc
  got = .array~new
  steps = ""
  do line over lines
    if line~left(4) \== "OUT|" then iterate
    line = line~substr(5)
    if line~left(6) == "STEPS " then steps = line
    else if line~pos("not made yet: ") > 0 then do
      parse var line "not made yet: " gap "]"
      if gaps[gap] == .nil then gaps[gap] = name
    end
    else if line~left(12) \== "STEP FAILED:" then got~append(line~changeStr(work, "/home/rexx"))
  end
  wanted = .array~new
  if SysFileExists(expect) then do
    stream = .stream~new(expect)
    wanted = stream~arrayIn
    stream~close
  end
  select
    when code == 124 | code == 137 then do; verdict = "HUNG"; hung = hung + 1; end
    when \SysFileExists(expect) then verdict = "NO EXPECT"
    when got~makeString("L", "0a"x)~strip("T", "0a"x) == wanted~makeString("L", "0a"x)~strip("T", "0a"x) then do; verdict = "SAME"; same = same + 1; end
    otherwise verdict = "DIFFERENT"; different = different + 1
  end
  say verdict~left(10) name~left(34) steps
  record~lineout("====" verdict name steps)
  if verdict \== "SAME" then do
    record~lineout("-- got")
    record~arrayOut(got)
    record~lineout("-- wanted")
    record~arrayOut(wanted)
    do line over lines
      if line~left(4) == "TRC|" | line~pos("STEP FAILED") > 0 | line~pos("not made yet") > 0 then record~lineout("   " line)
    end
  end
end
record~close
address system "rm -rf" scratch
named = ""
do gap over gaps~allIndexes~sort
  named = named || "; " || gap
end
say "NATIVESUITE same" same "of" count "(different" different || ", hung" hung || "); gaps named:" named~substr(3)
return 0

::routine module_version
  return "0.1-dev31"
::routine module_lastChanged
  return "2026-12-31"

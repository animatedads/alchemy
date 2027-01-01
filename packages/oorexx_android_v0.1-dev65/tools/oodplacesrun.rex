/* oodplacesrun.rex: tests/oodplaces.rex over many programs: where the controls stand on a
   phone's screen.  Each program runs in its own copy of its folder; a line is printed as
   each ends, and the full record goes to the log.
   usage: rexx oodplacesrun.rex HOSTTEST LIBS FILES SAMPLES LOG PROGRAM.rex [PROGRAM.rex ...]
   The last line: OODPLACES programs P with dialogs D, controls C, faults F (kind n, ...)
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                  */
parse arg host libs files samples log programs
if programs = "" then do
  say "usage: rexx oodplacesrun.rex HOSTTEST LIBS FILES SAMPLES LOG PROGRAM.rex [PROGRAM.rex ...]"
  return 2
end
scratch = SysTempFileName("/tmp/oodplaces?????")
record = .stream~new(log)
record~open("write replace")
count = 0; measured = 0; opened = 0; controls = 0; faults = 0
kinds = .table~new
do program over programs~makeArray(" ")
  if program == "" then iterate
  count = count + 1
  name = filespec("name", program)
  folder = filespec("location", program)
  work = scratch"/p"count
  /* a program of the user guide names its files from the folder of its exercise: all of that
     folder is copied, and the program runs there */
  inside = ""
  at = folder~pos("/exercises/Exercise")
  if at > 0 then do
    root = folder~left(folder~pos("/", at + 12) - 1)
    inside = filespec("name", root)"/"folder~substr(root~length + 2)
    folder = root
  end
  work = scratch"/p"count
  if inside \== "" then work = work"/"inside~makeArray("/")[1]
  address system "mkdir -p" work "&& cp -r" folder"/." work"/ 2>/dev/null"
  if inside \== "" then inside = inside~substr(inside~pos("/") + 1)
  do extra over .array~of("bmp", "res", "rc")
    address system "[ -d" samples"/"extra "] && [ ! -e" work"/"extra "] && cp -r" samples"/"extra work"/"
  end
  /* OODRES: a folder of compiled resources (oorexx_win_resources' corpus): NAME.res stands in
     for the rc\NAME.dll or res\NAME.dll that a sample's makefile would build */
  given = value("OODRES", , "ENVIRONMENT")
  if given \== "" then do
    call SysFileTree given"/*.res", "found.", "FO"
    do k = 1 to found.0
      stem = filespec("name", found.k)
      stem = stem~left(stem~length - 4)
      do where over .array~of("rc", "res")
        if SysFileExists(work"/"where) then if \SysFileExists(work"/"where"/"stem".dll") then
          address system "cp" found.k work"/"where"/"stem".dll"
      end
    end
  end
  if SysFileExists(files"/winnames.rex") then address system "rexx" files"/winnames.rex" work ">/dev/null 2>&1"
  address system "cp" files"/oodplaces.rex" files"/oodplacewatch.cls" work"/"
  lines = .array~new
  command = "cd" work "&& ANDROIDFAKE_ROOT='720 1360' OOD_RENDERER=native ANDROIDFAKE=1 LD_LIBRARY_PATH="libs "timeout -k 5 40" host files work"/oodplaces.rex --dir" work "--arg" work"/"inside||name "2>&1"
  address system command with output using (lines)
  code = rc
  last = "no dialog"
  record~lineout("====" program "rc" code)
  do line over lines
    if line~left(10) == "OUT|PLACE " then do
      parse var line . . kind .
      if kinds[kind] == .nil then kinds[kind] = 0
      kinds[kind] = kinds[kind] + 1
      record~lineout("  " line~substr(5))
    end
    else if line~left(11) == "OUT|PLACES " then last = line~substr(5)
    else if line~pos("PLACES BROKE") > 0 | line~pos("PROGRAM ERROR") > 0 | line~left(13) == "OUT|PLACENOTE" | line~pos("not made yet:") > 0 -
      | line~pos("ooDialog: error in") > 0 | (line~left(5) == "TRC|E" & line~pos("running") > 0) then record~lineout("  " line~substr(5))
  end
  parse var last "dialogs" d "controls" c "faults" f "measured" m
  if d~datatype("W") then if d > 0 then do
    opened = opened + 1; controls = controls + c; faults = faults + f; measured = measured + m
  end
  say name~left(34) last
  address system "rm -rf" work
end
record~close
address system "rm -rf" scratch
named = ""
do kind over kinds~allIndexes~sort
  named = named || "," kind kinds[kind]
end
say "OODPLACES programs" count "with dialogs" opened || ", controls" controls || ", places read" measured || ", faults" faults "(" || named~substr(3) || ")"
return 0
::routine module_version
  return "0.1-dev49"
::routine module_lastChanged
  return "2026-12-31"

/* SubmitJob.cls -- the job at the command line: plan, do, why, mine, theirs.
 * Architecture: Tom Dyer.  Brief: 6.3 Astra.  Code: Claude (Opus 5.6), 2 Jan 2027.
 */
::class SubmitJob public
::method init
  expose rules name
  use arg name, rules = (.SubmitShelf~usualRules)

::method run
  expose rules
  use arg args
  given = .directory~new
  do key over .array~of("mine", "there", "base", "repo", "note")
    given[key] = ""
  end
  given["mine"] = rules["mine"]
  given["there"] = rules["there"]
  words = .array~new
  do a over args
    parse var a key "=" value
    if a~pos("=") > 0 & given~hasIndex(key) then given[key] = value
    else words~append(a)
  end
  if words~items == 0 | given["mine"] == "" | given["there"] == "" then return self~usage
  do key over .array~of("mine", "there")
    if given[key]~abbrev("~/") then given[key] = value("HOME", , "ENVIRONMENT") || given[key]~substr(2)
    if \SysIsFileDirectory(given[key]) then do
      say "There is no folder" given[key]
      return 2
    end
  end
  shelf = .SubmitShelf~new(given["mine"], given["there"], rules, given["base"], given["repo"])
  shelf~look
  if shelf~trouble \== "" then do
    say shelf~trouble
    return 2
  end
  shelf~plan
  what = words[1]
  if words~items == 1 & (what == "plan" | what == "do") then return self~both(shelf, what, given["note"])
  if words~items \== 2 then return self~usage
  if what == "why" then do
    hit = .false
    do s over shelf~steps
      if s~path \== words[2] & shelf~base(s~path) \== words[2] then iterate
      hit = .true
      say s~path":" self~said(s, shelf)
    end
    if hit then return 0
    say "There is no file" words[2]
    return 2
  end
  if what == "mine" | what == "theirs" then do
    if words[2]~length < 12 then do
      say "Give 12 or more letters of the checksum."
      return 2
    end
    do s over shelf~steps
      if s~from \== "ask" then iterate
      if \s~sum~abbrev(words[2]) then iterate
      shelf~decide(what, s~sum"-"shelf~sumFile(shelf~newest[2]"/"s~path))
      say "Kept:" s~path "is taken from" word("me them", 1 + (what == "theirs"))". It holds for these contents and no others."
      return 0
    end
    say "No file that waits for a decision has the checksum" words[2]
    return 2
  end
  return self~usage

::method said
  use strict arg s, shelf
  why = ""
  if s~why \== "" then why = ":" s~why
  select case s~from
    when "mine" then return "taken from me" || why
    when "theirs" then return "taken from" shelf~newest[1] || why
    when "both" then return "brought together" || why
    when "same" then return "nobody changed it, or both did the same"
    when "gone" then return "not in the new one" || why
    when "out" then return "left out, as the rules say"
    when "list" then return "a list of checksums, made new"
    otherwise return "for you" || why
  end

::method both
  expose rules
  use strict arg shelf, what, note
  sets = .directory~new
  do key over .array~of("mine", "theirs", "both", "out", "gone")
    sets[key] = .array~new
  end
  do s over shelf~steps
    if \sets~hasIndex(s~from) then iterate
    line = s~path
    if s~why \== "" & s~from \== "both" then line = line "("s~why")"
    sets[s~from]~append(line)
  end
  say "FOUND:" shelf~name", mine started from" shelf~started[1]", the newest there is" shelf~newest[1]"."
  call list "MINE", sets["mine"]
  call list "THEIRS, SINCE I STARTED", sets["theirs"]
  call list "BOTH, IN DIFFERENT PLACES", sets["both"]
  if sets["gone"]~items > 0 then call list "NOT IN IT ANY MORE", sets["gone"]
  if sets["out"]~items > 0 then call list "LEFT OUT", sets["out"]
  asks = .array~new~~appendAll(shelf~asks)
  if what == "plan" then do
    say ""
    say "It would become" shelf~name shelf~next". Nothing was made; say do in place of plan."
    call list "FOR YOU", asks
    return asks~items > 0
  end
  .error~lineOut(time()": making and testing" shelf~name shelf~next)
  /* a class that only this machine has must be missed here, and not by somebody else */
  call value "REXX_PATH", "", "ENVIRONMENT"
  r = shelf~ready(note)
  say ""
  say "DONE"
  cells = .directory~new
  do key over .array~of("mine", "theirs", "both")
    cells[key] = sets[key]
  end
  cells["leftout"] = sets["out"]
  cells["passed"] = r~passed
  cells["notrun"] = shelf~notRun
  select
    when r~again then say "  nothing: it is ready already, made from the same," r~place
    when r~failed \== "" then do
      say "  nothing is ready:" r~failed
      if r~hasIndex("log") then say "  all of it is in" r~log
    end
    otherwise do
      say " " shelf~name shelf~next "is ready:" r~place
      if r~package \== "" then say "  its package, and what comes out of it was tested:" r~package
      do line over r~changed
        say "    "line
      end
    end
  end
  if \r~again then do
    call list "TESTS THAT PASSED", r~passed
    need = ""
    if rules["cannot"]~items > 1 then need = rules["cannot"]~lastItem
    do t over shelf~notRun
      asks~append("the test" t "was not run: it needs" need". It is outstanding.")
    end
  end
  do line over r~unclear
    if line~endsWith("?") then asks~append(line)
    else asks~append(line".")
  end
  call list "FOR YOU", asks
  if \r~again then do
    cells["version"] = .array~of(shelf~next)
    if r~failed \== "" then cells["version"] = .array~of("none:" r~failed)
    cells["outstanding"] = asks
    self~report(shelf, cells)
  end
  if r~failed == "" & rules["command"] == "yes" then do
    say ""
    say "NOTHING WAS SENT. To submit it, in the folder of the repository:"
    say "  python3 tools/alchemy_submit.py --repo . --package" shelf~q(r~place) "--submitted-by YOUR_NAME --label" shelf~name"-"shelf~next~changeStr(".", "-")
  end
  if r~failed \== "" then return 3
  return asks~items > 0

::method report
  expose rules
  use strict arg shelf, cells
  titles = .directory~new
  titles["version"] = "Version"
  titles["mine"] = "Mine"
  titles["theirs"] = "Theirs, since I started"
  titles["both"] = "Changed by both, in different places"
  titles["leftout"] = "Left out"
  titles["passed"] = "Tests that passed"
  titles["notrun"] = "Tests that were not run"
  titles["outstanding"] = "Outstanding"
  R = .array~of("#" shelf~name shelf~next, "")
  do key over rules["report"]
    R~append("##" titles[key])
    R~append("")
    if cells[key]~items == 0 then R~append("none")
    do line over cells[key]
      R~append("- "line)
    end
    R~append("")
  end
  shelf~put(shelf~mine".report/REPORT.md", R~toString("L", "0a"x))
  say ""
  say "The report is" shelf~mine".report/REPORT.md"

::routine list
  use strict arg title, lines
  say ""
  say title
  if lines~items == 0 then say "  nothing"
  do line over lines
    say "  "line
  end

::method usage
  expose name
  say "usage: rexx" name "plan | do | why FILE | mine CHECKSUM | theirs CHECKSUM  mine=FOLDER there=FOLDER [base=VERSION] [note=TEXT] [repo=FOLDER]"
  return 2

::requires "SubmitShelf.cls"

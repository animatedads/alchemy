/* LibraryJob.cls -- the job at the command line: plan, do, why, replace.
 * Architecture: Tom Dyer.  Brief: 6.3 Astra.  Code: Claude (Opus 5.6), 2 Jan 2027.
 */
::class LibraryJob public
::method init
  expose rules name
  use arg name, rules = (.LibraryShelf~usualRules)

::method run
  expose rules
  use arg args
  words = .array~new
  known = ""
  repo = ""
  new = ""
  do a over args
    if a~abbrev("known=") then known = a~substr(7)
    else if a~abbrev("repo=") then repo = a~substr(6)
    else if a~abbrev("new=") then new = a~substr(5)
    else if a~abbrev("library=") then rules["library"] = a~substr(9)
    else words~append(a)
  end
  if words~items == 0 then return self~usage
  /* the essay may have said which folder: then it need not be given again */
  if rules["folder"] \== "" then do
    given = .false
    if words~items > 1 then given = SysIsFileDirectory(words[2])
    if \given then words~insert(rules["folder"], 1)
  end
  if words~items < 2 | (new == "" & rules["new"] == "") then return self~usage
  what = words[1]
  folder = words[2]
  if folder~abbrev("~/") then folder = value("HOME", , "ENVIRONMENT") || folder~substr(2)
  if \SysIsFileDirectory(folder) then do
    say "There is no folder" folder
    return 2
  end
  shelf = .LibraryShelf~new(folder, rules, new, known, repo)
  shelf~look
  if shelf~trouble \== "" then do
    say shelf~trouble
    return 2
  end
  select case what
    when "plan", "do" then return self~both(shelf, what, folder~strip("T", "/"))
    when "why" then do
      if words~items < 3 then return self~usage
      do line over shelf~why(words[3])
        say line
      end
      return 0
    end
    when "replace" then do
      if words~items < 3 then return self~usage
      part = words[3]
      if part~length < 12 then do
        say "Give 12 or more letters of the checksum."
        return 2
      end
      do name over shelf~projects~allIndexes~sort
        do c over shelf~projects[name]~copies
          if \c[3]~abbrev(part) then iterate
          shelf~decide("replace", c[3])
          say "Kept:" name c[1] "may be replaced, although somebody changed it. It holds for these contents and no others."
          return 0
        end
      end
      say "No copy here has the checksum" part
      return 2
    end
    otherwise return self~usage
  end

::method both
  expose rules
  use strict arg shelf, what, folder
  decided = .array~new
  done = .array~new
  asks = .array~new
  failed = 0
  rows = .array~of(rules["report"]~toString("L", ","))
  names = shelf~projects~allIndexes~sort
  do name over names
    p = shelf~projects[name]
    plan = shelf~plan(p)
    cells = .directory~new
    cells["project"] = name p~version
    cells["was"] = plan~was
    cells["library"] = plan~was
    cells["changed"] = ""
    cells["passed"] = ""
    cells["failed"] = ""
    do line over plan~asks
      asks~append(name":" line)
    end
    unclear = plan~asks~toString("L", " ")
    select
      when plan~state == "waits" then decided~append(name "(on" plan~was"): waits," plan~why)
      when plan~state == "asks" then decided~append(name "(on" plan~was"): left as it is, a decision is needed")
      when plan~state == "nothing" then decided~append(name "(on" plan~was"): nothing to do," plan~why)
      otherwise do
        decided~append(name "(on" plan~was"): to" shelf~newVersion || copies(", as" name plan~next, plan~next \== p~version))
        if what == "plan" then do s over plan~steps
          select case s[1]
            when "copy" then done~append(name": would replace" s[2])
            when "add" then done~append(name": would add" s[2]", which the new version needs")
            otherwise done~append(name": would change the version in" s[2] "from" s[3] "to" shelf~newVersion)
          end
        end
        else do
          .error~lineOut(time() name": testing, changing, testing")
          r = shelf~do(plan)
          cells["changed"] = r~changed~toString("L", "; ")
          cells["passed"] = r~passed~toString("L", "; ")
          if r~failed \== "" then do
            failed = failed + 1
            cells["changed"] = ""
            cells["failed"] = r~failed
            line = name": left as it was:" r~failed
            if r~hasIndex("log") then line = line "-- all of it is in" r~log
            asks~append(line)
          end
          else do
            cells["library"] = shelf~newVersion
            done~append(name "is now" r~place", on" shelf~library shelf~newVersion";" r~passed~items "test"copies("s", r~passed~items \= 1) "passed. The one before is" r~kept)
            do line over r~changed
              done~append("   " line)
            end
            if r~hasIndex("package") then done~append("    package:" r~package)
          end
          do line over r~unclear
            asks~append(name":" line".")
            unclear = (unclear line)~strip
          end
        end
      end
    end
    if plan~state \== "change" then unclear = (unclear plan~why)~strip
    cells["unclear"] = unclear
    row = .array~new
    do column over rules["report"]
      row~append('"' || cells[column]~changeStr('"', '""') || '"')
    end
    rows~append(row~toString("L", ","))
  end
  say "FOUND:" shelf~library shelf~newVersion";" names~items "project"copies("s", names~items \= 1) "that use"copies("s", names~items = 1) "it;" shelf~left~items "other folders."
  call list "DECIDED", decided
  if what == "do" then call list "DONE", done
  else call list "TO DO (nothing was changed; say do in place of plan)", done
  call list "FOR YOU", asks
  other = .array~new
  do l over shelf~left
    other~append(l[1]":" l[2])
  end
  call list "LEFT ALONE", other
  if what == "do" then do
    call SysMkDir folder".report"
    f = .stream~new(folder".report/REPORT.csv")
    f~open("write replace")
    f~arrayOut(rows)
    f~close
    say ""
    say "The report is" folder".report/REPORT.csv"
  end
  if failed > 0 then return 3
  if asks~items > 0 then return 1
  return 0

::routine list
  use strict arg title, lines
  say ""
  say title
  if lines~items == 0 then say "  nothing"
  do line over lines
    say "  "line
  end

::method usage
  expose name rules
  place = "FOLDER"
  if rules["folder"] \== "" then place = "[FOLDER]"
  new = "new=FOLDER"
  if rules["new"] \== "" then new = "["new"]"
  say "usage: rexx" name "plan | do | why | replace" place "[PROJECT | CHECKSUM]" new "[known=FOLDER] [repo=FOLDER]"
  return 2

::requires "LibraryShelf.cls"

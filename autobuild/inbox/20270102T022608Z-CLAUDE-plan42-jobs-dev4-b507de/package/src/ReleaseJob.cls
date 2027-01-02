/* ReleaseJob.cls -- the job at the command line: plan, do, why, true, released.
 * Architecture: Tom Dyer.  Brief: 6.3 Astra.  Code: Claude (Opus 5.6), 1 Jan 2027.
 */
::class ReleaseJob public
::method init
  expose rules name
  use arg name, rules = (.ReleaseShelf~usualRules)

::method run
  expose rules
  use arg args
  words = .array~new
  receipts = ""
  repo = ""
  do a over args
    if a~abbrev("receipts=") then receipts = a~substr(10)
    else if a~abbrev("repo=") then repo = a~substr(6)
    else words~append(a)
  end
  /* the essay may have said which folder: then it need not be given again */
  if rules["folder"] \== "" & words~items > 0 then do
    given = .false
    if words~items > 1 then given = SysIsFileDirectory(words[2])
    if \given then words~insert(rules["folder"], 1)
  end
  if words~items < 2 then return self~usage
  what = words[1]
  folder = words[2]
  if \SysIsFileDirectory(folder) then do
    say "There is no folder" folder
    return 2
  end
  shelf = .ReleaseShelf~new(folder, receipts, repo, rules)
  shelf~look
  select case what
    when "plan", "do" then nop
    when "why" then do
      if words~items < 3 then return self~usage
      version = ""
      if words~items > 3 then version = words[4]
      do line over shelf~why(words[3], version)
        say line
      end
      return 0
    end
    when "true", "released" then do
      if words~items < 3 then return self~usage
      return self~decideNow(shelf, what, words[3])
    end
    otherwise return self~usage
  end

  R = .array~new
  asks = .array~new
  moves = 0
  failed = 0
  index = .array~of(rules["index"]~toString("L", ","))
  done = .array~new
  names = shelf~projects~allIndexes~sort
  do name over names
    plan = shelf~plan(name)
    moves = moves + plan~moves~items
    do ask over plan~asks
      asks~append(name ask)
    end
    where = .directory~new
    if what == "do" then do
      r1 = shelf~do(plan)
      do d over r1~done
        done~append(name d[3]~version": moved" d[3]~file~name "to" d[2]~substr(folder~strip("T", "/")~length + 2) "--" d[3]~why)
        where[d[1]] = d[2]~substr(folder~strip("T", "/")~length + 2)
      end
      if r1~failed \== "" then do
        failed = failed + 1
        asks~append(name": stopped, and put back as it was:" r1~failed)
      end
    end
    else do m over plan~moves
      done~append(name m~version": would move" m~file~name "to" m~to "--" m~why)
    end
    R~append(name)
    do v over plan~versions
      status = v~says
      if v~clash then status = "needs a decision"
      else if status == "" then status = "unverified"
      R~append("  "v~version" ("status"):" v~what)
      do p over v~files
        at = p~name
        if where~hasIndex(p~path) then at = where[p~path]
        row = .array~new
        cells = .directory~new
        cells["project"] = p~project
        cells["version"] = p~version
        cells["status"] = status
        cells["built"] = p~built
        cells["size"] = p~size
        cells["sha256"] = p~sum
        cells["where"] = at
        do column over rules["index"]
          cell = cells[column]
          row~append('"' || cell~changeStr('"', '""') || '"')
        end
        index~append(row~toString("L", ","))
        if p~note \== "" then R~append("    "p~name":" p~note)
      end
    end
  end

  say "FOUND:" shelf~found~items "packages of" names~items "projects;" shelf~left~items "other files."
  say ""
  say "DECIDED"
  do line over R
    say "  "line
  end
  say ""
  if what == "do" then say "DONE"
  else say "TO DO (nothing was moved; say do in place of plan)"
  if done~items == 0 then say "  nothing"
  do line over done
    say "  "line
  end
  say ""
  say "FOR YOU"
  if asks~items == 0 then say "  nothing"
  do line over asks
    say "  "line
  end
  say ""
  say "LEFT ALONE"
  if shelf~left~items == 0 then say "  nothing"
  do l over shelf~left
    say "  "l[1]":" l[2]
  end
  if what == "do" then do
    f = .stream~new(folder"/RELEASES.index.csv")
    f~open("write replace")
    f~arrayOut(index)
    f~close
  end
  if failed > 0 then return 3
  if asks~items > 0 then return 1
  return 0

::method usage
  expose name rules
  place = "FOLDER"
  if rules["folder"] \== "" then place = "[FOLDER]"
  say "usage: rexx" name "plan | do | why | true | released" place "[PROJECT [VERSION] | CHECKSUM] [receipts=FOLDER] [repo=FOLDER]"
  return 2

::method decideNow
  use arg shelf, kind, part
  if part~length < 12 then do
    say "Give 12 or more letters of the checksum."
    return 2
  end
  hit = .nil
  do p over shelf~found
    if p~sum~abbrev(part) then hit = p
  end
  if hit == .nil then do
    say "No package here has the checksum" part
    return 2
  end
  sums = .array~of(hit~sum)
  if kind == "true" then do p over shelf~projects[hit~project]
    if p~version == hit~version & \sums~hasItem(p~sum) then sums~append(p~sum)
  end
  shelf~decide(kind, hit~sum, sums, hit~project hit~version)
  say "Kept:" hit~project hit~version "--" hit~name "is" kind", decided about" sums~items "checksum(s). Other contents will be asked about again."
  return 0

::requires "ReleaseShelf.cls"

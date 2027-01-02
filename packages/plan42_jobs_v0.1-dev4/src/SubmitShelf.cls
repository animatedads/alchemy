/* SubmitShelf.cls -- my changes, taken across to the newest version that is there,
 * and made ready to be submitted.  Nothing is sent, and neither my folder nor the
 * folder of the others is changed.
 *
 * FOUND    the version I started from, the newest one there, and who changed what
 * DECIDED  a file that only one side changed is taken from that side; lines changed
 *          in different places are brought together; the same lines: a person decides.
 *          A file of mine that is an older version of itself would bring an old fault
 *          back: a person decides
 * DONE     in MINE.ready: the next version, its zip, tested as it comes out of the zip
 *
 * Architecture: Tom Dyer.  Brief: 6.3 Astra.  Code: Claude (Opus 5.6), 2 Jan 2027.
 */
::class SubmitShelf public subclass LibraryShelf
::attribute name get
::attribute started get
::attribute mine get
::attribute newest get
::attribute next get
::attribute trouble get
::attribute steps get                -- each: path, from, why
::attribute asks get
::attribute notRun get

::method usualRules class
  r = .directory~new
  r["mine"] = ""
  r["there"] = ""
  r["next"] = "yes"
  r["notes"] = .array~of("CHANGELOG")
  r["leftout"] = .array~new          -- endings of files
  r["folders"] = .array~new          -- folders that are left out
  r["cannot"] = .array~new           -- words, and the last one is what the tests need
  r["needs"] = "yes"                 -- or no
  r["package"] = "yes"
  r["command"] = "yes"
  r["report"] = .array~of("version", "mine", "theirs", "both", "leftout", "passed", "notrun", "outstanding")
  r["history"] = .array~of("CHANGELOG", "CHANGES", "RELEASE_NOTES", "HISTORY")
  return r

::method init
  expose mine there baseGiven rules trouble steps asks notRun name started newest next
  use strict arg mine, there, rules, baseGiven = "", repo = ""
  old = .directory~new
  old~putAll(rules)
  old["library"] = ""
  old["new"] = ""
  old["history"] = rules["history"]~union(rules["notes"])
  mine = self~whole(mine~strip("T", "/"))
  there = self~whole(there~strip("T", "/"))
  if repo == "" then repo = there~left(max(1, there~lastPos("/") - 1))
  self~init:super(mine, old, "", "", repo)
  trouble = ""
  name = ""
  started = .nil
  newest = .nil
  next = ""
  steps = .array~new
  asks = .array~new
  notRun = .array~new

/* ---- FOUND */

::method look
  expose mine there baseGiven rules trouble name started newest next versions mineVersion
  m = self~manifest(mine)
  if m == .nil then do
    trouble = "There is no integration.json with a name and a version in" mine
    return
  end
  name = m["name"]
  mineVersion = m["version"]
  versions = .array~new              -- of this package, each: version, path
  do path over self~foldersIn(there)
    if path == mine then iterate
    one = self~manifest(path)
    if one == .nil then iterate
    if one["name"] == name then versions~append(.array~of(one["version"], path))
  end
  if versions~items == 0 then do
    trouble = "There is no" name "in" there", so there is nothing to take my changes across to."
    return
  end
  newest = versions[1]
  do v over versions
    if self~compare(v[1], newest[1]) > 0 then newest = v
    if baseGiven == "" & v[1] == m["version"] then started = v
    if baseGiven \== "" then if v[1] == baseGiven | v[2] == self~whole(baseGiven) then started = v
  end
  if started == .nil then do
    wanted = m["version"]
    if baseGiven \== "" then wanted = baseGiven
    trouble = "Mine says that it is" name wanted", and that is not there. So nobody can tell my changes from those of others. Say which version I started from: base=VERSION. There are:" self~versionsSaid
    return
  end
  if rules["next"] == "yes" then next = self~nextVersion(newest[1])
  if next == "" then trouble = "The newest version" newest[1] "ends with no number, so there is no next one."
  self~readDecisions

::method versionsSaid
  expose versions
  out = .array~new
  do v over versions
    out~append(v[1])
  end
  return out~toString("L", ", ")

/* the text of a file with the number of the newest version where its own stands:
   that the number differs is no change of anybody.  What is history stays */
::method plainText
  expose mine started newest mineVersion
  use strict arg where, path
  text = self~textOf(where"/"path)
  if text == "" | self~isHistory(path) then return text
  olds = .array~of(started[1])
  if where == mine & mineVersion \== started[1] then olds~insert(mineVersion, .nil)
  do old over olds
    if old~verify(xrange("a", "z"), "M") > 0 then text = self~wholeWord(text, old, newest[1])
    else if path == "integration.json" then text = text~changeStr('"'old'"', '"'newest[1]'"')~changeStr("_v"old'"', "_v"newest[1]'"')
  end
  return text

::method plainSum
  use strict arg where, path
  text = self~plainText(where, path)
  if text == "" then return self~sumFile(where"/"path)
  return "text:"text

::method sumFile
  use strict arg path
  if \SysFileExists(path) then return ""
  return self~first("sha256sum <" self~q(path))~word(1)

::method leftOut
  expose rules
  use strict arg path
  low = path~lower
  base = low~substr(low~lastPos("/") + 1)
  do word over rules["leftout"]
    if base~endsWith("."word~lower) then return .true
  end
  do word over rules["folders"]
    if ("/"low)~pos("/"word~lower"/") > 0 then return .true
  end
  return .false

::method isList
  use strict arg path
  low = self~base(path)~lower
  return low~right(7) == ".sha256" | low~abbrev("sha256sums")

/* ---- DECIDED */

::method plan
  expose mine started newest steps asks versions rules
  steps = .array~new
  asks = .array~new
  all = .set~new
  do where over .array~of(mine, started[2], newest[2])
    do path over self~filesOf(where)
      all~put(path~substr(where~length + 2))
    end
  end
  do path over all~allIndexes~sort
    raw = self~sumFile(mine"/"path)
    rawN = self~sumFile(newest[2]"/"path)
    m = self~plainSum(mine, path)
    b = self~plainSum(started[2], path)
    n = self~plainSum(newest[2], path)
    step = .directory~new
    step~path = path
    step~from = ""                   -- mine, theirs, both, same, out, gone, list
    step~why = ""
    steps~append(step)
    if self~leftOut(path) then do
      step~from = "out"
      iterate
    end
    if self~isList(path) then do
      step~from = "list"
      iterate
    end
    if m == b then do
      step~from = "theirs"
      if n == b then step~from = "same"
      else if n == "" then do
        step~from = "gone"
        step~why = "somebody else took it out"
      end
      iterate
    end
    if m == n then do
      step~from = "same"
      iterate
    end
    /* from here on it is a change of mine */
    decided = ""
    if m \== "" then do
      if self~decision("mine", .array~of(raw"-"rawN)) \== .nil then decided = "mine"
      if self~decision("theirs", .array~of(raw"-"rawN)) \== .nil then decided = "theirs"
    end
    if decided \== "" then do
      step~from = decided
      step~why = "you decided it"
      if decided == "theirs" & n == "" then step~from = "gone"
      iterate
    end
    if m \== "" then do
      old = ""
      taken = ""
      do v over versions
        if v[2] == started[2] | v[2] == newest[2] then iterate
        if self~sumFile(v[2]"/"path) \== raw then iterate
        if self~compare(v[1], started[1]) > 0 then taken = v[1]
        else old = v[1]
      end
      if taken \== "" & n \== "" then do
        step~from = "theirs"
        step~why = "mine is in" taken "already, and was changed since"
        iterate
      end
      if old \== "" then do
        self~ask(step, raw, "mine is exactly the one of" old", older than" started[1]", where I started. It would bring back what was put right since")
        iterate
      end
    end
    if n == b then do
      step~from = "mine"
      if b == "" then step~why = "new"
      if m == "" then do
        step~from = "gone"
        step~why = "I took it out"
      end
      iterate
    end
    if m == "" | n == "" then do
      if m == "" then asks~append(path": I took it out, and somebody else changed it since" started[1]". Theirs is kept; take it out of the result by leaving it out, or ask them.")
      if m == "" then step~from = "theirs"
      else self~ask(step, raw, "I changed it, and somebody else took it out")
      iterate
    end
    if b == "" then do
      self~ask(step, raw, "I made it, and somebody else made another one with the same name")
      iterate
    end
    if self~textOf(mine"/"path) == "" | self~textOf(newest[2]"/"path) == "" | self~textOf(started[2]"/"path) == "" then do
      self~ask(step, raw, "I changed it and so did somebody else, and it is no text that can be brought together")
      iterate
    end
    clash = self~merge(path, "")
    if clash > 0 then do
      if clash == 1 then self~ask(step, raw, "I and somebody else changed the same lines, in one place")
      else self~ask(step, raw, "I and somebody else changed the same lines, in" clash "places")
    end
    else if clash < 0 then self~ask(step, raw, "the two changes could not be brought together")
    else do
      step~from = "both"
      step~why = "changed by me and by somebody else, in different places"
    end
  end

::method ask
  expose asks
  use strict arg step, m, why
  step~from = "ask"
  step~why = why
  step~sum = m
  asks~append(step~path":" why". Say" "'mine" m~left(12)"' or 'theirs" m~left(12)"'.")

/* the number of places where the same lines were changed; the text goes to a file */
::method merge
  expose mine started newest
  use strict arg path, out
  if out == "" then out = "/dev/null"
  tmp = SysTempFileName("/tmp/p42merge-??????")
  call SysMkDir tmp
  self~put(tmp"/m", self~plainText(mine, path))
  self~put(tmp"/b", self~plainText(started[2], path))
  self~put(tmp"/n", self~plainText(newest[2], path))
  union = ""
  /* release notes: what both wrote stands in them, one after the other */
  if self~isHistory(path) then union = "--union"
  address system "git merge-file -p" union "-L mine -L" self~q("where I started") "-L" self~q("the newest") self~q(tmp"/m") self~q(tmp"/b") self~q(tmp"/n") ">" self~q(out) "2>/dev/null"
  code = rc
  address system "rm -rf --" self~q(tmp)
  if code > 127 then return -1
  return code

/* ---- DONE */

::method ready
  expose mine
  use strict arg note
  r = self~make(note)
  address system "rm -rf --" self~q(mine".work")
  return r

::method make
  expose mine name started newest next steps asks rules notRun
  use strict arg note
  r = .directory~new
  r~failed = ""
  r~changed = .array~new
  r~unclear = .array~new
  r~passed = .array~new
  r~place = ""
  r~package = ""
  r~again = .false
  call SysMkDir mine".report"
  waiting = .array~new
  do s over steps
    if s~from \== "ask" then iterate
    waiting~append(s~path)
    if s~why~pos("the same lines") > 0 then do
      file = mine".report/both_" || s~path~translate("_", "/")
      ignore = self~merge(s~path, file)
    end
  end
  if waiting~items > 0 then do
    r~failed = waiting~items "file"copies("s", waiting~items \= 1) "wait for your decision. Nothing was made"
    return r
  end
  some = .false
  do s over steps
    if wordPos(s~from, "mine both") > 0 | (s~from == "gone" & s~why == "I took it out") then some = .true
  end
  if \some then do
    r~failed = "there is no change of mine: everything in my folder is in" newest[1] "or was where I started. Nothing was made"
    return r
  end
  home = mine".ready"
  target = home"/"name"_v"next
  stamp = self~sumOf(mine) self~sumOf(newest[2]) self~sumOf(started[2]) self~first("printf %s" self~q(note) "| sha256sum")~word(1)
  if SysFileExists(target) then do
    was = ""
    if SysFileExists(target".made_from") then was = self~slurp(target".made_from")~strip("T", "0a"x)
    if was == stamp then do
      r~again = .true
      r~place = target
      if SysFileExists(target".zip") then r~package = target".zip"
      return r
    end
  end
  work = mine".work/"name"_v"next
  do wide over .array~of(.true, .false)          -- see LibraryShelf, renumber
    r~changed = .array~new
    r~unclear = .array~new
    r~bare = 0
    address system "rm -rf --" self~q(mine".work") "&& mkdir -p --" self~q(work)
    lists = .array~new
    do s over steps
      path = s~path
      select case s~from
        when "mine" then from = mine
        when "theirs", "same" then from = newest[2]
        when "both" then from = mine           -- for its rights; the text follows
        when "list" then do
          from = newest[2]
          if \SysFileExists(from"/"path) then iterate
          lists~append(path)
        end
        otherwise iterate
      end
      if path~pos("/") > 0 then address system "mkdir -p --" self~q(work"/"path~left(path~lastPos("/") - 1))
      address system "cp -p --" self~q(from"/"path) self~q(work"/"path)
      if s~from == "mine" then do
        text = self~plainText(mine, path)
        if text \== "" & text \== self~textOf(mine"/"path) then self~put(work"/"path, text)
      end
      if s~from == "both" then ignore = self~merge(path, work"/"path)
    end
    p = .directory~new
    p~name = name
    p~version = newest[1]
    self~renumber(work, p, next, r, wide)
    self~notes(work, note, r)
    self~relist(work, lists, r)
    m = self~manifest(work)
    if m == .nil then r~failed = "the integration.json that came out cannot be read"
    else if m["version"] \== next then r~failed = "the integration.json that came out does not say" next
    if r~failed == "" & rules["needs"] == "yes" then do
      missing = self~missing(work, r)
      if missing~items > 0 then r~failed = "something that it needs is not in it, and its integration.json does not name where it is:" missing~toString("L", "; ")
    end
    if r~failed \== "" then return r
    /* what is tested is what comes out of the zip, and not the folder it was made in */
    zip = mine".work/"name"_v"next".zip"
    address system "cd" self~q(mine".work") "&& zip -qry" self~q(zip) self~q(name"_v"next)
    if rc \== 0 then do
      r~failed = "no package could be made of it (is zip on this machine?)"
      return r
    end
    address system "mkdir --" self~q(mine".work/out") "&& unzip -q" self~q(zip) "-d" self~q(mine".work/out")
    if rc \== 0 then do
      r~failed = "the package cannot be opened"
      return r
    end
    outcome = self~try(mine".work/out/"name"_v"next, name next)
    if outcome~bad == "" | r~bare == 0 then leave
  end
  r~passed = outcome~passed
  if outcome~bad \== "" then do
    r~failed = outcome~bad
    r~log = outcome~log
    return r
  end
  call SysMkDir home
  if SysFileExists(target) then do
    n = 2
    do while SysFileExists(target "("n")")
      n = n + 1
    end
    do tail over .array~of("", ".zip", ".made_from")
      if SysFileExists(target || tail) then call SysFileMove target || tail, target "("n")"tail
    end
    r~unclear~append("one that was ready before, made from something else, is now" self~base(target) "("n")")
  end
  if SysFileMove(work, target) \== 0 then do
    r~failed = "it could not be put in" home
    return r
  end
  if rules["package"] == "yes" then do
    call SysFileMove zip, target".zip"
    r~package = target".zip"
  end
  self~put(target".made_from", stamp || "0a"x)
  address system "rm -rf --" self~q(mine".work")
  r~place = target
  return r

/* the new version on top of the release notes */
::method notes
  expose next rules
  use strict arg work, note, r
  day = .DateTime~new~isoDate~left(10)
  found = .false
  do path over self~filesOf(work)
    short = path~substr(work~length + 2)
    if short~pos("/") > 0 then iterate
    hit = .false
    do word over rules["notes"]
      if short~upper~abbrev(word~upper) then hit = .true
    end
    if \hit then iterate
    found = .true
    text = self~slurp(path)
    entry = "## "next" ("day")" || "0a0a"x || note || "0a0a"x
    if note == "" then entry = "## "next" ("day")" || "0a0a"x
    at = 1
    if text~left(3) \== "## " then do
      at = text~pos("0a"x"## ")
      if at > 0 then at = at + 1
    end
    if at == 0 then do
      entry = next "("day")" || "0a"x || note || "0a0a"x
      at = 1
    end
    self~put(path, text~left(at - 1) || entry || text~substr(at))
    r~changed~append(short":" next "stands on top")
  end
  if rules["notes"]~items == 0 then return
  if \found then r~unclear~append("there is no file" rules["notes"]~toString("L", " or ") "in it, so the new version is written nowhere")
  else if note == "" then r~unclear~append("the release notes have the number and no words: say what changed with note=TEXT")

/* a list of checksums is made new: what is in it, and what came with my changes */
::method relist
  expose newest
  use strict arg work, lists, r
  do list over lists
    at = ""
    if list~pos("/") > 0 then at = list~left(list~lastPos("/"))
    lines = .array~new
    listed = .set~new
    dot = ""
    star = " "
    do line over self~slurp(newest[2]"/"list)~makeArray
      parse var line sum rest
      file = rest~strip
      if file~abbrev("*") then star = "*"
      file = file~strip("L", "*")
      if sum~length \== 64 | \sum~datatype("X") | file == "" then do
        lines~append(line)
        iterate
      end
      if file~abbrev("./") then do
        dot = "./"
        file = file~substr(3)
      end
      if file~pos("..") > 0 then iterate
      listed~put(file)
      if \SysFileExists(work"/"at || file) then iterate
      lines~append(self~sumFile(work"/"at || file) star || dot || file)
    end
    do path over self~filesOf(work)
      short = path~substr(work~length + 2)
      if \short~abbrev(at) | self~isList(short) then iterate
      file = short~substr(at~length + 1)
      if listed~hasIndex(file) | SysFileExists(newest[2]"/"short) then iterate
      lines~append(self~sumFile(path) star || dot || file)
    end
    self~put(work"/"list, lines~toString("L", "0a"x) || "0a"x)
    r~changed~append(list": made new")
  end

/* every ::requires must lead to a file that is in it, or to a place its
   integration.json names, or to ooRexx itself */
::method missing
  use strict arg work, r
  ofRexx = "socket.cls streamsocket.cls rxftp.cls smtp.cls mime.cls json.cls csvstream.cls dateparser.cls rxregexp.cls oodialog.cls oodplain.cls oodwin32.cls winsystem.cls winsystm.cls orxole.cls ncurses.cls oorexxunit.cls ootest.frm"
  out = .array~new
  places = .array~new
  env = self~manifest(work)["all"]["environment"]
  if env~isA(.Directory) then if env["rexx_path"]~isA(.Directory) then if env["rexx_path"]["entries"]~isA(.Array) then do one over env["rexx_path"]["entries"]
    places~append(self~filled(one, work))
  end
  files = self~filesOf(work)
  do path over files
    low = path~lower
    if \(low~endsWith(".cls") | low~endsWith(".rex") | low~endsWith(".rexx") | low~endsWith(".rxa") | low~endsWith(".frm")) then iterate
    short = path~substr(work~length + 2)
    do line over self~textOf(path)~makeArray
      s = line~strip
      if \s~lower~abbrev("::requires") then iterate
      rest = s~substr(11)~strip
      quote = rest~left(1)
      if quote == '"' | quote == "'" then parse value rest~substr(2) with file (quote) more
      else parse var rest file more
      if more~lower~wordPos("library") > 0 then iterate      -- a library of the machine
      if ofRexx~wordPos(file~lower) > 0 then iterate
      if file~lower == "bsf.cls" then do
        say1 = "it needs BSF4ooRexx (BSF.CLS) on the machine"
        if \r~unclear~hasItem(say1) then r~unclear~append(say1)
        iterate
      end
      there = SysFileExists(path~left(path~lastPos("/")) || file)
      do place over places until there
        there = SysFileExists(place"/"file)
      end
      if there then iterate
      /* a file that is only a pattern, or is joined with others later, lies elsewhere */
      used = short~pos("/") == 0 | wordPos(short~lower~left(short~pos("/")), "src/ bin/ tests/ lib/") > 0
      do place over places until used
        used = path~left(path~lastPos("/") - 1) == place
      end
      if used then out~append(short "needs" file)
      else r~unclear~append(short "needs" file", and that is not in it. Is it made later?")
    end
  end
  return out

/* the tests that this machine cannot run are left out, and told */
::method tests
  expose rules notRun
  use strict arg where
  all = self~tests:super(where)
  out = .array~new
  words = rules["cannot"]
  notRun = .array~new
  do t over all
    skip = .false
    if t~isA(.Directory) & words~items > 1 then do
      name = ""
      if t["name"]~isA(.String) then name = t["name"]
      do w over words~section(1, words~items - 1)
        if name~lower~pos(w~lower) > 0 then skip = .true
      end
    end
    if skip then notRun~append(name)
    else out~append(t)
  end
  return out

::requires "LibraryShelf.cls"
::options digits 20

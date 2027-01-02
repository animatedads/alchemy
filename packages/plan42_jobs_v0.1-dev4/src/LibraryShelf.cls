/* LibraryShelf.cls -- a new version of a shared library, brought to every project that uses it.
 *
 * FOUND    the newest version of each project in the folder, and how it uses the library:
 *          a copy of its files, known by their contents, or a version it asks for
 * DECIDED  by the rules; a copy that somebody changed is never replaced without being asked
 * DONE     in a copy beside the project.  Its tests must pass before and after; only then
 *          it takes its place.  One project that fails is left as it was; the others go on.
 * FOR YOU  what was not clear
 *
 * Architecture: Tom Dyer.  Brief: 6.3 Astra.  Code: Claude (Opus 5.6), 2 Jan 2027.
 */
::class LibraryShelf public inherit JobTools
::attribute projects get             -- each: a directory
::attribute left get                 -- (name, why)
::attribute library get
::attribute newVersion get
::attribute trouble get

::method usualRules class
  r = .directory~new
  r["folder"] = ""
  r["library"] = ""
  r["new"] = ""
  r["uses"] = .array~of("copy", "name")
  r["machine"] = "version"           -- or leave
  r["history"] = .array~of("CHANGELOG", "CHANGES", "RELEASE_NOTES", "HISTORY")
  r["next"] = "yes"                  -- or no
  r["waits"] = .array~new            -- words, and the last one is the folder they wait for
  r["package"] = "yes"
  r["report"] = .array~of("project", "was", "library", "changed", "passed", "failed", "unclear")
  return r

::method init
  expose folder rules repo known library newFolder newVersion newFiles sums projects left decisions trouble
  use strict arg folder, rules, new = "", known = "", repo = ""
  folder = folder~strip("T", "/")
  folder = self~whole(folder)
  library = rules["library"]
  newFolder = new
  if newFolder == "" then newFolder = rules["new"]
  newFolder = self~whole(newFolder~strip("T", "/"))
  if repo == "" then repo = folder~left(max(0, folder~lastPos("/") - 1))
  else repo = self~whole(repo~strip("T", "/"))
  projects = .directory~new
  left = .array~new
  decisions = .array~new
  trouble = ""

::method whole
  use strict arg path
  if path == "" then return ""
  if path~abbrev("~/") then path = value("HOME", , "ENVIRONMENT") || path~substr(2)
  return .File~new(path)~absolutePath

/* ---- FOUND */

::method look
  expose folder library newFolder newVersion newFiles known projects left trouble rules sums
  newFiles = .directory~new            -- base name -> path
  sums = .directory~new                -- checksum -> array of versions of the library
  manifest = self~manifest(newFolder)
  select
    when library == "" then trouble = "No library was named."
    when manifest == .nil then trouble = "There is no integration.json with a name and a version in" newFolder
    when manifest["name"] \== library then trouble = "In" newFolder "is" manifest["name"] "and not" library
    otherwise nop
  end
  if trouble \== "" then return
  newVersion = manifest["version"]
  twice = .array~new
  do path over self~sources(newFolder)
    base = path~substr(path~lastPos("/") + 1)
    if newFiles~hasIndex(base) then twice~append(base)
    newFiles[base] = path
  end
  if newFiles~items == 0 then trouble = "The new" library "has no class in it."
  if twice~items > 0 then trouble = "The new" library "has two files called" twice[1]
  if trouble \== "" then return
  self~learn(newFolder, newVersion)
  /* every older version that can be found teaches what an unchanged copy looks like */
  found = .array~new
  do where over .array~of(folder, known)
    if where == "" then iterate
    do path over self~foldersIn(self~whole(where))
      m = self~manifest(path)
      if m == .nil then do
        if where == folder then left~append(.array~of(self~base(path), "no integration.json with a name and a version"))
        iterate
      end
      if m["name"] == library then do
        self~learn(path, m["version"])
        iterate
      end
      if where \== folder then iterate
      p = .directory~new
      p~name = m["name"]
      p~version = m["version"]
      p~path = path
      found~append(p)
    end
  end
  self~readDecisions
  /* of each project only the newest version */
  newest = .directory~new
  do p over found
    if \newest~hasIndex(p~name) then newest[p~name] = p
    else if self~compare(p~version, newest[p~name]~version) > 0 then newest[p~name] = p
  end
  do p over found
    if newest[p~name] \== p then do
      left~append(.array~of(self~base(p~path), newest[p~name]~version "is newer"))
      iterate
    end
    self~uses(p)
    if p~copies~items == 0 & p~asked~items == 0 & p~bare~items == 0 then do
      left~append(.array~of(self~base(p~path), "it does not use" library))
      iterate
    end
    projects[p~name] = p
  end

::method foldersIn
  use strict arg where
  return self~lines("find" self~q(where) "-mindepth 1 -maxdepth 1 -type d -not -name '.*'")~sort

::method base
  use strict arg path
  return path~substr(path~lastPos("/") + 1)

::method filesOf
  use strict arg where
  return self~lines("find" self~q(where) "-type f -not -path '*/.git/*' -not -path '*/__pycache__/*'")~sort

/* the files of a library that another program can hold a copy of */
::method sources
  use strict arg where
  out = .array~new
  do path over self~filesOf(where)
    low = path~substr(where~length + 2)~lower
    if low~abbrev("tests/") | low~abbrev("examples/") | low~abbrev("bin/") then iterate
    if low~right(4) == ".cls" | low~right(3) == ".py" then out~append(path)
  end
  return out

::method manifest
  use strict arg where
  path = where"/integration.json"
  if \SysFileExists(path) then return .nil
  m = jsonRead(self~slurp(path))
  if \m~isA(.Directory) then return .nil
  if \m["package"]~isA(.Directory) then return .nil
  name = m["package"]["name"]
  version = m["package"]["version"]
  if \name~isA(.String) | \version~isA(.String) then return .nil
  /* both go into names of folders */
  do word over .array~of(name, version)
    if word == "" | word~verify(xrange("A", "Z") || xrange("a", "z") || "0123456789._-") > 0 | word~left(1) == "." | word~left(1) == "-" then return .nil
  end
  out = .directory~new
  out["name"] = name
  out["version"] = version
  out["all"] = m
  return out

::method learn
  expose sums
  use strict arg where, version
  do path over self~sources(where)
    sum = self~first("sha256sum --" self~q(path))~word(1)
    if \sums~hasIndex(sum) then sums[sum] = .array~new
    if \sums[sum]~hasItem(version) then sums[sum]~append(version)
  end

/* how a project uses the library */
::method uses
  expose library newFiles sums newVersion rules
  use strict arg p
  p~copies = .array~new               -- (path in the project, versions it can be, checksum)
  p~asked = .array~new                -- (path in the project, version, historical)
  p~bare = .array~new                 -- files that name a file of the library, with no copy and no version
  names = .set~new
  do path over self~filesOf(p~path)
    short = path~substr(p~path~length + 2)
    base = self~base(path)
    if rules["uses"]~hasItem("copy") & newFiles~hasIndex(base) then do
      sum = self~first("sha256sum --" self~q(path))~word(1)
      versions = .array~new
      if sums~hasIndex(sum) then versions = sums[sum]
      p~copies~append(.array~of(short, versions, sum))
      names~put(base)
      iterate
    end
    if \rules["uses"]~hasItem("name") then iterate
    text = self~textOf(path)
    if text == "" then iterate
    do hit over self~mentions(text, library)
      p~asked~append(.array~of(short, hit[3], self~isHistory(short)))
    end
    do file over newFiles~allIndexes
      if text~pos('"'file'"') > 0 | text~pos("'"file"'") > 0 then p~bare~append(.array~of(short, file))
    end
  end
  /* a file that is named and is there as a copy needs nothing of its own */
  rest = .array~new
  do b over p~bare
    if \names~hasIndex(b[2]) then rest~append(b)
  end
  p~bare = rest

/* the text of a file; "" when it is none, or too large to be one */
::method textOf
  use strict arg path
  size = .File~new(path)~length
  if size == 0 | size > 2000000 then return ""
  text = self~slurp(path)
  if text~pos("00"x) > 0 then return ""
  return text

::method isHistory
  expose rules
  use strict arg short
  base = self~base(short)~upper
  do word over rules["history"]
    if base~abbrev(word~upper) then return .true
  end
  /* always: a report of a test, a proof where something came from, and a text
     about one old version say what was true then.  To write a new version into
     them would say that something was tested which was not */
  do word over .array~of("VALIDATION", "PROVENANCE", "HISTOR", "RECEIPT", "TEST_REPORT", "TEST_RESULT", "TEST-REPORT", "TEST-RESULT")
    if base~pos(word) > 0 then return .true
  end
  do word over .array~of("REPORTS", "LOGS", "EVIDENCE", "RECEIPTS", "RESULTS")
    if ("/"short~upper)~pos("/"word"/") > 0 then return .true
  end
  if base~right(4) == ".LOG" then return .true
  if base~right(4) == ".TXT" | base~right(3) == ".MD" then do
    at = max(base~pos("_V"), base~pos("-V"))
    if at > 0 then if base~substr(at + 2, 1)~datatype("W") then return .true
  end
  return .false

/* each NAME with a version behind it: (place of the version, its length, the version) */
::method mentions
  use strict arg text, name
  out = .array~new
  letters = xrange("A", "Z") || xrange("a", "z") || "0123456789_"
  at = text~pos(name)
  do while at > 0
    from = at + name~length
    good = .true
    if at > 1 then if letters~pos(text~subchar(at - 1)) > 0 then good = .false
    if good then do between over .array~of("_v", "-v", " v", "/v", " version ", '": "', '":"', "_", "-", " ", "/", "")
      if between == "" then leave
      if text~substr(from, between~length) \== between then iterate
      if text~substr(from + between~length, 1)~verify("0123456789") > 0 then iterate
      start = from + between~length
      stop = text~verify(xrange("A", "Z") || xrange("a", "z") || "0123456789.+-", "N", start)
      if stop = 0 then stop = text~length + 1
      version = text~substr(start, stop - start)
      do tail over .array~of(".zip", ".tar", ".tgz", ".cls", ".md")
        cut = version~lower~pos(tail)
        if cut > 0 then version = version~left(cut - 1)
      end
      version = version~strip("T", ".")~strip("T", "-")
      /* "numbers 2" in a sentence is no version; "numbers_v2" and "numbers 2.1" are */
      if version~pos(".") > 0 | between~pos("v") > 0 then out~append(.array~of(start, version~length, version))
      leave
    end
    at = text~pos(name, from)
  end
  return out

/* ---- DECIDED: what will be done with one project, and why */

::method plan
  expose library newVersion rules newFiles folder
  use strict arg p
  plan = .directory~new
  plan~project = p
  plan~asks = .array~new
  plan~steps = .array~new             -- (what, file in the project, more)
  plan~state = ""                     -- change, nothing, waits, asks
  plan~why = ""
  versions = .array~new
  do c over p~copies
    do v over c[2]
      if \versions~hasItem(v) then versions~append(v)
    end
  end
  do a over p~asked
    if \a[3] & a[2] \== newVersion then if \versions~hasItem(a[2]) then versions~append(a[2])
  end
  if versions~items == 0 then do a over p~asked
    if \a[3] & a[2] == newVersion then versions = .array~of(newVersion)
  end
  versions~sortWith(.Newest~new(self))
  plan~was = "not known"
  if versions~items > 0 then plan~was = versions~toString("L", " or ")
  /* without a copy its manifest says what it runs with */
  if p~copies~items == 0 then do a over p~asked
    if a[1] \== "integration.json" then iterate
    plan~was = a[2]
    leave
  end
  /* waiting for something that is not there */
  waits = rules["waits"]
  if waits~items > 1 then do
    place = waits[waits~items]
    look = place
    if \place~abbrev("/") & \place~abbrev("~/") then look = folder~left(folder~lastPos("/")) || place
    look = self~whole(look)
    do w over waits~section(1, waits~items - 1)
      if p~name~lower~pos(w~lower) > 0 & \SysIsFileDirectory(look) then do
        plan~state = "waits"
        plan~why = "it has" w "in its name, and there is no folder" place "yet"
        return plan
      end
    end
  end
  do c over p~copies
    if c[2]~hasItem(newVersion) then iterate
    if c[2]~items == 0 then do
      if self~decision("replace", .array~of(c[3])) == .nil then do
        plan~asks~append(c[1] "is a copy of" library "that is no version I know ("c[3]~left(12)"). Did somebody change it? It is not replaced.")
        iterate
      end
    end
    else do
      newer = .false
      do v over c[2]
        if self~compare(v, newVersion) > 0 then newer = .true
      end
      if newer then do
        plan~asks~append(c[1] "is of" c[2][1]", and that is newer than" newVersion".")
        iterate
      end
    end
    plan~steps~append(.array~of("copy", c[1], newFiles[self~base(c[1])]))
  end
  if plan~asks~items > 0 then do
    plan~state = "asks"
    plan~why = "a copy in it is not clear"
    return plan
  end
  self~helpers(plan, p)
  /* the version it asks for: the one it is on, in every file but the history */
  fromMachine = (p~copies~items == 0)
  if fromMachine & rules["machine"] == "leave" & p~asked~items + p~bare~items > 0 then do
    plan~state = "nothing"
    plan~why = "it takes" library "from the machine, and such projects are left alone"
    return plan
  end
  files = .array~new
  on = .array~new
  newer = .false
  main = ""                            -- what its manifest asks for is what it runs with
  do a over p~asked
    if a[1] == "integration.json" & main == "" then main = a[2]
  end
  do a over p~asked
    if a[3] | a[2] == newVersion then iterate
    if self~compare(a[2], newVersion) > 0 then do
      line = a[1] "asks for" a[2]", and that is newer than" newVersion"."
      if \plan~asks~hasItem(line) then plan~asks~append(line)
      newer = .true
      iterate
    end
    if \on~hasItem(a[2]) then on~append(a[2])
    if \files~hasItem(a[1]) then files~append(a[1])
  end
  on~sortWith(.Newest~new(self))
  /* a copy says by itself which version it was */
  if main == "" then do c over p~copies
    do v over c[2]
      if main == "" & on~hasItem(v) then main = v
    end
  end
  if on~items > 1 & main == "" & p~copies~items == 0 then do
    plan~state = "asks"
    plan~asks~append("its files name" on~toString("L", " and ")", and its integration.json names none. Which one is it on? Nothing was changed.")
    plan~why = "nobody can tell which version it is on"
    return plan
  end
  if on~items > 0 & main \== "" & (on~items > 1 | on[1] \== main) then do
    do v over on
      if v == main then iterate
      where = .array~new
      do a over p~asked
        if a[2] == v & \a[3] then if \where~hasItem(a[1]) then where~append(a[1])
      end
      some = where~toString("L", ", ")
      if where~items > 3 then some = where~section(1, 3)~toString("L", ", ") "and" where~items - 3 "more"
      plan~asks~append("it is on" main", and" v "is named in" some". That stays as it is.")
    end
    if on~hasItem(main) then on = .array~of(main)
    else on = .array~new
  end
  do file over files
    hit = .false
    do a over p~asked
      if a[1] == file & on~items > 0 then if a[2] == on[1] then hit = .true
    end
    if hit then plan~steps~append(.array~of("name", file, on[1]))
  end
  if plan~steps~items == 0 then do
    plan~state = "nothing"
    plan~why = "it is on" newVersion "already"
    if newer then plan~why = "it asks for a newer one than" newVersion
    if p~copies~items == 0 & p~asked~items == 0 then plan~why = "it takes" library "from the machine and asks for no version"
    return plan
  end
  plan~state = "change"
  plan~next = p~version
  if rules["next"] == "yes" then plan~next = self~nextVersion(p~version)
  if plan~next == "" then do
    plan~state = "asks"
    plan~asks~append("its version" p~version "ends with no number, so there is no next one.")
  end
  return plan

/* a new file of the library can need another one that the old one did without */
::method helpers
  expose newFiles library
  use strict arg plan, p
  have = .set~new
  do c over p~copies
    have~put(self~base(c[1]))
  end
  todo = .queue~new
  do s over plan~steps
    todo~queue(.array~of(s[2], s[3]))
  end
  do while todo~items > 0
    one = todo~pull
    text = self~slurp(one[2])
    do file over newFiles~allIndexes~sort
      if have~hasIndex(file) then iterate
      needed = text~pos('::requires "'file'"') > 0 | text~pos("::requires '"file"'") > 0 | text~pos('::REQUIRES "'file'"') > 0
      if file~right(3) == ".py" then do
        word = file~left(file~length - 3)
        needed = text~pos("import" word) > 0 | text~pos("from" word "import") > 0
      end
      if \needed then iterate
      have~put(file)
      place = file
      if one[1]~pos("/") > 0 then place = one[1]~left(one[1]~lastPos("/")) || file
      plan~steps~append(.array~of("add", place, newFiles[file]))
      todo~queue(.array~of(place, newFiles[file]))
    end
  end

/* 0.1-dev9 -> 0.1-dev10; "" when it ends with no number */
::method nextVersion
  use strict arg version
  at = version~length
  do while at > 0
    if \version~subchar(at)~datatype("W") then leave
    at = at - 1
  end
  if at == version~length then return ""
  digits = version~substr(at + 1)
  next = digits + 1
  return version~left(at) || next~right(max(next~length, digits~length), "0")

/* ---- DONE: one project, in a copy of it */

::method do
  expose folder library newVersion rules repo
  use strict arg plan
  p = plan~project
  r = .directory~new
  r~failed = ""
  r~passed = .array~new
  r~changed = .array~new
  r~unclear = .array~new
  r~place = ""
  work = folder".work/"self~base(p~path)
  before = self~sumOf(p~path)
  tests = self~tests(p~path)
  if tests~items == 0 then do
    r~failed = "it has no tests in its integration.json, so nobody could know whether it works. Nothing was changed"
    return r
  end
  target = p~path
  if plan~next \== p~version then do
    if self~base(p~path)~pos(p~version) > 0 then target = folder"/"self~base(p~path)~changeStr(p~version, plan~next)
    if target \== p~path then if SysFileExists(target) then do
      r~failed = self~base(target) "is there already. Nothing was changed"
      return r
    end
  end
  call SysMkDir folder".work"
  address system "rm -rf --" self~q(work)
  address system "cp -a --" self~q(p~path) self~q(work) "2>/dev/null"
  if rc \== 0 then do
    r~failed = "a copy of it could not be made"
    return r
  end
  /* did it work before? */
  bad = self~try(work, p~name "before")
  if bad~bad \== "" then do
    r~failed = "it failed already, before anything was changed:" bad~bad
    address system "rm -rf --" self~q(work) self~q(work".clean")
    return r
  end
  /* what its tests leave behind, or change, is no part of the project: the
     change is made in a clean copy, and the tests run in a copy of that */
  clean = work".clean"
  /* "0.1-dev9" alone can be the number of this project or of another thing.  First
     every one is changed; when the tests fail then, only those that are surely its own */
  do wide over .array~of(.true, .false)
    r~changed = .array~new
    r~unclear = .array~new
    r~bare = 0
    address system "rm -rf --" self~q(work) self~q(clean) "&& cp -a --" self~q(p~path) self~q(clean) "2>/dev/null"
    do s over plan~steps
      select case s[1]
        when "copy" then do
          address system "cp --" self~q(s[3]) self~q(clean"/"s[2])
          r~changed~append(s[2]": the copy is of" newVersion "now")
        end
        when "add" then do
          address system "cp --" self~q(s[3]) self~q(clean"/"s[2])
          r~changed~append(s[2]": new; the new version needs it")
        end
        otherwise do
          text = self~slurp(clean"/"s[2])
          n = 0
          hits = self~mentions(text, library)
          do i = hits~items to 1 by -1
            if hits[i][3] \== s[3] then iterate
            text = text~left(hits[i][1] - 1) || newVersion || text~substr(hits[i][1] + hits[i][2])
            n = n + 1
          end
          self~put(clean"/"s[2], text)
          r~changed~append(s[2]":" library s[3] "->" newVersion || copies(" ("n "times)", n > 1))
        end
      end
    end
    if plan~next \== p~version then self~renumber(clean, p, plan~next, r, wide)
    self~checksums(plan, p~path, clean, r)
    address system "cp -a --" self~q(clean) self~q(work)
    outcome = self~try(work, p~name "after")
    if outcome~bad == "" | r~bare == 0 then leave
  end
  r~passed = outcome~passed
  if outcome~bad \== "" then do
    r~failed = "with" library newVersion":" outcome~bad
    r~log = outcome~log
    address system "rm -rf --" self~q(work) self~q(work".clean")
    return r
  end
  if self~sumOf(p~path) \== before then do
    r~failed = "somebody changed it while the job ran"
    address system "rm -rf --" self~q(work) self~q(work".clean")
    return r
  end
  address system "rm -rf --" self~q(work)
  kept = ""
  if target == p~path then do
    call SysMkDir folder".before"
    kept = folder".before/"self~base(p~path)
    n = 1
    do while SysFileExists(kept)
      n = n + 1
      kept = folder".before/"self~base(p~path) "("n")"
    end
    if SysFileMove(p~path, kept) \== 0 then r~failed = "the old one could not be put aside"
  end
  if r~failed == "" then if SysFileMove(clean, target) \== 0 then do
    r~failed = "the new one could not be put in its place"
    if kept \== "" then call SysFileMove kept, p~path
  end
  if r~failed \== "" then return r
  r~place = self~base(target)
  r~kept = self~base(p~path)
  if kept \== "" then r~kept = self~base(folder)".before/"self~base(kept)
  if rules["package"] == "yes" then do
    call SysMkDir folder".packages"
    zip = folder".packages/"p~name"_v"plan~next".zip"
    n = 1
    do while SysFileExists(zip)
      n = n + 1
      zip = folder".packages/"p~name"_v"plan~next "("n").zip"
    end
    address system "cd" self~q(folder) "&& zip -qr" self~q(zip) self~q(r~place) "-x '*/.git/*' '*/__pycache__/*' 2>/dev/null"
    if rc == 0 then r~package = self~base(zip)
    else r~unclear~append("no package could be made of it (is zip on this machine?)")
  end
  return r

/* a list of checksums in a project is made right for what was changed.  A line
   that was wrong before is not: then somebody has to look */
::method checksums
  use strict arg plan, was, clean, r
  do path over self~filesOf(clean)
    low = self~base(path)~lower
    if \(low~right(7) == ".sha256" | low~abbrev("sha256sums")) then iterate
    short = path~substr(clean~length + 2)
    at = ""
    if short~pos("/") > 0 then at = short~left(short~lastPos("/"))
    lines = .array~new
    fixed = 0
    wrong = 0
    listed = .set~new
    do line over self~slurp(path)~makeArray
      parse var line sum rest
      name = rest~strip~strip("L", "*")
      file = name
      if file~abbrev("./") then file = file~substr(3)
      if sum~length \== 64 | \sum~datatype("X") | file == "" | file~pos("..") > 0 | \SysFileExists(was"/"at || file) then do
        lines~append(line)
        iterate
      end
      listed~put(file)
      old = self~first("sha256sum <" self~q(was"/"at || file))~word(1)
      now = self~first("sha256sum <" self~q(clean"/"at || file))~word(1)
      if old \== sum~lower then wrong = wrong + 1
      else if now \== old then do
        line = now || line~substr(65)
        fixed = fixed + 1
      end
      lines~append(line)
    end
    /* a file that came with the new version, when its neighbour is listed */
    dot = ""
    if lines~items > 0 then if lines[1]~word(2)~abbrev("./") then dot = "./"
    do s over plan~steps
      if s[1] \== "add" | \s[2]~abbrev(at) then iterate
      file = s[2]~substr(at~length + 1)
      if listed~items == 0 | listed~hasIndex(file) then iterate
      lines~append(self~first("sha256sum <" self~q(clean"/"s[2]))~word(1) " "dot || file)
      fixed = fixed + 1
    end
    if fixed > 0 then do
      self~put(path, lines~toString("L", "0a"x) || "0a"x)
      r~changed~append(short":" fixed "checksum"copies("s", fixed \= 1) "made right")
    end
    if wrong > 0 then r~unclear~append(short "had" wrong "checksum"copies("s", wrong \= 1) "that did not fit before the change. They were left as they are")
  end

/* the project's own number, where it is surely that and no other number */
::method renumber
  use strict arg work, p, next, r, wide = .true
  files = 0
  bare = .array~new
  sure = p~version~verify(xrange("a", "z"), "M") > 0       -- 0.1-dev4 is nothing else; 1.0 can be
  do path over self~filesOf(work)
    short = path~substr(work~length + 2)
    if self~isHistory(short) then iterate
    text = self~textOf(path)
    if text~pos(p~version) == 0 then iterate
    new = text
    if short == "integration.json" then do
      at = new~pos('"version"', new~pos('"package"'))
      if at > 0 then do
        v = new~pos('"'p~version'"', at)
        if v > 0 then new = new~left(v) || next || new~substr(v + 1 + p~version~length)
      end
    end
    if self~base(short)~upper~abbrev("VERSION") & new~strip~strip("T", "0a"x)~strip == p~version then new = new~changeStr(p~version, next)
    hits = self~mentions(new, p~name)
    do i = hits~items to 1 by -1
      if hits[i][3] == p~version then new = new~left(hits[i][1] - 1) || next || new~substr(hits[i][1] + hits[i][2])
    end
    if sure then do
      more = self~wholeWord(new, p~version, next)
      if more \== new then do
        r~bare = r~bare + 1
        if wide then new = more
        else bare~append(short)
      end
    end
    if new \== text then do
      self~put(path, new)
      files = files + 1
    end
    else if \sure then r~unclear~append(short "has the number" p~version", and it is not sure that it is the version of the project. It was left as it is")
  end
  r~changed~append("its own version" p~version "->" next "in" files "file"copies("s", files \= 1))
  if bare~items > 0 then do
    some = bare~toString("L", ", ")
    if bare~items > 4 then some = bare~section(1, 4)~toString("L", ", ") "and" bare~items - 4 "more"
    r~unclear~append("the number" p~version "stands alone in" some". With it changed there too the tests failed, so it was left there")
  end

/* a word changed only where it is a whole word: dev1 is not in dev12 */
::method wholeWord
  use strict arg text, old, new
  letters = xrange("A", "Z") || xrange("a", "z") || "0123456789"
  at = text~pos(old)
  do while at > 0
    good = .true
    if at > 1 then if "0123456789."~pos(text~subchar(at - 1)) > 0 then good = .false
    if letters~pos(text~substr(at + old~length, 1)) > 0 then good = .false
    if good then do
      text = text~left(at - 1) || new || text~substr(at + old~length)
      at = text~pos(old, at + new~length)
    end
    else at = text~pos(old, at + old~length)
  end
  return text

/* ---- the tests, as integration.json says them */

::method tests
  use strict arg where
  m = self~manifest(where)
  if m == .nil then return .array~new
  tests = m["all"]["tests"]
  if \tests~isA(.Array) then return .array~new
  return tests

::method try
  expose folder repo
  use strict arg where, what
  out = .directory~new
  out~bad = ""
  out~passed = .array~new
  out~log = ""
  m = self~manifest(where)
  if m == .nil then do
    out~bad = "its integration.json cannot be read"
    return out
  end
  all = m["all"]
  env = ""
  paths = .array~new
  if all["environment"]~isA(.Directory) then do
    e = all["environment"]
    if e["set"]~isA(.Directory) then do key over e["set"]~allIndexes~sort
      if key~verify(xrange("A", "Z") || xrange("a", "z") || "0123456789_") == 0 & e["set"][key]~isA(.String) then env = env key"="self~q(self~filled(e["set"][key], where))
    end
    if e["rexx_path"]~isA(.Directory) then do
      entries = e["rexx_path"]["entries"]
      if entries~isA(.Array) then do one over entries
        path = self~filled(one, where)
        if \SysFileExists(path) then do
          out~bad = "it needs" one", and that is not here"
          return out
        end
        paths~append(path)
      end
      join = paths~toString("L", ":")
      if e["rexx_path"]["mode"] \== "replace" then join = join':'value("REXX_PATH", , "ENVIRONMENT")
      env = env "REXX_PATH="self~q(join)
    end
    if e["prepend_path"]~isA(.Array) then if e["prepend_path"]~items > 0 then do
      join = ""
      do one over e["prepend_path"]
        join = join || self~filled(one, where)":"
      end
      env = env "PATH="self~q(join || value("PATH", , "ENVIRONMENT"))
    end
  end
  at = where
  if all["working_directory"]~isA(.String) then at = where"/"all["working_directory"]
  call SysMkDir folder".report"
  do t over self~tests(where)
    if \t~isA(.Directory) then iterate
    if \t["argv"]~isA(.Array) then iterate
    name = t["name"]
    if \name~isA(.String) then name = t["argv"][1]
    seconds = t["timeout_seconds"]
    if \seconds~isA(.String) then seconds = 600
    if \seconds~datatype("W") then seconds = 600
    words = ""
    do one over t["argv"]
      words = words self~q(self~filled(one~string, where))
    end
    log = folder".report/" || (what name)~translate("_", " /")".txt"
    address system "cd" self~q(at) "&& env" env "timeout" seconds words ">" self~q(log) "2>&1 < /dev/null"
    code = rc
    if code == 0 then out~passed~append(name)
    else do
      last = ""
      do line over self~slurp(log)~makeArray
        if line~strip \== "" then last = line~strip
      end
      if code == 124 then last = "it did not end in" seconds "seconds"
      out~bad = "the test" name "failed ("last~left(min(120, last~length))")"
      out~log = log
      return out
    end
  end
  if out~passed~items == 0 then out~bad = "none of its tests can be run"
  return out

::method filled
  expose repo
  use strict arg text, where
  return text~changeStr("${PACKAGE_ROOT}", where)~changeStr("${REPO_ROOT}", repo)

/* ---- WHY */

::method why
  expose projects left library newVersion
  use strict arg name
  out = .array~new
  if \projects~hasIndex(name) then do
    do l over left
      if l[1]~abbrev(name) then out~append(l[1]":" l[2]".")
    end
    if out~items == 0 then out~append("I found no project called" name".")
    return out
  end
  p = projects[name]
  plan = self~plan(p)
  out~append(name p~version "is on" library plan~was".")
  do c over p~copies
    known = "no version that I know"
    if c[2]~items > 0 then known = "exactly that of" c[2]~toString("L", " and ")
    out~append(c[1]": its contents are" known "("c[3]~left(12)").")
  end
  do a over p~asked
    out~append(a[1] "asks for" a[2] || copies(", and is history: it stays", a[3])".")
  end
  do b over p~bare
    out~append(b[1] "names" b[2] "and no version.")
  end
  if plan~why \== "" then out~append("Nothing is done:" plan~why".")
  do line over plan~asks
    out~append("For you:" line)
  end
  do s over plan~steps
    select case s[1]
      when "copy" then out~append("It would get the" s[2] "of" newVersion".")
      when "add" then out~append("It would also get" s[2]", which the new version needs.")
      otherwise out~append("In" s[2] "the version" s[3] "would become" newVersion".")
    end
  end
  return out

/* ---- what the person decided, by checksum */

::method decide
  expose folder
  use strict arg kind, sum
  f = .stream~new(folder".decisions")
  f~open("write append")
  f~lineOut(kind sum .DateTime~new~isoDate~left(19))
  f~close
  self~readDecisions

::method readDecisions
  expose folder decisions
  decisions = .array~new
  f = .stream~new(folder".decisions")
  if f~query("exists") == "" then return
  do line over f~arrayIn
    parse var line kind sum day .
    if day \== "" then decisions~append(.array~of(kind, sum))
  end
  f~close

::method decision
  expose decisions
  use strict arg kind, sums
  do d over decisions
    if d[1] == kind & d[2] == sums[1] then return d[2]
  end
  return .nil

/* ---- small things */

::method sumOf
  use strict arg where
  return self~first("cd" self~q(where) "&& find . -type f -not -path './.git/*' -print0 | sort -z | xargs -0 sha256sum | sha256sum")

::method put
  use strict arg path, text
  s = .stream~new(path)
  s~open("write replace")
  s~charOut(text)
  s~close

::class Newest
::method init
  expose shelf
  use arg shelf
::method compare
  expose shelf
  use arg a, b
  return -shelf~compare(a, b)

::requires "JobTools.cls"
::requires "SmallJson.cls"
::options digits 20

/* ReleaseShelf.cls -- a folder of packages put in order, with a reason for
 * every file.
 *
 * Four lists are kept apart: FOUND, DECIDED, DONE and FOR YOU.
 * Nothing is deleted, nothing is written over.  A file that is not known to
 * be one of our packages is left where it is.
 *
 * Architecture: Tom Dyer.  Brief: 6.3 Astra.  Code: Claude (Opus 5.6), 1 Jan 2027.
 */

::class ReleaseShelf public

/* the rules of the job: JobReader.cls reads them from sentences; these are
   the developer's own, for a call without an essay */
::method usualRules class
  r = .directory~new
  r["folder"] = ""
  r["spared"] = .array~of("customer")
  r["manifest"] = "integration.json"
  r["development"] = .array~of("dev", "alpha", "beta", "rc", "candidate")
  r["releasedBy"] = .array~of("tag", "said")
  r["worksBy"] = .array~of("autobuilder", "report")
  r["current"] = "current development"
  r["released"] = "last release"
  r["older"] = "older"
  r["newer"] = "leave"
  r["index"] = .array~of("project", "version", "status", "built", "size", "sha256", "where")
  return r

::attribute rules get
::method current
  expose rules
  return rules["current"]
::method released
  expose rules
  return rules["released"]
::method older
  expose rules
  return rules["older"]

::attribute found get
::attribute projects get
::attribute left get

/* folder; receipts: a folder of autobuilder receipts or ""; repo: a git repository or "" */
::method init
  expose folder receipts repo decisions found projects left results tags rules
  use arg folder, receipts = "", repo = "", rules = (self~class~usualRules)
  folder = folder~strip("T", "/")
  decisions = .array~new
  found = .array~new
  left = .array~new
  projects = .directory~new
  results = .directory~new
  tags = .set~new

/* ---- FOUND */

::method look
  expose folder receipts repo found projects left results
  self~readDecisions
  self~readReceipts
  self~readTags
  found~empty
  left~empty
  projects = .directory~new
  do path over self~files(folder)
    name = path~substr(folder~length + 2)
    if name~pos("/") == 0 & name~abbrev("RELEASES.") then iterate
    if self~isSpared(name) then do
      left~append(.array~of(name, "it is in a folder that is left alone; it was not opened"))
      iterate
    end
    self~say("looking at" name)
    p = self~identify(path, name)
    if p~why \== "" then left~append(.array~of(name, p~why))
    else do
      found~append(p)
      if \projects~hasIndex(p~project) then projects[p~project] = .array~new
      projects[p~project]~append(p)
    end
  end

::method isSpared
  expose rules
  use arg name
  do while name~pos("/") > 0
    parse var name part "/" name
    do word over rules["spared"]
      if part~lower~abbrev(word~lower) then return .true
    end
  end
  return .false

/* what the contents say; the name of the file decides nothing */
::method identify
  expose folder rules
  use arg path, name
  p = .directory~new
  p~path = path
  p~name = name
  p~why = ""
  p~note = ""
  p~size = stream(path, "C", "QUERY SIZE")
  p~sum = self~first("sha256sum -- "self~q(path))~word(1)
  if path~lower~right(4) \== ".zip" then do
    p~why = "it is not a zip file, and only packages are put in order"
    return p
  end
  inside = self~lines("unzip -Z1 -- "self~q(path))
  if inside~items == 0 then do
    p~why = "it cannot be opened as a zip file"
    return p
  end
  manifest = ""
  reports = .array~new
  wanted = rules["manifest"]
  do line over inside
    if line == wanted then manifest = line
    else if line~countStr("/") == 1 & line~right(wanted~length + 1) == "/"wanted & manifest == "" then manifest = line
    low = line~lower
    if low~right(1) \== "/" & (low~pos("/reports/") > 0 | low~abbrev("reports/") | low~pos("test_report") > 0) then reports~append(line)
  end
  if manifest == "" then do
    p~why = "nothing in it says that it is one of our packages (no" wanted")"
    return p
  end
  text = self~lines("unzip -p -- "self~q(path) self~q(manifest))~toString("L", " ")
  parse var text '"package"' '{' body '}'
  /* a file that says name and version at the top, with no "package" part */
  if body == "" then body = text
  p~project = self~member(body, "name")
  p~version = self~member(body, "version")
  if p~project == "" | p~version == "" then do
    p~why = "its" wanted "does not say a name and a version"
    return p
  end
  if p~project~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-.") > 0 | p~project~abbrev(".") then do
    p~why = "the name in its" wanted "cannot be the name of a folder"
    return p
  end
  /* when it was built: the newest day of a file in it, as the zip says */
  p~built = ""
  do line over self~lines("unzip -Z -T -- "self~q(path))
    stamp = line~word(7)
    if stamp~length == 15 & stamp~substr(9, 1) == "." & stamp~left(8)~datatype("W") then do
      if stamp >> p~built then p~built = stamp
    end
  end
  if p~built \== "" then p~built = p~built~left(4)"-"p~built~substr(5, 2)"-"p~built~substr(7, 2)
  base = name~substr(name~lastPos("/") + 1)
  parse value base with . "_v" says ".zip"
  says = says~strip
  if says~right(1) == ")" & says~lastPos("(") > 1 then says = says~left(says~lastPos("(") - 1)~strip
  if says \== "" & says \== p~version then p~note = "its name says" says "and its contents say" p~version
  p~evidence = self~evidence(p, reports)
  return p

/* PASS, FAIL, "" (no evidence) or BOTH, with where it was found */
::method evidence
  expose results rules
  use arg p, reports
  e = .directory~new
  e~says = ""
  e~from = ""
  key = p~project p~version
  if results~hasIndex(key) & rules["worksBy"]~hasItem("autobuilder") then do
    e~says = results[key][1]
    /* a receipt names the package that it built; that may be another file */
    if results[key][2] == p~sum then e~from = "the autobuilder, this very file"
    else e~from = "the autobuilder, by name and version"
  end
  if \rules["worksBy"]~hasItem("report") then return e
  do r over reports
    text = self~lines("unzip -p -- "self~q(p~path) self~q(r))
    about = .false
    said = ""
    do line over text
      if (" "line~translate(" ", ",;:()")" ")~pos(" "p~version" ") > 0 then about = .true
      w = line~word(1)
      if w == "FAIL" | w == "FAILED" then said = "FAIL"
      if w == "PASS" & said == "" then said = "PASS"
    end
    if \about | said == "" then iterate
    if e~says == "" then do
      e~says = said
      e~from = "its test report" r
    end
    else if e~says \== said then do
      e~says = "BOTH"
      e~from = e~from "and" r
    end
  end
  return e

/* autobuilder receipts: the newest result of a version is the one that counts */
::method readReceipts
  expose receipts results
  results = .directory~new
  if receipts == "" then return
  do path over self~files(receipts)~sort
    if path~right(5) \== ".json" then iterate
    text = self~slurp(path)~translate(" ", "0a0d09"x)
    parse var text '"package"' '{' body '}'
    name = self~member(body, "name")
    version = self~member(body, "version")
    outer = text
    at = text~pos('"package"')
    if at > 0 then outer = text~left(at - 1) || text~substr(text~pos("}", at) + 1)
    status = self~member(outer, "status")
    if name == "" | version == "" then iterate
    artifact = self~member(outer, "artifact_path")
    artifact = artifact~substr(artifact~lastPos("/") + 1)~changeStr(".zip", "")
    if status == "PASS" then results[name version] = .array~of("PASS", artifact)
    else if status == "FAIL" then results[name version] = .array~of("FAIL", artifact)
  end

::method readTags
  expose repo tags
  tags = .set~new
  if repo == "" then return
  do t over self~lines("git -C "self~q(repo)" tag")
    tags~put(t~strip)
  end

/* ---- DECIDED */

/* development work has one of these words in its version */
::method isDevelopment
  expose rules
  use arg version
  low = version~lower
  do w over rules["development"]
    if low~pos(w~lower) > 0 then return .true
  end
  return .false

/* a release: no such word, and a tag in git, or the person said so */
::method isReleased
  expose tags rules
  use arg p
  if rules["releasedBy"]~hasItem("said") then if self~decision("released", .array~of(p~sum)) \== .nil then return .true
  if self~isDevelopment(p~version) then return .false
  if \rules["releasedBy"]~hasItem("tag") then return .false
  do t over .array~of(p~project"_v"p~version, p~project"-v"p~version, p~project"-"p~version, p~project"/v"p~version)
    if tags~hasIndex(t) then return .true
  end
  return .false

/* -1, 0, 1: dev9 before dev10; 1.0-rc1 before 1.0 */
::method compare
  use arg a, b
  a = self~pieces(a)
  b = self~pieces(b)
  do i = 1 to max(a~items, b~items)
    x = ""
    y = ""
    if i <= a~items then x = a[i]
    if i <= b~items then y = b[i]
    if x == y then iterate
    if x == "" then do
      if y~datatype("W") then return -1
      return 1
    end
    if y == "" then do
      if x~datatype("W") then return 1
      return -1
    end
    if x~datatype("W") & y~datatype("W") then do
      if x = y then iterate
      return (x > y) - (x < y)
    end
    if x~datatype("W") then return 1
    if y~datatype("W") then return -1
    return (x >> y) - (x << y)
  end
  return 0

::method pieces
  use arg v
  out = .array~new
  word = ""
  do i = 1 to v~length
    ch = v~substr(i, 1)
    if ".-_ "~pos(ch) > 0 then do
      if word \== "" then out~append(word)
      word = ""
      iterate
    end
    if word \== "" then if word~right(1)~datatype("W") \== ch~datatype("W") then do
      out~append(word)
      word = ""
    end
    word = word || ch~lower
  end
  if word \== "" then out~append(word)
  return out

/* the plan of one project: what each file is, where it goes, and why */
::method plan
  expose projects rules
  use arg project
  plan = .directory~new
  plan~project = project
  plan~asks = .array~new
  plan~moves = .array~new
  plan~versions = .array~new
  byVersion = .directory~new
  do p over projects[project]
    if \byVersion~hasIndex(p~version) then do
      v = .directory~new
      v~version = p~version
      v~files = .array~new
      byVersion[p~version] = v
      plan~versions~append(v)
    end
    byVersion[p~version]~files~append(p)
  end
  plan~versions~sortWith(.NewestFirst~new(self))
  plan~latest = .nil
  plan~release = .nil
  do v over plan~versions
    v~development = self~isDevelopment(v~version)
    sums = .array~new
    do p over v~files
      if \sums~hasItem(p~sum) then sums~append(p~sum)
    end
    v~sums = sums
    v~clash = .false
    v~copies = .array~new
    /* the same version with other contents: the person says which, by checksum */
    v~true = sums[1]
    if sums~items > 1 then do
      d = self~decision("true", sums)
      if d == .nil then v~clash = .true
      else v~true = d
    end
    /* of copies with the same contents the one with the plainest name stays */
    v~keep = .nil
    do p over v~files
      if p~sum \== v~true then iterate
      if v~keep == .nil then v~keep = p
      else if self~plainer(p, v~keep) then v~keep = p
    end
    do p over v~files
      if p \== v~keep then v~copies~append(p)
    end
    v~says = v~keep~evidence~says
    v~from = v~keep~evidence~from
    v~released = self~isReleased(v~keep)
    if v~clash then iterate
    if v~released then do
      if plan~release == .nil then plan~release = v
    end
    else if v~development & v~says == "PASS" & plan~latest == .nil then plan~latest = v
  end
  reached = .false
  do v over plan~versions
    if v~clash then do
      names = .array~new
      do p over v~files
        names~append(p~name "("p~sum~left(12)")")
      end
      plan~asks~append(v~version": these claim the same version and differ:" names~toString("L", ", ")". Which is the true one?")
      v~what = "stays: a decision is needed"
      iterate
    end
    if v~says == "BOTH" then plan~asks~append(v~version": the evidence disagrees," v~from". Did it pass?")
    if \v~development & \v~released then plan~asks~append(v~version": no release tag was found for it. Was it released?")
    select
      when v == plan~release then self~goes(plan, v, v~keep, self~released)
      when v == plan~latest then self~goes(plan, v, v~keep, self~current)
      /* newer than the newest that is known to work, and not known to be broken */
      when \v~development & \v~released then v~what = "stays: a decision is needed"
      when v~says == "FAIL" | v~says == "PASS" | v~released then self~goes(plan, v, v~keep, self~older"/"project)
      when v~says == "BOTH" then v~what = "stays: a decision is needed"
      when plan~latest == .nil then v~what = "stays: unverified, and no version is known to work"
      when self~compare(v~version, plan~latest~version) > 0 then do
        v~what = "stays: unverified, and newer than the newest that is known to work"
        if rules["newer"] == "ask" then plan~asks~append(v~version": it is newer than the newest that is known to work, and nothing says whether it passed. What is it?")
      end
      otherwise self~goes(plan, v, v~keep, self~older"/"project)
    end
    do p over v~copies
      if p~sum == v~true then self~goes(plan, v, p, self~older"/"project"/copies", "the same contents as" v~keep~name)
      else self~goes(plan, v, p, self~older"/"project"/not the true one", "you decided that" v~true~left(12) "is the true" v~version)
    end
  end
  return plan

::method goes
  expose folder
  use arg plan, v, p, place, why = ""
  if why == "" then v~what = place
  base = p~name~substr(p~name~lastPos("/") + 1)
  /* what was put away stays put away: no archive of an archive */
  if p~name == place"/"base then return
  if p~name~abbrev(self~older"/") & place~abbrev(self~older"/") then return
  m = .directory~new
  m~file = p
  m~version = v~version
  m~to = place"/"base
  m~why = why
  if why == "" then select
    when place == self~released then m~why = "the last release"
    when place == self~current then m~why = "the highest development version that passed ("v~from")"
    when v~says == "FAIL" then m~why = "it failed its tests ("v~from")"
    otherwise m~why = "a later one is known to be good"
  end
  plan~moves~append(m)

::method plainer
  use arg a, b
  ca = a~name~pos("(") > 0
  cb = b~name~pos("(") > 0
  if ca \== cb then return \ca
  /* one that is in its place already stays there */
  pa = a~name~abbrev(self~current"/") | a~name~abbrev(self~released"/")
  pb = b~name~abbrev(self~current"/") | b~name~abbrev(self~released"/")
  if pa \== pb then return pa
  if a~name~length \== b~name~length then return a~name~length < b~name~length
  return a~name << b~name

/* ---- DONE: a project is moved whole, or put back */

::method do
  expose folder
  use arg plan
  done = .array~new
  r = .directory~new
  r~done = done
  r~failed = ""
  do m over plan~moves
    target = folder"/"m~to
    /* a free name: nothing is written over */
    base = target~left(target~length - 4)
    n = 1
    do while SysFileExists(target)
      n = n + 1
      target = base "("n").zip"
    end
    self~folders(target)
    if self~first("sha256sum -- "self~q(m~file~path))~word(1) \== m~file~sum then r~failed = m~file~name "changed while the job ran"
    else if SysFileMove(m~file~path, target) \== 0 then r~failed = m~file~name "could not be moved"
    else do
      done~append(.array~of(m~file~path, target, m))
      if self~first("sha256sum -- "self~q(target))~word(1) \== m~file~sum then r~failed = m~file~name "was not the same after the move"
    end
    if r~failed \== "" then leave
  end
  if r~failed \== "" then do i = done~items to 1 by -1
    call SysFileMove done[i][2], done[i][1]
  end
  if r~failed \== "" then done~empty
  return r

/* ---- WHY */

::method why
  expose projects
  use arg project, version = ""
  if \projects~hasIndex(project) then return .array~of("I found no package called" project".")
  plan = self~plan(project)
  out = .array~new
  target = plan~latest
  if version \== "" then do
    target = .nil
    do v over plan~versions
      if v~version == version then target = v
    end
    if target == .nil then return .array~of("I found no" project version".")
  end
  none = .array~new
  do v over plan~versions
    if target \== .nil then if self~compare(v~version, target~version) <= 0 then leave
    if v~released | \v~development then iterate
    if \v~clash & v~says == "" then do
      none~append(v~version)
      iterate
    end
    self~noEvidence(out, none)
    select
      when v~clash then out~append(v~version "requires a decision because" v~sums~items "packages claim that version and differ.")
      when v~says == "FAIL" then out~append(v~version "failed its required tests ("v~from").")
      when v~says == "BOTH" then out~append(v~version "requires a decision because its evidence disagrees ("v~from").")
      otherwise out~append(v~version "passed its required tests ("v~from").")
    end
  end
  self~noEvidence(out, none)
  if target == .nil then do
    out~append("No development version of" project "has evidence that it passed, so none is called working and none was put away.")
    return out
  end
  if target == plan~latest then out~append(target~version "is the highest verified development version ("target~from").")
  else if target == plan~release then out~append(target~version "is the last release.")
  else if target~clash then out~append(target~version "requires a decision because" target~sums~items "packages claim that version and differ.")
  else if target~says == "" then out~append(target~version "has no test evidence. It is" target~what".")
  else if target~says == "FAIL" then out~append(target~version "failed its required tests ("target~from").")
  else out~append(target~version":" target~what".")
  do p over target~files
    if p~note \== "" then out~append(p~name":" p~note". The contents were believed.")
  end
  do d over self~decisionsAbout(target)
    out~append("You decided" d)
  end
  return out

::method noEvidence
  use arg out, none
  if none~items == 0 then return
  if none~items == 1 then out~append(none[1] "has no test evidence.")
  else out~append(none~section(1, none~items - 1)~toString("L", ", ") "and" none~lastItem "have no test evidence.")
  none~empty

/* ---- what the person decided, by the checksums it was decided about */

::method decide
  expose folder decisions
  use arg kind, sum, sums, note
  line = .Array~of(kind, sum, sums~sort~toString("L", ","), .DateTime~new~isoDate~left(19), note~translate(" ", "0a0d09"x))~toString("L", "09"x)
  f = .stream~new(folder"/RELEASES.decisions")
  f~open("write append")
  f~lineOut(line)
  f~close
  self~readDecisions

::method readDecisions
  expose folder decisions
  decisions~empty
  f = .stream~new(folder"/RELEASES.decisions")
  if f~query("exists") == "" then return
  do line over f~arrayIn
    parse var line kind "09"x sum "09"x sums "09"x day "09"x note
    if sums \== "" then decisions~append(.array~of(kind, sum, sums, day, note))
  end
  f~close

/* the decision about exactly these contents; other contents need a new one */
::method decision
  expose decisions
  use arg kind, sums
  key = sums~copy~sort~toString("L", ",")
  answer = .nil
  do d over decisions
    if d[1] == kind & d[3] == key then answer = d[2]
  end
  return answer

::method decisionsAbout
  expose decisions
  use arg v
  out = .array~new
  do d over decisions
    do s over v~sums
      if d[3]~pos(s) > 0 then do
        out~append("on" d[4]":" d[1] d[2]~left(12) || copies(" ("d[5]")", d[5] \== "")".")
        leave
      end
    end
  end
  return out

/* ---- small things */

/* "name": "value" in a piece of json text */
::method member
  use arg text, name
  parse var text before '"' (name) '"' after
  at = text~pos('"'name'"')
  if at == 0 then return ""
  rest = text~substr(at + name~length + 2)~strip
  if rest~left(1) \== ":" then return ""
  rest = rest~substr(2)~strip
  if rest~left(1) \== '"' then return ""
  parse var rest '"' value '"'
  return value

::method files
  use arg where
  call SysFileTree where"/*", "t.", "FSO"
  out = .array~new
  do i = 1 to t.0
    out~append(t.i)
  end
  return out~sort

::method slurp
  use arg path
  f = .stream~new(path)
  text = f~charIn(1, f~chars)
  f~close
  return text

/* one word for the shell, whatever is in the name */
::method q
  use arg text
  return "'"text~changeStr("'", "'\''")"'"

::method lines
  use arg command
  address system command with output stem o. error stem e.
  out = .array~new
  if rc \== 0 then return out
  do i = 1 to o.0
    out~append(o.i)
  end
  return out

::method first
  use arg command
  all = self~lines(command)
  if all~items == 0 then return ""
  return all[1]

::method folders
  use arg path
  at = 2
  do forever
    at = path~pos("/", at)
    if at == 0 then leave
    call SysMkDir path~left(at - 1)
    at = at + 1
  end

::method say
  use arg text
  .error~lineOut(time() text)

::class NewestFirst
::method init
  expose shelf
  use arg shelf
::method compare
  expose shelf
  use arg a, b
  return -shelf~compare(a~version, b~version)

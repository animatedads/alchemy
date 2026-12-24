/* P42hTargets.cls -- plan42 harvest: pin and verify the target list
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat.
 *
 * For each target in targets.json:
 *   1. resolve the newest stable release tag and the commit it peels to
 *      (git ls-remote; no tags -> the default branch head, flagged)
 *   2. fetch that one commit shallow, blobless, sparse: licence files at the
 *      root plus the declared scope paths only
 *   3. identify the licence from the text at that commit and gate it
 *   4. record commit date, scope paths present, file counts, licence hashes
 * The answer is targets.verified.json: the pinned list the harvester reads.
 */

::class P42hTargets public

::method module_version class
  return "0.1-dev4"
::method module_lastChanged class
  return "2026-12-23"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose manifest licence hasher logging workDir tagCache
  use strict arg manifest, logging, hasher, workDir
  licence = .P42hLicence~new(manifest["licence_policy"])
  tagCache = .table~new
  logging~watch("P42hTargets", "VERIFYALL")
  logging~watch("P42hTargets", "VERIFYONE")

::method verifyAll public
  expose manifest logging
  log = logging~for(self, "VERIFYALL")
  verified = .array~new
  total = manifest["targets"]~items
  n = 0
  do t over manifest["targets"]
    n = n + 1
    log~log(.Log~INFO, "[" || n || "/" || total || "]" t["id"] "<-" t["repo"])
    v = self~verifyOne(t)
    verified~append(v)
    log~log(.Log~INFO, "    " v["id"] "tag=" || v["tag"] "commit=" || v["commit"]~left(12) "date=" || v["commit_date"] "licence=" || v["licence_ids"]~makeString("L", "+") "gate=" || v["gate"] "status=" || v["status"])
  end
  return verified

::method verifyOne public
  expose licence hasher logging workDir
  use strict arg t
  log = logging~for(self, "VERIFYONE")
  v = .directory~new
  do key over t~allIndexes
    v[key] = t[key]
  end
  v["licence_ids"] = .array~new
  v["licence_files"] = .array~new
  v["scope_present"] = .array~new
  v["scope_missing"] = .array~new
  v["tag"] = ""
  v["commit"] = ""
  v["commit_date"] = ""
  v["flags"] = .array~new
  v["gate"] = "UNKNOWN"
  repo = t["repo"]~string
  if repo~left(7) = "estate:" then do
    v["gate"] = "STRUCTURAL"
    v["licence_ids"]~append("estate-owned")
    v["status"] = "ESTATE"
    v["flags"]~append("estate code: pinned by the Autobuild repository commit at harvest time")
    return v
  end
  pin = self~resolvePin(repo, t)
  if pin == .nil then do
    v["status"] = "UNREACHABLE"
    return v
  end
  v["tag"] = pin["tag"]
  v["commit"] = pin["commit"]
  if pin["tag"] = "HEAD" then v["flags"]~append("no stable release tag: pinned to default branch head")
  dir = workDir || "/" || self~slug(repo)
  ok = self~fetchSparse(repo, pin, t["scope"], dir)
  if \ok then do
    v["status"] = "FETCH_FAILED"
    return v
  end
  r = .P42hShell~run("git -C" .P42hShell~q(dir) "log -1 --format=%cs" pin["commit"])
  if r["out"]~items > 0 then v["commit_date"] = r["out"][1]
  if v["commit_date"] \= "" then do
    age = self~ageMonths(v["commit_date"])
    if age > 24 then v["flags"]~append("release commit is" age "months old (maintenance check C6)")
  end
  /* licence files at the repository root */
  r = .P42hShell~run("ls -1" .P42hShell~q(dir))
  ids = .array~new
  seen = .set~new
  do name over r["out"]
    up = name~upper
    isLicence = .false
    if up~pos("LICEN") > 0 then isLicence = .true
    if up~left(7) = "COPYING" then isLicence = .true
    if up~left(9) = "COPYRIGHT" then isLicence = .true
    if up~left(6) = "NOTICE" then isLicence = .true
    if up~left(3) = "CPL" then isLicence = .true
    if \isLicence then iterate
    if .P42hShell~run("test -f" .P42hShell~q(dir || "/" || name))["rc"] \= 0 then iterate
    text = .P42hShell~readText(dir || "/" || name)
    if text == .nil then iterate
    found = licence~identify(text)
    entry = .directory~new
    entry["file"] = name
    entry["sha256"] = hasher~sha256(text)
    entry["ids"] = found["ids"]
    entry["evidence"] = found["evidence"]
    v["licence_files"]~append(entry)
    do id over found["ids"]
      if seen~hasIndex(id) then iterate
      seen~put(id)
      ids~append(id)
    end
  end
  /* some projects keep the licence only in a source header (lua.h style) */
  if ids~items = 0 then v["flags"]~append("no root licence file identified")
  v["licence_ids"] = ids
  g = licence~gate(ids, t["expect"])
  v["gate"] = g["class"]
  v["gate_reason"] = g["reason"]
  if \self~sameSet(ids, t["expect"]) then v["flags"]~append("identified licence differs from expected" t["expect"]~makeString("L", "+"))
  /* scope paths and per-language file counts */
  fileCount = 0
  do p over t["scope"]
    path = dir || "/" || p
    s = .P42hShell~run("test -e" .P42hShell~q(path) "&& find" .P42hShell~q(path) "-type f | wc -l")
    if s["rc"] = 0 then do
      v["scope_present"]~append(p)
      if s["out"]~items > 0 then fileCount = fileCount + s["out"][1]~strip
    end
    else v["scope_missing"]~append(p)
  end
  v["scope_files"] = fileCount
  select
    when t~hasIndex("excluded") then v["status"] = "EXCLUDED"
    when v["gate"] = "STRUCTURAL" then do
      if v["scope_missing"]~items = 0 then v["status"] = "PINNED"
      else v["status"] = "PINNED_PARTIAL_SCOPE"
    end
    otherwise v["status"] = "HELD_" || v["gate"]
  end
  return v

/* Check out one verified target at its pinned commit and prove the working
 * tree is that commit.  Used by the harvester; never moves the pin. */
::method checkout public
  use strict arg v, dir, support = (.array~new)
  pin = .directory~new
  pin["commit"] = v["commit"]
  /* dev4: paths the parser needs beside the scope (headers); they are
   * checked out, never harvested */
  wanted = .array~new
  do p over v["scope"]
    wanted~append(p)
  end
  do p over support
    wanted~append(p)
  end
  if \self~fetchSparse(v["repo"], pin, wanted, dir) then return .false
  r = .P42hShell~run("git -C" .P42hShell~q(dir) "rev-parse HEAD")
  if r["out"]~items = 0 then return .false
  return r["out"][1]~strip == v["commit"]~string

/* newest stable tag (numeric version order) and its peeled commit */
::method resolvePin private
  expose tagCache
  use strict arg repo, t
  match = ""
  if t~hasIndex("tag_match") then match = t["tag_match"]~string
  key = repo || "|" || match
  if tagCache~hasIndex(key) then return tagCache[key]
  r = .P42hShell~run("git ls-remote --tags" .P42hShell~q(repo))
  if r["rc"] \= 0 then return .nil
  commits = .table~new
  best = ""
  bestKey = ""
  other = ""
  otherKey = ""
  do line over r["out"]
    parse var line sha "09"x ref
    if ref~left(10) \= "refs/tags/" then iterate
    tag = ref~substr(11)
    peeled = .false
    if tag~right(3) = "^{}" then do
      tag = tag~left(tag~length - 3)
      peeled = .true
    end
    if peeled then commits[tag] = sha
    else do
      if \commits~hasIndex(tag) then commits[tag] = sha
    end
    if \self~stableTag(tag, match) then iterate
    vk = self~versionKey(tag)
    if vk == "" then iterate
    shaped = self~releaseShaped(tag, match)
    if shaped then do
      if bestKey == "" then do
        best = tag
        bestKey = vk
      end
      else do
        if vk >> bestKey then do
          best = tag
          bestKey = vk
        end
      end
    end
    else do
      if otherKey == "" then do
        other = tag
        otherKey = vk
      end
      else do
        if vk >> otherKey then do
          other = tag
          otherKey = vk
        end
      end
    end
  end
  if best == "" then best = other
  pin = .directory~new
  if best \= "" then do
    pin["tag"] = best
    pin["commit"] = commits[best]
    pin["ref"] = "refs/tags/" || best
  end
  else do
    h = .P42hShell~run("git ls-remote" .P42hShell~q(repo) "HEAD")
    if h["out"]~items = 0 then return .nil
    parse value h["out"][1] with sha "09"x .
    pin["tag"] = "HEAD"
    pin["commit"] = sha
    pin["ref"] = "HEAD"
  end
  tagCache[key] = pin
  return pin

::method stableTag private
  use strict arg tag, match
  if match \= "" then do
    if tag~left(match~length) \== match then return .false
  end
  low = tag~lower
  bad = "rc alpha beta dev pre preview snapshot nightly test candidate init -m0 -m1 -int milestone"
  do w over bad~makeArray(" ")
    if low~pos(w) > 0 then return .false
  end
  /* 3.15.0a1 / 3.15.0b2 style pre-releases */
  do i = 2 to low~length - 1
    c = low~substr(i, 1)
    if c = "a" | c = "b" then do
      prev = low~substr(i - 1, 1)
      nxt = low~substr(i + 1, 1)
      if datatype(prev, "W") then do
        if datatype(nxt, "W") then return .false
      end
    end
  end
  if low~verify("0123456789") = 0 then return .false
  if low~verify("0123456789", "M") = 0 then return .false
  return .true

/* v1.2.3 / 1.2.3 / <tag_match>1.2.3: a release tag rather than a dated
 * or named tag such as twitter-20100825 */
::method releaseShaped private
  use strict arg tag, match
  t = tag
  if match \= "" then t = t~substr(match~length + 1)
  if t~left(1)~lower = "v" then t = t~substr(2)
  if t == "" then return .false
  if \datatype(t~left(1), "W") then return .false
  first = t
  p = first~verify("0123456789")
  if p > 0 then first = first~left(p - 1)
  if first~length > 4 then return .false
  return .true

/* digit groups, each left-padded to 8, joined: comparable with >> */
::method versionKey private
  use strict arg tag
  key = ""
  digits = ""
  groups = 0
  do i = 1 to tag~length + 1
    c = tag~substr(i, 1)
    if c \= "" then do
      if datatype(c, "W") then do
        digits = digits || c
        iterate
      end
    end
    if digits \= "" then do
      key = key || digits~right(8, "0")
      groups = groups + 1
      digits = ""
    end
  end
  if groups = 0 then return ""
  return key~left(48, "0")

::method fetchSparse private
  use strict arg repo, pin, scope, dir
  .P42hShell~run("rm -rf" .P42hShell~q(dir))
  q = .P42hShell~q(dir)
  steps = .array~new
  steps~append("git init -q" q)
  steps~append("git -C" q "remote add origin" .P42hShell~q(repo))
  steps~append("git -C" q "config core.sparseCheckout true")
  /* every root-level file (licence names vary: License, CPLv1.0.txt ...),
   * no root directories, then the declared scope */
  patterns = .P42hShell~q("/*") .P42hShell~q("!/*/")
  do p over scope
    patterns = patterns .P42hShell~q("/" || p~string)
  end
  steps~append("git -C" q "sparse-checkout set --no-cone" patterns)
  steps~append("git -C" q "fetch -q --depth 1 --filter=blob:none origin" pin["commit"])
  steps~append("git -C" q "checkout -q FETCH_HEAD")
  do cmd over steps
    r = .P42hShell~run(cmd)
    if r["rc"] \= 0 then do
      say "    fetch step failed rc=" || r["rc"] || ":" cmd
      do e over r["err"]
        say "      " e
      end
      return .false
    end
  end
  return .true

::method slug private
  use strict arg repo
  s = repo~changeStr("https://github.com/", "")
  return s~translate("__", "/:")

::method sameSet private
  use strict arg a, b
  if a~items \= b~items then return .false
  do x over a
    hit = .false
    do y over b
      if y~string = x~string then hit = .true
    end
    if \hit then return .false
  end
  return .true

::method ageMonths private
  use strict arg isoDate
  parse var isoDate y "-" m "-" .
  if \datatype(y, "W") then return 0
  if \datatype(m, "W") then return 0
  ny = left(date("S"), 4)
  nm = substr(date("S"), 5, 2)
  return (ny - y) * 12 + (nm - m)

::requires "P42hSupport.cls"
::requires "P42hLicence.cls"
::requires "LoggingCore.cls"

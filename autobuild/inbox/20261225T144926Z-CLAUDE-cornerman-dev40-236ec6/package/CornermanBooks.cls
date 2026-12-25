/* CornermanBooks.cls -- dev11: the operator's tool to check and sign the two
 * books Tom keeps on each node, zone.book (dev8/dev9) and services.book
 * (dev10), with zone.key.
 *
 *  Architecture: Tom Dyer (zone.book and services.book are Tom's, signed
 *                with zone.key; 8 Dec 2026 12:52: continue, an operator
 *                tool to sign both books).
 *  Code:         Claude (Opus 5.5), 2026-12-08
 *  Expectations: tests/books/expected.txt BK01-BK16 (REQ-00008733)
 *  Kit:          CmZoneFile and CmServiceBook (the loaders the service uses),
 *                CmZoneFile~sign (HMAC-SHA-512), oorexx_logging_v0.7 through
 *                FactGuardProgressTarget, stat(1) for the key file's mode.
 *
 *  rexx cornerman.rex book check zone|services|plugins [--config FILE]
 *  rexx cornerman.rex book sign zone|services|plugins DRAFT [--accept-refusals] [--config FILE]
 *  rexx cornerman.rex book draft plugins [--config FILE]
 *
 *  dev24 (Claude (Fable 5.2), 2026-12-21; BP01-BP08, REQ-00013727): plugins.book,
 *  signed with the same zone.key (Tom, 21 Dec 2026 15:11). Before signing, each
 *  PLUGIN line is held against the manifest in the plugins folder, with the
 *  loader's own checks (CmPluginBook, CmPluginManifest, the pinned files).
 *  "book draft plugins" prints a draft from the folder; it reads no key and
 *  writes nothing.
 *
 *  Rules:
 *   - zone.key is read to sign or verify, never made, copied, printed,
 *     logged or written. There is no command that makes it.
 *   - what is signed is checked by the service's own loader reading the
 *     written file: the tool accepts exactly what the service will load.
 *   - the live book is replaced by rename only after the new one verifies,
 *     and is kept as <book>.prev.<UTC yyyymmddThhmmssZ>. A refusal writes
 *     nothing (a .new file is removed) and leaves the live book as it was.
 *   - the service reads both books at start: a signed book needs a restart.
 *  Every line the tool prints starts "book <kind> "; the same lines, and the
 *  draft's line count and SHA-256, go to <logs>/cornerman-books.log.
 */

::requires "CornermanServices.cls"
::requires "CornermanZones.cls"
::requires "FactGuardLog.cls"
::requires "LoggingCore.cls"
::requires "CornermanFs.cls"
::requires "CornermanPlugins.cls"
::requires "CornermanAllowance.cls"

::class CmBookTool public
::constant module_version "0.1-dev33"
::constant module_lastChanged "2026-12-23"
::attribute out get            /* the lines to print */
::attribute draftLines get     /* dev24: what "book draft plugins" prints */
::attribute exitCode get

::method init
  expose secrets logDir out exitCode log pluginsDir draftLines
  use strict arg cfg, echo = .true
  sep = .File~separator
  secrets = cfg~SECRETS
  draftLines = .array~new
  pluginsDir = ""
  if cfg~ROOT \== .nil then pluginsDir = cfg~ROOT || sep || "plugins"
  if cfg~PLUGINS \== .nil then pluginsDir = cfg~PLUGINS
  logDir = cfg~LOGS
  if secrets == .nil then secrets = ""
  if logDir == .nil | logDir = "" then logDir = secrets
  out = .array~new
  exitCode = 0
  fsOk = .CmFs~makeDirs(logDir)
  books = .LogService~new("cornerman-books")
  target = .FactGuardProgressTarget~new("file", logDir || sep || "cornerman-books.log", echo)
  books~addTarget(target)
  books~addRule(.LogRule~new("cm-books", "cornerman-books", self~class~id~upper, "LOGLINE", .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("file"), .nil))
  log = books~loggerFor(self, "LOGLINE")

::method logLine
  expose log
  use strict arg text
  log~log(.Log~INFO, text)

::method say
  /* a result line: printed by the command and logged */
  expose out
  use strict arg text
  out~append(text)
  self~logLine(text)

::method refuse
  expose exitCode
  use strict arg kind, text
  self~say("book" kind "REFUSED" text)
  exitCode = 1
  return exitCode

::method keyFile
  expose secrets
  return secrets || .File~separator || "zone.key"

::method bookFile
  expose secrets
  use strict arg kind
  return secrets || .File~separator || kind || ".book"

::method keyProblem
  /* "" when zone.key may be used; else NO_KEY or KEY_MODE (BK13) */
  f = self~keyFile
  if \.File~new(f)~exists then return "NO_KEY no zone.key in the secrets directory"
  if .File~new(f)~length = 0 then return "NO_KEY zone.key is empty"
  m = .CmFs~modeOf(f)
  if m == "?" then return "KEY_MODE the mode of zone.key cannot be read"
  if m~right(2) \== "00" then return "KEY_MODE zone.key is readable by group or others (mode" m || "); chmod 600 it"
  return ""

/* ------------------------------------------------------------------ */
::method check
  expose exitCode
  use strict arg kind
  kind = kind~lower
  self~logLine("book check" kind)
  if wordpos(kind, "zone services plugins wlu") = 0 then return self~refuse(kind, "USAGE the book is zone, services, plugins or wlu")
  why = self~keyProblem
  if why <> "" then return self~refuse(kind, why)
  if kind = "plugins" then return self~checkPlugins
  if kind = "wlu" then return self~checkWlu
  if \.File~new(self~bookFile(kind))~exists then return self~refuse(kind, "NO_BOOK no" kind || ".book in the secrets directory")
  z = .CmZoneFile~new(self~bookFile("zone"), self~keyFile)
  if kind = "zone" then do
    if \z~ok then return self~refuse(kind, z~problem)
    self~say("book zone OK digest" z~digest~left(16))
    self~say("book zone" self~zoneSummary(self~bookFile("zone"), z))
    return exitCode
  end
  if \z~ok then return self~refuse(kind, "ZONE_BOOK_UNSOUND" z~problem)
  s = .CmServiceBook~new(self~bookFile("services"), self~keyFile, z)
  if \s~ok then return self~refuse(kind, s~problem)
  if s~refused~items > 0 then do
    do r over s~refused
      self~refuse(kind, r)
    end
    return exitCode
  end
  self~say("book services OK digest" s~digest~left(16))
  self~say("book services deployments" s~deployments~items "refused 0")
  return exitCode

::method zoneSummary
  /* counts, THIS, the earliest endpoint expiry (BK01) */
  use strict arg file, z
  numeric digits 20
  counts = .directory~new
  do k over .array~of("ZONE", "ROLE", "DOMAIN", "MODEL", "ENDPOINT")
    counts[k] = 0
  end
  earliest = ""
  do e over self~endpointLines(file)
    if earliest = "" then earliest = e[2]
    else if e[2] < earliest then earliest = e[2]
  end
  do l over self~bodyOf(file)
    k = l~strip~word(1)~upper
    if counts~hasIndex(k) then counts[k] = counts[k] + 1
  end
  text = "zones" counts~ZONE "roles" counts~ROLE "domains" counts~DOMAIN "models" counts~MODEL "endpoints" counts~ENDPOINT
  text = text "this" z~this~NODE "zone" z~this~ZONE
  if earliest <> "" then text = text "earliest expiry" .DateTime~fromTicks(earliest)~utcIsoDate~left(10)
  return text

::method bodyOf
  /* a signed book's lines without its MAC line */
  use strict arg file
  lines = .stream~new(file)~arrayIn
  call stream file, "c", "close"
  do while lines~items > 0
    if lines[lines~items]~strip <> "" then leave
    lines~delete(lines~items)
  end
  if lines~items > 0 then if lines[lines~items]~word(1) = "MAC" then lines~delete(lines~items)
  return lines

::method endpointLines
  /* each ENDPOINT line as (id, expiry), parsed as CmZoneFile parses it */
  use strict arg file
  numeric digits 20
  res = .array~new
  do l over self~bodyOf(file)
    l = l~strip
    if l~word(1) \== "ENDPOINT" then iterate
    parse var l . id rest
    exp = ""
    do w over rest~space~makeArray(" ")
      if datatype(w, "W") then do
        exp = w
        leave
      end
    end
    if exp <> "" then res~append(.array~of(id, exp))
  end
  return res

/* ------------------------------------------------------------------ */
::method sign
  expose exitCode
  use strict arg kind, draft, acceptRefusals = .false
  numeric digits 20
  kind = kind~lower
  self~logLine("book sign" kind "draft" draft "accept-refusals" acceptRefusals)
  if wordpos(kind, "zone services plugins wlu") = 0 then return self~refuse(kind, "USAGE the book is zone, services, plugins or wlu")
  why = self~keyProblem
  if why <> "" then return self~refuse(kind, why)
  if \.File~new(draft)~exists then return self~refuse(kind, "NO_DRAFT" draft)

  /* the draft: LF lines, CR dropped, no control characters (BK05, BK06) */
  s = .stream~new(draft)
  raw = s~charIn(1, s~chars)
  s~close
  body = .array~new
  n = 0
  do l over raw~makeArray("0a"x)
    n = n + 1
    if l~right(1) == "0d"x then l = l~left(l~length - 1)
    do i = 1 to l~length
      c = l~subchar(i)~c2d
      if c < 32 | c = 127 then return self~refuse(kind, "DRAFT_CHARACTER line" n "column" i "holds control character" c)
    end
    body~append(l)
  end
  do while body~items > 0
    if body[body~items]~strip <> "" then leave
    body~delete(body~items)
  end
  if body~items > 0 then if body[body~items]~word(1) = "MAC" then do
    body~delete(body~items)
    self~say("book" kind "NOTE the draft's MAC line was dropped and the body signed afresh")
    do while body~items > 0
      if body[body~items]~strip <> "" then leave
      body~delete(body~items)
    end
  end
  if body~items = 0 then return self~refuse(kind, "DRAFT_EMPTY")
  self~logLine("book sign" kind "draft lines" body~items "sha256" .SHA256~new(body~makeString("L", "0a"x))~digest~lower)

  if kind = "plugins" then return self~signPlugins(body, acceptRefusals)
  if kind = "wlu" then return self~signWlu(body)

  live = self~bookFile(kind)
  newFile = live || ".new"
  liveZone = .CmZoneFile~new(self~bookFile("zone"), self~keyFile)

  /* before writing: what the draft's own lines show (BK12) */
  if kind = "services" then do
    if \liveZone~ok then return self~refuse(kind, "ZONE_BOOK_UNSOUND" liveZone~problem)
    seen = .table~new
    evid = .array~new
    do l over body
      w1 = l~strip~word(1)
      if w1 \== "DEPLOYMENT" & w1 \== "EVIDENCE" then iterate
      d = .CmServiceBook~pairs(l~strip~subword(2))
      if w1 = "DEPLOYMENT" then do
        if seen~hasIndex(d["id"]) then return self~refuse(kind, "DUPLICATE_ID" d["id"])
        seen[d["id"]] = .true
      end
      else evid~append(d)
    end
    do e over evid
      if \seen~hasIndex(e["id"]) then self~say("book services WARNING ORPHAN_EVIDENCE" e["id"])
      if e["expires"] \== .nil then if datatype(e["expires"], "W") then if e["expires"] <= .DateTime~new~ticks then self~say("book services WARNING EVIDENCE_EXPIRED" e["id"])
    end
  end

  /* write, sign, and have the service's loader read what was written */
  oldDigest = "none"
  if .File~new(live)~exists then do
    if kind = "zone" then do
      if liveZone~ok then oldDigest = liveZone~digest~left(16)
      else oldDigest = "unsound"
    end
    else do
      if liveZone~ok then do
        old = .CmServiceBook~new(live, self~keyFile, liveZone)
        if old~ok then oldDigest = old~digest~left(16)
        else oldDigest = "unsound"
      end
      else oldDigest = "unsound"
    end
  end
  self~writeSigned(newFile, body)
  if kind = "zone" then do
    z = .CmZoneFile~new(newFile, self~keyFile)
    if \z~ok then return self~drop(newFile, kind, z~problem)
    do id over .array~of(z~this~NODE, z~this~PROVIDER, z~this~WORKSPACE, z~this~ROUTE)
      if z~book~endpoint(id)~expired then return self~drop(newFile, kind, "THIS_EXPIRED" id)
    end
    do e over self~endpointLines(newFile)
      if e[2] <= .DateTime~new~ticks then self~say("book zone WARNING EXPIRED" e[1])
    end
    /* the live services book, read with the new zone book (BK09) */
    sf = self~bookFile("services")
    if .File~new(sf)~exists then do
      before = .table~new
      if liveZone~ok then do
        sOld = .CmServiceBook~new(sf, self~keyFile, liveZone)
        if sOld~ok then do r over sOld~refused
          before[r~word(1)] = .true
        end
      end
      sNew = .CmServiceBook~new(sf, self~keyFile, z)
      broken = .array~new
      if sNew~ok then do r over sNew~refused
        if \before~hasIndex(r~word(1)) then broken~append(r)
      end
      if broken~items > 0 then do
        if \acceptRefusals then do
          do r over broken
            self~say("book zone REFUSED SERVICES_WOULD_BREAK" r)
          end
          return self~drop(newFile, kind, "")
        end
        do r over broken
          self~say("book zone WARNING SERVICES_DROPPED" r)
        end
      end
    end
    newDigest = z~digest~left(16)
    extra = "this" z~this~NODE "zone" z~this~ZONE
  end
  else do
    sb = .CmServiceBook~new(newFile, self~keyFile, liveZone)
    if \sb~ok then return self~drop(newFile, kind, sb~problem)
    if sb~refused~items > 0 then do
      if \acceptRefusals then do
        do r over sb~refused
          self~say("book services REFUSED BOOK_REFUSES" r)
        end
        return self~drop(newFile, kind, "")
      end
      do r over sb~refused
        self~say("book services WARNING BOOK_REFUSES" r)
      end
    end
    newDigest = sb~digest~left(16)
    extra = "deployments" sb~deployments~items
  end

  /* swap: the live book kept as .prev.<UTC stamp>, then the new one in */
  kept = ""
  if .File~new(live)~exists then do
    kept = self~prevName(live)
    if \.File~new(live)~renameTo(.File~new(kept)) then return self~drop(newFile, kind, "SWAP_FAILED the live book could not be kept as" filespec("name", kept))
  end
  if \.File~new(newFile)~renameTo(.File~new(live)) then do
    if kept <> "" then x = .File~new(kept)~renameTo(.File~new(live))
    return self~drop(newFile, kind, "SWAP_FAILED the new book could not be moved into place")
  end
  self~say("book" kind "SIGNED digest" newDigest "was" oldDigest extra)
  if kept <> "" then self~say("book" kind "KEPT" filespec("name", kept))
  self~say("book" kind "RESTART the service reads" kind || ".book at start; after a restart it logs" kind "book" newDigest)
  return exitCode

/* ---- dev24: plugins.book (BP01-BP08) -------------------------------- */
::method manifestFile private
  expose pluginsDir
  use strict arg dir
  sep = .File~separator
  return pluginsDir || sep || dir || sep || "cornerman.plugin.json"

::method entryProblem private
  /* "" when the service would admit this book line's manifest; else a
     code and the loader's own reason (the checks of the loader's pass 1) */
  use strict arg e
  f = self~manifestFile(e["dir"])
  if \.File~new(f)~exists then return "NO_MANIFEST" e["id"] "no cornerman.plugin.json in plugins folder" e["dir"]
  m = .CmPluginManifest~new(f)
  if m~sha256 \== e["manifest"]~lower then return "MANIFEST_MISMATCH" e["id"] "the manifest's sha256" m~sha256~left(16) "differs from the line's" e["manifest"]~left(16)
  if \m~ok then return "MANIFEST_REFUSED" e["id"] m~problem
  if m~id \== e["id"] then return "MANIFEST_REFUSED" e["id"] "the manifest's id is" m~id
  if m~version \== e["version"] then return "MANIFEST_REFUSED" e["id"] "the manifest's version" m~version "is not the line's" e["version"]
  why = .CmPluginRegistry~packageProblem(m)
  if why \== "" then return "MANIFEST_REFUSED" e["id"] why
  return ""

::method checkPlugins private
  expose exitCode
  kind = "plugins"
  if \.File~new(self~bookFile(kind))~exists then return self~refuse(kind, "NO_BOOK no plugins.book in the secrets directory")
  b = .CmPluginBook~new(self~bookFile(kind), self~keyFile)
  if \b~ok then return self~refuse(kind, b~problem)
  self~say("book plugins OK digest" b~digest~left(16))
  self~say("book plugins count" b~entries~items)
  do e over b~entries
    why = self~entryProblem(e)
    if why == "" then self~say("book plugins PLUGIN" e["id"] "version" e["version"] "default" e["default"] "manifest MATCH")
    else do
      self~say("book plugins PLUGIN" e["id"] "version" e["version"] "default" e["default"] "manifest" why~word(1))
      self~refuse(kind, why)
    end
  end
  return exitCode

::method signPlugins private
  expose exitCode
  use strict arg body, acceptRefusals
  kind = "plugins"
  live = self~bookFile(kind)
  newFile = live || ".new"
  oldDigest = "none"
  if .File~new(live)~exists then do
    old = .CmPluginBook~new(live, self~keyFile)
    if old~ok then oldDigest = old~digest~left(16)
    else oldDigest = "unsound"
  end
  self~writeSigned(newFile, body)
  b = .CmPluginBook~new(newFile, self~keyFile)
  if \b~ok then return self~drop(newFile, kind, b~problem)
  bad = .array~new
  do e over b~entries
    why = self~entryProblem(e)
    if why \== "" then bad~append(why)
  end
  if bad~items > 0 then do
    if \acceptRefusals then do
      do w over bad
        self~say("book plugins REFUSED" w)
      end
      return self~drop(newFile, kind, "")
    end
    do w over bad
      self~say("book plugins WARNING" w)
    end
  end
  kept = ""
  if .File~new(live)~exists then do
    kept = self~prevName(live)
    if \.File~new(live)~renameTo(.File~new(kept)) then return self~drop(newFile, kind, "SWAP_FAILED the live book could not be kept as" filespec("name", kept))
  end
  if \.File~new(newFile)~renameTo(.File~new(live)) then do
    if kept <> "" then x = .File~new(kept)~renameTo(.File~new(live))
    return self~drop(newFile, kind, "SWAP_FAILED the new book could not be moved into place")
  end
  self~say("book plugins SIGNED digest" b~digest~left(16) "was" oldDigest "plugins" b~entries~items)
  if kept <> "" then self~say("book plugins KEPT" filespec("name", kept))
  self~say("book plugins RESTART the service reads plugins.book at start; after a restart it logs plugins: loaded" b~entries~items - bad~items)
  return exitCode

/* ---- dev33: wlu.book (AL02) ---- */
::method wluLine private
  use strict arg b
  return "card" b~cardId b~cardVersion "monthly" .WLUUnits~format(b~monthlyMicro) "WLU rated facts" b~rated~items

::method checkWlu private
  expose exitCode
  if \.File~new(self~bookFile("wlu"))~exists then return self~refuse("wlu", "NO_BOOK no wlu.book in the secrets directory")
  b = .CmWluBook~new(self~bookFile("wlu"), self~keyFile)
  if \b~ok then return self~refuse("wlu", b~problem)
  self~say("book wlu OK digest" b~digest~left(16))
  self~say("book wlu" self~wluLine(b))
  return exitCode

::method signWlu private
  expose exitCode
  use strict arg body
  live = self~bookFile("wlu")
  newFile = live || ".new"
  oldDigest = "none"
  if .File~new(live)~exists then do
    old = .CmWluBook~new(live, self~keyFile)
    if old~ok then oldDigest = old~digest~left(16)
    else oldDigest = "unsound"
  end
  self~writeSigned(newFile, body)
  b = .CmWluBook~new(newFile, self~keyFile)
  if \b~ok then return self~drop(newFile, "wlu", b~problem)
  kept = ""
  if .File~new(live)~exists then do
    kept = self~prevName(live)
    if \.File~new(live)~renameTo(.File~new(kept)) then return self~drop(newFile, "wlu", "SWAP_FAILED the live book could not be kept as" filespec("name", kept))
  end
  if \.File~new(newFile)~renameTo(.File~new(live)) then do
    if kept <> "" then x = .File~new(kept)~renameTo(.File~new(live))
    return self~drop(newFile, "wlu", "SWAP_FAILED the new book could not be moved into place")
  end
  self~say("book wlu SIGNED digest" b~digest~left(16) "was" oldDigest self~wluLine(b))
  if kept <> "" then self~say("book wlu KEPT" filespec("name", kept))
  self~say("book wlu RESTART the service reads wlu.book at start; after a restart it logs wlu book" b~digest~left(16))
  return exitCode

::method draft
  /* BP06: a draft from the plugins folder. No key is read and nothing is
     written; the lines are in draftLines for the command to print.       */
  expose exitCode pluginsDir draftLines
  use strict arg kind
  kind = kind~lower
  if kind \== "plugins" then return self~refuse(kind, "USAGE only plugins.book can be drafted from a folder")
  if pluginsDir == "" then return self~refuse(kind, "NO_PLUGINS_DIR the configuration names no plugins folder")
  d = .File~new(pluginsDir)
  if \d~isDirectory then return self~refuse(kind, "NO_PLUGINS_DIR" pluginsDir)
  rows = .array~new
  skipped = 0
  do f over d~listFiles
    if \f~isDirectory then iterate
    mf = self~manifestFile(f~name)
    if \.File~new(mf)~exists then iterate
    m = .CmPluginManifest~new(mf)
    if m~id == "" | m~version == "" | m~id~pos(" ") > 0 | m~version~pos(" ") > 0 | f~name~pos(" ") > 0 then do
      skipped = skipped + 1
      iterate
    end
    rows~append(.array~of(m~id, "PLUGIN id=" || m~id "version=" || m~version "manifest=" || m~sha256 "dir=" || f~name "default=ON"))
  end
  draftLines = .array~of("CORNERMAN-PLUGIN-BOOK 1")
  do r over rows~sortWith(.CmBookRowOrder~new)
    draftLines~append(r[2])
  end
  self~logLine("book draft plugins lines" draftLines~items "skipped" skipped "sha256" .SHA256~new(draftLines~makeString("L", "0a"x))~digest~lower)
  return exitCode

::method writeSigned
  /* body lines and their MAC line, LF ended, mode 600. The key is read
     here, used once, and not kept. */
  use strict arg file, body
  call SysFileDelete file
  k = linein(self~keyFile)~strip
  call stream self~keyFile, "c", "close"
  mac = .CmZoneFile~sign(k, body)
  k = ""
  s = .stream~new(file)
  s~open("write replace")
  do l over body
    s~lineOut(l)
  end
  s~lineOut(mac)
  s~close
  fsOk = .CmFs~setMode(file, "600")
  return

::method drop
  /* a refusal after the .new file was written: it is removed (BK06, BK07) */
  use strict arg file, kind, why
  call SysFileDelete file
  if why <> "" then return self~refuse(kind, why)
  return self~refuse(kind, "nothing signed; the live book is unchanged")

::method prevName
  use strict arg live
  t = .DateTime~new~utcIsoDate
  stamp = t~left(4) || t~substr(6, 2) || t~substr(9, 2) || "T" || t~substr(12, 2) || t~substr(15, 2) || t~substr(18, 2) || "Z"
  name = live || ".prev." || stamp
  n = 1
  do while .File~new(name)~exists
    n = n + 1
    name = live || ".prev." || stamp || "-" || n
  end
  return name

/* dev24: draft rows in id order */
::class CmBookRowOrder
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-21"
::method compare
  use strict arg a, b
  if a[1] << b[1] then return -1
  if a[1] >> b[1] then return 1
  return 0

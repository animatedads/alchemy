/* CornermanService.cls -- the Cornerman service and the grid contracts
 *
 *  Architecture: Tom Dyer
 *  Contracts:    C1-C12 from cornerman_infrastructure_brief_v0.1 (the grid
 *                lane, Claude (Opus 5.5), 5 Dec 2026)
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-05
 *
 *  C1  one state root: <root>/SCHEMA, accounts.sqlite, vault.sqlite,
 *      tenants/<tenant>/ (slot store, quotes, session folders)
 *  C2  secrets outside it: <secrets>/vault.key, <secrets>/session.key
 *  C3  snapshot(dest): a write lock, SQLite copied with VACUUM INTO, text
 *      files copied, MANIFEST (schema, software, epoch, UTC, SHA-256 per
 *      file) verified, then one tar.gz
 *  C4  restore(snapshot, [into]): manifest verified first, newer schema
 *      refused, restored beside the root and swapped whole
 *  C5  role file "role=MAIN epoch=N main=NODE": only MAIN at its starting
 *      epoch writes; a newer epoch or another main fences this one to SPARE
 *  C6  health(): one key=value line, no secrets
 *  C7  drain(): no new work, stores closed
 *  C9  logging through oorexx_logging to <logs>/cornerman.log: operation,
 *      code and duration; never a key, token, session id, packet or reply
 *  C10 SCHEMA: newer than the software refuses to start; a migration needs
 *      a verified snapshot first
 *  C11 drill(snapshot): restore to scratch, integrity-check every store,
 *      replay one session read-only, verify every vault MAC; PASS or FAIL
 *  C12 version()
 *  C8  (OAuth for MCP clients) comes with the OAuth work.
 */

::requires "SleeperHoldOpinion.cls"
::requires "CornermanSignin.cls"
::requires "FactGuardLog.cls"

/* ------------------------------------------------------------------ */
::class ShCornermanBroker public subclass ShServiceBroker
/* Cornerman's broker: tenant progress logs go to the log directory (C9),
   never into the state root (C1).                                       */
::method init
  expose logDir echoLog bridgeFile seedPkg
  use strict arg storeDir, pkg, servicePkg, vault, transport, clock, bridge, logDir
  self~init:super(storeDir, pkg, servicePkg, vault, transport, clock, bridge)
  echoLog = .false
  bridgeFile = bridge
  seedPkg = pkg
  if seedPkg~right(1) <> .File~separator then seedPkg = seedPkg || .File~separator

::method openSlots private
  expose logDir echoLog bridgeFile seedPkg
  use strict arg tenant
  d = self~tenantDir(tenant)
  isNew = \.File~new(d || "slots.sqlite")~exists
  slots = .ShSlots~new(d || "slots.sqlite", logDir || .File~separator || "slots.log", echoLog, bridgeFile)
  if isNew then slots~seed(seedPkg)
  return slots

/* ------------------------------------------------------------------ */
::class ShCornerman public
::constant VERSION "0.1-dev2"
::constant SCHEMA 1
::attribute root get
::attribute startCode get
::attribute role get
::attribute epoch get
::attribute state get
::attribute signin get
::attribute broker get
::attribute vault get
::attribute lastSnapshotUtc get
::attribute lastSnapshotOk get

::method versionLine class
  return "cornerman" .ShCornerman~VERSION

::method readConfig class
  /* key=value lines; # comments */
  use strict arg file
  cfg = .directory~new
  do line over .stream~new(file)~arrayIn
    if line~strip = "" | line~strip~left(1) = "#" then iterate
    parse var line k "=" v
    cfg[k~strip~upper] = v~strip
  end
  return cfg

::method provisionSecrets class
  /* tests and first install only: on the estate Tom provisions secrets */
  use strict arg dir
  address system "mkdir -p '"dir"'"
  .ShKeyVault~writeMasterFile(dir || "/vault.key")
  .ShKeyVault~writeMasterFile(dir || "/session.key")
  return .true

::method init
  expose cfg root secrets logDir roleFile node startCode role epoch state signin broker vault logService log lastSnapshotUtc lastSnapshotOk clock mailer transport
  use strict arg cfg, mailer, transport, clock = (.ShClock~new)
  sep = .File~separator
  root = cfg~ROOT
  secrets = cfg~SECRETS
  logDir = cfg~LOGS
  roleFile = cfg~ROLEFILE
  node = cfg~NODE
  state = "RUNNING"
  lastSnapshotUtc = ""
  lastSnapshotOk = "no"
  address system "mkdir -p '"logDir"'"
  logService = .LogService~new("cornerman")
  target = .FactGuardProgressTarget~new("file", logDir || sep || "cornerman.log", .false)
  logService~addTarget(target)
  n = 0
  do pair over .array~of(.array~of("SHCORNERMAN", "LOGLINE"), .array~of("SHSIGNIN", "NOTE"))
    n = n + 1
    logService~addRule(.LogRule~new("cm-" || n, "cornerman", pair[1], pair[2], .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("file"), .nil))
  end
  log = logService~loggerFor(self, "LOGLINE")
  /* C10: a newer schema than this software refuses to start */
  if .File~new(root || sep || "SCHEMA")~exists then do
    have = .stream~new(root || sep || "SCHEMA")~lineIn~strip
    if have > self~SCHEMA then do
      startCode = "SCHEMA_NEWER"
      self~logLine("start SCHEMA_NEWER schema" have "software" self~SCHEMA)
      return
    end
  end
  else do
    tdir = root || sep || "tenants"
    address system "mkdir -p '"tdir"'"
    call writeText root || sep || "SCHEMA", self~SCHEMA
  end
  r = self~readRole
  role = r~ROLE
  epoch = r~EPOCH
  if role = "MAIN" & r~MAIN <> node then role = "SPARE"
  self~openStores
  startCode = "OK"
  self~logLine("start OK role" role "epoch" epoch "version" self~VERSION)

::method openStores private
  expose root secrets logDir signin broker vault logService mailer transport clock cfg
  sep = .File~separator
  vault = .ShKeyVault~new(root || sep || "vault.sqlite", .ShKeyVault~masterFromFile(secrets || sep || "vault.key"))
  signin = .ShSignin~new(root || sep || "accounts.sqlite", mailer, clock, .nil)
  signin~log = logService~loggerFor(signin, "NOTE")
  broker = .ShCornermanBroker~new(root || sep || "tenants", cfg~HOLDPKG, cfg~SERVICEPKG, vault, transport, clock, cfg~BRIDGE, logDir)

::method closeStores private
  expose signin vault
  if signin \== .nil then signin~close
  if vault \== .nil then vault~close
  signin = .nil
  vault = .nil

::method logLine
  expose log
  use strict arg text
  log~log(.Log~INFO, text)

::method readRole
  expose roleFile
  out = .directory~new
  out~ROLE = "SPARE"
  out~EPOCH = 0
  out~MAIN = ""
  if \.File~new(roleFile)~exists then return out
  line = .stream~new(roleFile)~lineIn
  do w over line~makeArray(" ")
    parse var w k "=" v
    select
      when k~upper = "ROLE" then out~ROLE = v~upper
      when k~upper = "EPOCH" then out~EPOCH = v
      when k~upper = "MAIN" then out~MAIN = v
      otherwise nop
    end
  end
  return out

::method lockFile private
  expose root
  return root || .File~separator || ".snapshot.lock"

::method holdLock
  call writeText self~lockFile, "snapshot"
  return .true

::method releaseLock
  call SysFileDelete self~lockFile
  return .true

::method gate private
  /* answers "" when the call may proceed, else a failure code */
  expose startCode state role epoch node
  use strict arg isWrite
  if startCode <> "OK" then return startCode
  if state = "DRAINING" then return "DRAINING"
  if role <> "MAIN" then return "STANDBY"
  if \isWrite then return ""
  if .File~new(self~lockFile)~exists then return "BUSY_SNAPSHOT"
  r = self~readRole
  if r~EPOCH > epoch | r~MAIN <> node | r~ROLE <> "MAIN" then do
    role = "SPARE"
    self~logLine("fenced: role file epoch" r~EPOCH "main" r~MAIN "; this node drops to SPARE")
    return "FENCED"
  end
  return ""

::method isWrite class
  use strict arg operation
  return wordpos(operation~upper, "SLEEPERHOLD.HOLD.CHECK SLEEPERHOLD.SLOT.STORE SLEEPERHOLD.OPINION.PREPARE SLEEPERHOLD.OPINION.SEND") > 0

/* An MCP or web call on behalf of a signed-in session. */
::method dispatch
  expose signin broker
  use strict arg operation, args, sessionId
  numeric digits 20
  t0 = .DateTime~new~fullDate
  code = self~gate(.ShCornerman~isWrite(operation))
  if code <> "" then do
    self~logLine("call" operation~lower "refused" code)
    return .WireUIResult~failure(code, self~explain(code))
  end
  acc = signin~resolve(sessionId)
  if acc == .nil then do
    self~logLine("call" operation~lower "refused UNAUTHENTICATED")
    return .WireUIResult~failure("UNAUTHENTICATED", "sign in first")
  end
  r = broker~dispatch(operation, args, acc~TENANT)
  ms = (.DateTime~new~fullDate - t0) % 1000
  self~logLine("call" operation~lower "tenant" acc~TENANT "code" r~code "ms" ms)
  return r

/* The user channel for a billed second opinion (never an MCP tool). */
::method confirmOpinion
  expose signin broker
  use strict arg quoteId, sessionId
  code = self~gate(.true)
  if code <> "" then return .WireUIResult~failure(code, self~explain(code))
  acc = signin~resolve(sessionId)
  if acc == .nil then return .WireUIResult~failure("UNAUTHENTICATED", "sign in first")
  r = broker~confirm(quoteId, acc~TENANT, acc~EMAIL)
  self~logLine("confirm tenant" acc~TENANT "code" r~code)
  return r

::method explain private
  use strict arg code
  select
    when code = "STANDBY" then return "this node is the standby; retry shortly"
    when code = "FENCED" then return "this node is no longer the main; retry shortly"
    when code = "DRAINING" then return "the service is stopping; retry shortly"
    when code = "BUSY_SNAPSHOT" then return "a snapshot is in progress; retry in a few seconds"
    when code = "SCHEMA_NEWER" then return "the state is newer than this software"
    otherwise return code
  end

/* ---- C6 health ------------------------------------------------------ */
::method health
  expose root role epoch startCode lastSnapshotUtc lastSnapshotOk state
  tenants = 0
  call SysFileTree root || .File~separator || "tenants" || .File~separator || "*", "t.", "DO"
  if var("t.0") then tenants = t.0
  writable = "no"
  if startCode = "OK" & state = "RUNNING" & role = "MAIN" then if \.File~new(self~lockFile)~exists then writable = "yes"
  snapUtc = lastSnapshotUtc
  if snapUtc = "" then snapUtc = "none"
  return "role=" || role "epoch=" || epoch "version=" || self~VERSION "schema=" || self~SCHEMA "lastSnapshotUtc=" || snapUtc "lastSnapshotOk=" || lastSnapshotOk "tenantCount=" || tenants "writable=" || writable

/* ---- C7 drain ------------------------------------------------------- */
::method drain
  expose state
  state = "DRAINING"
  self~closeStores
  self~logLine("drain: no new work; stores closed")
  return "OK"

::method storesOpen
  expose signin vault
  return signin \== .nil | vault \== .nil

/* ---- C3 snapshot ---------------------------------------------------- */
::method snapshot
  expose root epoch lastSnapshotUtc lastSnapshotOk clock
  use strict arg dest
  numeric digits 20
  t0 = .DateTime~new~fullDate
  sep = .File~separator
  stage = dest || ".staging"
  address system 'rm -rf "'stage'"'
  address system "mkdir -p '"stage"'"
  self~holdLock
  files = .ShCornerman~filesUnder(root)
  list = .array~new
  do rel over files
    if rel = ".snapshot.lock" then iterate
    /* SQLite side files are never copied: VACUUM INTO already holds every
       committed change, and a stale -wal beside the copy would be replayed
       over it on open (found by the drill test G17)                      */
    if rel~right(4) = "-wal" | rel~right(4) = "-shm" | rel~right(8) = "-journal" then iterate
    src = root || sep || rel
    dst = stage || sep || rel
    address system "mkdir -p '"filespec("location", dst)"'"
    if rel~right(7) = ".sqlite" then do
      s = .RexxSqlSqliteSession~open(src)
      r = s~execute("VACUUM INTO '" || dst~changeStr("'", "''") || "'")
      s~close
      if r~status = "ERROR" then do
        self~releaseLock
        lastSnapshotOk = "no"
        self~logLine("snapshot FAILED copying" rel)
        return "FAILED"
      end
    end
    else call copyFile src, dst
    list~append(rel)
  end
  self~releaseLock
  now = clock~now
  m = .array~new
  m~append("cornerman-snapshot 1")
  m~append("schema" self~SCHEMA)
  m~append("software" self~VERSION)
  m~append("epoch" epoch)
  m~append("utc" now~isoDate~left(19) || "Z")
  do rel over list
    m~append(.ShCornerman~fileSha(stage || sep || rel) rel)
  end
  call writeLines stage || sep || "MANIFEST", m
  if .ShCornerman~verifyDir(stage) <> "OK" then do
    lastSnapshotOk = "no"
    self~logLine("snapshot FAILED: manifest does not verify")
    return "FAILED"
  end
  address system 'tar -czf "'dest'" -C "'stage'" .'
  address system 'rm -rf "'stage'"'
  lastSnapshotUtc = now~isoDate~left(19) || "Z"
  lastSnapshotOk = "yes"
  self~logLine("snapshot OK files" list~items "ms" (.DateTime~new~fullDate - t0) % 1000 "bytes" .File~new(dest)~length)
  return "OK"

::method filesUnder class
  /* relative paths of every file under dir */
  use strict arg dir
  sep = .File~separator
  out = .array~new
  call SysFileTree dir || sep || "*", "f.", "FSO"
  do i = 1 to f.0
    out~append(f.i~substr(dir~length + 2))
  end
  return out~sort

::method fileSha class
  use strict arg file
  s = .stream~new(file)
  s~open("read")
  b = s~charIn(1, s~chars)
  s~close
  return .SHA256~new(b)~digest~lower

::method manifest class
  /* the manifest of an unpacked snapshot: directory with header values and FILES (rel -> sha) */
  use strict arg dir
  f = dir || .File~separator || "MANIFEST"
  if \.File~new(f)~exists then return .nil
  m = .directory~new
  m~FILES = .table~new
  do line over .stream~new(f)~arrayIn
    parse var line a b
    if a~length = 64 & a~verify("0123456789abcdef") = 0 then m~FILES[b] = a
    else m[a~upper] = b
  end
  return m

::method verifyDir class
  /* OK when every file is listed with its hash and nothing else is present */
  use strict arg dir
  m = .ShCornerman~manifest(dir)
  if m == .nil then return "BAD_MANIFEST"
  present = .ShCornerman~filesUnder(dir)
  count = 0
  do rel over present
    if rel = "MANIFEST" then iterate
    count = count + 1
    if \m~FILES~hasIndex(rel) then return "BAD_MANIFEST"
    if .ShCornerman~fileSha(dir || .File~separator || rel) <> m~FILES[rel] then return "BAD_MANIFEST"
  end
  if count <> m~FILES~items then return "BAD_MANIFEST"
  return "OK"

/* ---- C4 restore ----------------------------------------------------- */
::method restore
  expose root
  use strict arg snapshot, into = ""
  stage = root || ".restore"
  if into <> "" then stage = into
  .ShCornerman~unpackTo(snapshot, stage)
  code = .ShCornerman~verifyDir(stage)
  if code = "OK" then do
    m = .ShCornerman~manifest(stage)
    if m~SCHEMA > self~SCHEMA then code = "SCHEMA_NEWER"
  end
  if code <> "OK" then do
    if into = "" then address system 'rm -rf "'stage'"'
    self~logLine("restore refused" code)
    return code
  end
  call SysFileDelete stage || .File~separator || "MANIFEST"
  if into <> "" then do
    self~logLine("restore OK into scratch")
    return "OK"
  end
  self~closeStores
  old = root || ".old." || .DateTime~new~fullDate
  .File~new(root)~renameTo(.File~new(old))
  .File~new(stage)~renameTo(.File~new(root))
  self~openStores
  self~logLine("restore OK: state root swapped; previous root kept beside it")
  return "OK"

::method unpackTo class
  use strict arg snapshot, dir
  address system 'rm -rf "'dir'"'
  address system "mkdir -p '"dir"'"
  address system 'tar -xzf "'snapshot'" -C "'dir'" 2>/dev/null'
  return rc

/* ---- C10 migrations ------------------------------------------------- */
::method migrate
  /* schema 1 has no migrations yet; the rule is enforced now */
  use strict arg snapshot = ""
  if snapshot = "" then return "NO_SNAPSHOT"
  if \.File~new(snapshot)~exists then return "NO_SNAPSHOT"
  scratch = snapshot || ".check"
  .ShCornerman~unpackTo(snapshot, scratch)
  code = .ShCornerman~verifyDir(scratch)
  m = .ShCornerman~manifest(scratch)
  address system 'rm -rf "'scratch'"'
  if code <> "OK" then return "NO_SNAPSHOT"
  if m~SCHEMA <> self~SCHEMA then return "NO_SNAPSHOT"
  self~logLine("migrate: snapshot verified; schema" self~SCHEMA "is current, nothing to run")
  return "OK"

/* ---- C11 drill ------------------------------------------------------ */
::method drill
  expose secrets cfg logDir
  use strict arg snapshot, masterHex = ""
  sep = .File~separator
  if masterHex = "" then masterHex = .ShKeyVault~masterFromFile(secrets || sep || "vault.key")
  scratch = snapshot || ".drill"
  out = .directory~new
  out~RESULT = "FAIL"
  .ShCornerman~unpackTo(snapshot, scratch)
  code = .ShCornerman~verifyDir(scratch)
  if code <> "OK" then do
    out~DETAIL = "manifest:" code
    signal finish
  end
  do rel over .ShCornerman~filesUnder(scratch)
    if rel~right(7) <> ".sqlite" then iterate
    s = .RexxSqlSqliteSession~open(scratch || sep || rel)
    r = s~execute("PRAGMA integrity_check")
    s~close
    ok = .false
    if r~status <> "ERROR" then if r~rowCount > 0 then ok = r~rows[1]["INTEGRITY_CHECK"] = "ok"
    if \ok then do
      out~DETAIL = "integrity check failed:" rel
      signal finish
    end
  end
  v = .ShKeyVault~new(scratch || sep || "vault.sqlite", masterHex)
  check = v~verifyAll
  v~close
  if check~BAD > 0 then do
    out~DETAIL = "vault:" check~BAD "of" check~ROWS "rows fail their MAC (wrong master key or damage)"
    signal finish
  end
  replayed = "none"
  call SysFileTree scratch || sep || "tenants" || sep || "*", "t.", "DO"
  dummyVault = .ShKeyVault~new(scratch || sep || "drill_vault.sqlite", masterHex)
  b = .ShCornermanBroker~new(scratch || sep || "tenants", cfg~HOLDPKG, cfg~SERVICEPKG, dummyVault, .ShRecordedTransport~new, .ShClock~new, cfg~BRIDGE, logDir)
  do i = 1 to t.0
    tenant = filespec("name", t.i)
    call SysFileTree t.i || sep || "sessions" || sep || "*", "s.", "DO"
    if s.0 = 0 then iterate
    r = b~dispatch("SLEEPERHOLD.HOLD.REFRAME", dir1("sessionId", filespec("name", s.1)), tenant)
    if r~code <> "FORK" & r~code <> "NOT_ESCALATED" then do
      out~DETAIL = "replay failed:" r~code
      dummyVault~close
      signal finish
    end
    replayed = tenant
    leave
  end
  dummyVault~close
  out~RESULT = "PASS"
  out~DETAIL = "stores intact; vault" check~ROWS "rows verify; session replayed for" replayed
finish:
  address system 'rm -rf "'scratch'"'
  self~logLine("drill" out~RESULT || ":" out~DETAIL)
  return out

/* ------------------------------------------------------------------ */
::routine writeText
  use strict arg file, text
  s = .stream~new(file)
  s~open("write replace")
  s~lineOut(text)
  s~close

::routine writeLines
  use strict arg file, lines
  s = .stream~new(file)
  s~open("write replace")
  do l over lines
    s~lineOut(l)
  end
  s~close

::routine copyFile
  use strict arg src, dst
  i = .stream~new(src)
  i~open("read")
  b = i~charIn(1, i~chars)
  i~close
  o = .stream~new(dst)
  o~open("write replace")
  if b \== "" then o~charOut(b)
  o~close

::routine dir1
  use strict arg k, v
  d = .directory~new
  d[k] = v
  return d

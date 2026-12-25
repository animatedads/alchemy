/* CornermanSelfTest.cls -- dev27: is this node fit to serve? One command,
 * no service started, no socket opened, nothing left behind.
 *
 *  Architecture: Tom Dyer (22 Dec 2026 11:26: Cornerman in an MI on
 *                newyork1). Asked for by the grid chat (REQ-00013875 C10).
 *  Code:         Claude (Fable 5.2), 2026-12-22
 *  Expectations: tests/selftest/expected.txt ST01-ST11 (REQ-00013929)
 *  Kit:          CmCrypto, CmZoneFile, CmServiceBook, CmPluginBook, CmFs,
 *                CmListener (its check only), RexxSqlBackend, oorexx_logging.
 *
 *  rexx cornerman.rex selftest [--config FILE]
 *
 *  Lines: "selftest PASS <item> ...", "selftest FAIL <item> <reason>",
 *  "selftest NOTE <item> ...", then "selftest OK" (exit 0) or
 *  "selftest FAILED <count>" (exit 1). The same lines go to
 *  <logs>/cornerman-selftest.log through oorexx_logging.
 *
 *  Why it exists: measured on dev26, a service without zone.key, zone.book,
 *  attribution.key, access.key or oauth.key still starts and says it is
 *  writable. Only the missing vault.key stops it. A badly filled secrets
 *  share would show first as refused users. This shows it before listen.
 *
 *  It reads key files only to check that they can be read; no key's text
 *  is printed, logged or kept. It writes nothing under secrets.
 */

::requires "CornermanCrypto.cls"
::requires "CornermanZones.cls"
::requires "CornermanServices.cls"
::requires "CornermanPlugins.cls"
::requires "CornermanAllowance.cls"
::requires "CornermanFs.cls"
::requires "CornermanClaude.cls"      /* dev39 */
::requires "CornermanLinked.cls"      /* dev41 */
::requires "CornermanListener.cls"
::requires "CornermanMailCore.cls"
::requires "RexxSqlBackend.cls"
::requires "FactGuardLog.cls"

::class CmSelfTest public
::constant module_version "0.1-dev41"
::constant module_lastChanged "2026-12-24"
::constant REQUIRED "vault.key zone.key zone.book attribution.key access.key oauth.key"
::constant OPTIONAL "statement.key transfer.key services.book plugins.book wlu.book mail.key mail.crt"
::attribute out get            /* the lines, in order */
::attribute exitCode get

::method init
  expose cfg out failures log exitCode version
  use strict arg cfg, version, echo = .true
  out = .array~new
  failures = 0
  exitCode = 0
  log = .nil
  logDir = cfg~LOGS
  if logDir \== .nil then if .CmFs~makeDirs(logDir) then do
    signal on syntax name noLog
    tests = .LogService~new("cornerman-selftest")
    tests~addTarget(.FactGuardProgressTarget~new("file", logDir || .File~separator || "cornerman-selftest.log", echo))
    tests~addRule(.LogRule~new("cm-selftest", "cornerman-selftest", self~class~id~upper, "LOGLINE", .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("file"), .nil))
    log = tests~loggerFor(self, "LOGLINE")
  end
  return
noLog:
  log = .nil

::method logLine
  expose log
  use strict arg text
  log~log(.Log~INFO, text)

::method line private
  expose out log
  use strict arg text
  out~append(text)
  if log \== .nil then self~logLine(text)
  else say text

::method pass private
  use strict arg item, detail = ""
  self~line(("selftest PASS" item detail)~strip)
  return 0

::method note private
  use strict arg item, detail
  self~line("selftest NOTE" item detail)
  return 0

::method fail private
  expose failures
  use strict arg item, reason
  failures = failures + 1
  self~line("selftest FAIL" item self~oneLine(reason))
  return 1

::method oneLine private
  use strict arg text
  t = text~string~translate(" ", "0a0d09"x)
  return t~left(min(t~length, 240))

::method run
  /* every check runs, whatever the earlier ones found */
  expose cfg failures exitCode version
  self~pass("version", version)
  self~checkCrypto
  self~checkConfig
  self~checkSecrets
  self~checkBooks
  self~checkState
  self~checkLogs
  self~checkListener
  self~checkMail
  self~checkOutside
  self~checkLinks
  self~checkClaude
  self~checkBilling
  if failures = 0 then self~line("selftest OK")
  else do
    self~line("selftest FAILED" failures)
    exitCode = 1
  end
  return exitCode

::method value private
  expose cfg
  use strict arg key
  v = cfg[key]
  if v == .nil then return ""
  return v

::method secret private
  use strict arg name
  return self~value("SECRETS") || .File~separator || name

/* ---- crypto (ST07) ---------------------------------------------------- */
::method checkCrypto private
  b = self~value("BRIDGE")
  if b \== "" then if \.File~new(b)~exists then return self~fail("crypto", "bridge= names a file that is not there")
  cb = self~value("CRYPTOBRIDGE")
  if cb \== "" then if \.File~new(cb)~exists then return self~fail("crypto", "cryptobridge= names a file that is not there")
  if .CmCrypto~status \== .CmCrypto~PROVIDER then return self~fail("crypto", "the provider is" .CmCrypto~status || ":" .CmCrypto~reason)
  self~pass("crypto", .CmCrypto~status)

/* ---- config ------------------------------------------------------------ */
::method checkConfig private
  missing = ""
  do k over .array~of("ROOT", "SECRETS", "LOGS", "NODE", "ZONE", "HOLDPKG", "SERVICEPKG")
    if self~value(k) == "" then missing = missing k~lower
  end
  if missing \== "" then return self~fail("config", "no value for:" || missing)
  if wordpos(self~value("ZONE"), "US UKEU") = 0 then return self~fail("config", "zone must be US or UKEU")
  do k over .array~of("HOLDPKG", "SERVICEPKG")
    if \.File~new(self~value(k))~isDirectory then return self~fail("config", k~lower "is not a folder")
  end
  self~pass("config", "node" self~value("NODE") "zone" self~value("ZONE"))

/* ---- secrets (ST01-ST03, ST05) ----------------------------------------- */
::method checkSecrets private
  if self~value("SECRETS") == "" then return self~fail("secret", "the config names no secrets folder")
  do name over self~REQUIRED~makeArray(" ")
    why = self~fileProblem(name)
    if why == "" then self~pass("secret", name)
    else self~fail("secret", name why)
  end
  do name over self~OPTIONAL~makeArray(" ")
    f = self~secret(name)
    if \.File~new(f)~exists then do
      self~note(name, "absent (optional)")
      iterate
    end
    if name~right(4) == ".key" then do
      why = self~fileProblem(name)
      if why \== "" then self~fail("secret", name why)
      else self~pass("secret", name)
    end
  end

::method fileProblem private
  /* "" when the file is there, can be read and, for a key, is closed */
  use strict arg name
  f = self~secret(name)
  if \.File~new(f)~exists then return "missing"
  if \.File~new(f)~canRead then return "cannot be read"
  if .File~new(f)~length = 0 then return "is empty"
  if name~right(4) \== ".key" then return ""
  m = .CmFs~modeOf(f)
  if m == "?" then return "KEY_MODE the mode cannot be read"
  if m~right(2) \== "00" then return "KEY_MODE group or others can read it (mode" m || ")"
  return ""

/* ---- books (ST04, ST05) ------------------------------------------------- */
::method checkBooks private
  zoneFile = .nil
  if .File~new(self~secret("zone.book"))~exists & .File~new(self~secret("zone.key"))~exists then do
    zoneFile = self~zoneBook
    if zoneFile \== .nil then do
      if \zoneFile~ok then do
        self~fail("book zone", zoneFile~problem)
        zoneFile = .nil
      end
      else if self~bare(zoneFile~this~NODE) \== self~value("NODE") then self~fail("book zone", "the book is signed for node" self~bare(zoneFile~this~NODE) "and the config says node" self~value("NODE"))
      else if zoneFile~this~ZONE \== self~value("ZONE") then self~fail("book zone", "the book places this node in zone" zoneFile~this~ZONE "and the config says zone" self~value("ZONE"))
      else self~pass("book zone", "digest" zoneFile~digest~left(16))
    end
  end
  else self~fail("book zone", "zone.book or zone.key is missing")
  if .File~new(self~secret("plugins.book"))~exists then do
    b = self~pluginBook
    if b == .nil then nop
    else if \b~ok then self~fail("book plugins", b~problem)
    else self~pass("book plugins", "digest" b~digest~left(16) "plugins" b~entries~items)
  end
  if .File~new(self~secret("wlu.book"))~exists then do
    b = .CmWluBook~new(self~secret("wlu.book"), self~secret("zone.key"))      /* dev33 (AL04) */
    if \b~ok then self~fail("book wlu", b~problem)
    else self~pass("book wlu", "digest" b~digest~left(16) "card" b~cardId b~cardVersion)
  end
  if .File~new(self~secret("services.book"))~exists then do
    if zoneFile == .nil then self~fail("book services", "it cannot be checked without a sound zone.book")
    else do
      s = self~serviceBook(zoneFile)
      if s == .nil then nop
      else if \s~ok then self~fail("book services", s~problem)
      else self~pass("book services", "digest" s~digest~left(16))
    end
  end

::method bare private
  /* a book's object id without its kind: NODE:newyork1 is newyork1 */
  use strict arg id
  if id~pos(":") = 0 then return id
  return id~substr(id~pos(":") + 1)

::method zoneBook private
  signal on syntax name broken
  return .CmZoneFile~new(self~secret("zone.book"), self~secret("zone.key"))
broken:
  self~fail("book zone", condition("O")~message)
  return .nil

::method pluginBook private
  signal on syntax name broken
  return .CmPluginBook~new(self~secret("plugins.book"), self~secret("zone.key"))
broken:
  self~fail("book plugins", condition("O")~message)
  return .nil

::method serviceBook private
  use strict arg zoneFile
  signal on syntax name broken
  return .CmServiceBook~new(self~secret("services.book"), self~secret("zone.key"), zoneFile)
broken:
  self~fail("book services", condition("O")~message)
  return .nil

/* ---- state (ST06) -------------------------------------------------------- */
::method checkState private
  root = self~value("ROOT")
  if root == "" then return self~fail("state", "the config names no root")
  d = .File~new(root)
  if d~exists & \d~isDirectory then return self~fail("state", "root is not a folder")
  if \.CmFs~makeDirs(root) then return self~fail("state", "root cannot be made")
  sep = .File~separator
  tag = "selftest-" || .ShKeyVault~randomHex(8)
  db = root || sep || tag || ".sqlite"
  why = self~sqliteProblem(db)
  mode = ""
  if why~word(1) == "MODE" then do
    mode = why~word(2)
    why = ""
  end
  /* a file replaced as CmFs~write does it (ST12): ooRexx renameTo does not
     replace a file, so the old one is moved aside, the new one renamed
     into place and the old one removed                                   */
  a = root || sep || tag || ".a"
  b = root || sep || tag || ".b"
  if why == "" then do
    if \self~writeFile(a, "old") | \self~writeFile(b, "new") then why = "a file cannot be written under root"
    else if \.File~new(a)~renameTo(.File~new(a || ".prev")) then why = "a file cannot be moved aside under root"
    else if \.File~new(b)~renameTo(.File~new(a)) then why = "a file cannot be renamed into place under root"
    else if SysFileDelete(a || ".prev") \= 0 then why = "a file cannot be deleted under root"
    else if self~readFile(a) \== "new" then why = "a replaced file did not hold its new text"
  end
  call SysFileTree root || sep || tag || "*", "left.", "FO"
  do i = 1 to left.0
    call SysFileDelete left.i
  end
  call SysFileTree root || sep || tag || "*", "still.", "FO"
  if why == "" & still.0 > 0 then why = "the test files could not be removed"
  if why \== "" then return self~fail("state", why)
  self~pass("state", "sqlite journal_mode" mode || ", file replaced by rename")

::method sqliteProblem private
  /* "MODE <journal mode>" when a row was written and read back */
  use strict arg db
  signal on syntax name broken
  s = .RexxSqlSqliteSession~open(db)
  why = ""
  r = s~execute("CREATE TABLE t (k TEXT PRIMARY KEY, v TEXT)")
  if r~status = "ERROR" then why = r~message
  if why == "" then do
    r = s~executeBound("INSERT INTO t (k, v) VALUES (?, ?)", .array~of(.array~of("TEXT", "selftest"), .array~of("TEXT", "written")))
    if r~status = "ERROR" then why = r~message
  end
  got = ""
  mode = "?"
  if why == "" then do
    r = s~executeBound("SELECT v FROM t WHERE k = ?", .array~of(.array~of("TEXT", "selftest")))
    if r~status = "ERROR" then why = r~message
    else if r~rowCount = 1 then got = r~rows[1]["V"]
    m = s~execute("PRAGMA journal_mode")
    if m~status \= "ERROR" then if m~rowCount = 1 then do k over m~rows[1]~allIndexes
      mode = m~rows[1][k]
    end
  end
  s~close
  if why \== "" then return "SQLite under root:" why
  if got \== "written" then return "a row written to SQLite under root was not read back"
  return "MODE" mode
broken:
  return "SQLite under root:" condition("O")~message

::method writeFile private
  use strict arg f, text
  s = .stream~new(f)
  if s~open("write replace") \== "READY:" then return .false
  s~charOut(text)
  s~close
  return .true

::method readFile private
  use strict arg f
  s = .stream~new(f)
  if s~open("read") \== "READY:" then return ""
  t = s~charIn(1, s~chars)
  s~close
  return t

/* ---- logs ------------------------------------------------------------------ */
::method checkLogs private
  expose log
  if self~value("LOGS") == "" then return self~fail("logs", "the config names no logs folder")
  if log == .nil then return self~fail("logs", "the logs folder cannot be written")
  self~pass("logs")

/* ---- mail (dev28: SB12, OB04). No socket is opened and no SMTP class is loaded. ---- */
::method checkMail private
  expose cfg
  kind = self~value("MAIL")~upper
  if kind == "" then return self~note("mail", "no mail line in the config: sign-in mail is recorded in memory and not sent")
  if kind == "OUTBOX" then return self~note("mail", "OUTBOX test mailer: mail is not sent")
  if kind \== "SUBMIT" then return self~note("mail", kind "is not checked by selftest")
  sep = .File~separator
  missing = ""
  if self~value("SUBMITHOST") == "" then missing = missing "submithost"
  ca = self~value("SUBMITCA")
  if ca == "" then missing = missing "submitca"
  else if \.File~new(ca)~exists then missing = missing "the-submitca-file"
  do name over .array~of("mail.key", "mail.crt")
    if \.File~new(self~value("SECRETS") || sep || name)~exists then missing = missing name
  end
  port = self~value("SUBMITPORT")
  if port \== "" then if \datatype(port, "W") then missing = missing "submitport"
  if missing \== "" then return self~fail("mail", "SUBMIT is missing:" || missing)
  why = .CmMailKit~keyMode(self~value("SECRETS") || sep || "mail.key", "mail.key")
  if why \== "" then return self~fail("mail", why)
  self~pass("mail", "SUBMIT to" self~value("SUBMITHOST") || "; the network is not checked, run mailcheck")

/* ---- calls to other providers (dev30: OU15). No socket is opened and no HTTPS client is loaded. ---- */
::method checkOutside private
  kind = self~value("OUTSIDE")~upper
  if kind == "" | kind == "OFF" then return self~note("outside", "no outside=LIVE line in the config: this node asks no other provider for a second opinion")
  if kind \== "LIVE" then return self~fail("outside", "outside is LIVE or OFF")
  ca = self~value("OUTSIDECA")
  if ca == "" then return self~fail("outside", "LIVE is missing: outsideca")
  if \.File~new(ca)~exists then return self~fail("outside", "the outsideca file is not there")
  do k over .array~of("OUTSIDETIMEOUT 5 600", "OUTSIDECALLS 1 32", "ASKTIMEOUT 5 120")
    parse var k key low high
    v = self~value(key)
    if v == "" then iterate
    if \datatype(v, "W") then return self~fail("outside", key~lower "must be" low "to" high)
    if v < low | v > high then return self~fail("outside", key~lower "must be" low "to" high)
  end
  b = self~value("OUTSIDEBRIDGE")
  if b \== "" then if \.File~new(b || .File~separator || "openssl_tls_client.bridge.json")~exists then return self~fail("outside", "the outsidebridge folder holds no TLS client bridge")
  self~pass("outside", "LIVE; the network is not checked, run outsidecheck")

/* ---- dev38: the file of plugin links ---- */
::method checkLinks private
  f = self~value("PLUGINLINKS")
  if f == "" then return self~note("pluginlinks", "no pluginlinks in the config: no plugin runs in an MI of its own")
  if \.File~new(f)~exists then return self~fail("pluginlinks", "the file is not there")
  l = .CmPluginLinks~new(f)
  if l~problem \== "" then return self~fail("pluginlinks", l~problem)
  self~pass("pluginlinks", "sound; the network is not checked")

/* ---- dev39: sign in with Claude (CL02). No socket is opened. ---- */
::method checkBilling private
  /* dev41 (LB02). No socket is opened. */
  expose cfg
  s = .CmLinkedSettings~new(cfg)
  if s~problem \== "" then return self~fail("claudebilling", s~problem)
  if \s~on then return self~note("claudebilling", "no claudebilling=ON in the config: customers pay with their own keys only")
  self~pass("claudebilling", "sound; the network is not checked")

::method checkClaude private
  expose cfg
  s = .CmClaudeSettings~new(cfg)
  if s~problem \== "" then return self~fail("claudesignin", s~problem)
  if \s~on then return self~note("claudesignin", "no claudesignin=ON in the config: people sign in by e-mail link only")
  self~pass("claudesignin", "sound; the network is not checked")

/* ---- listener (ST08) ---------------------------------------------------------- */
::method checkListener private
  expose cfg
  if self~value("LISTENPORT") == "" then return self~note("listener", "no listenport in the config; listen would refuse")
  why = .CmListener~new(cfg)~problem
  if why \== "" then return self~fail("listener", why)
  self~pass("listener", "port" self~value("LISTENPORT"))

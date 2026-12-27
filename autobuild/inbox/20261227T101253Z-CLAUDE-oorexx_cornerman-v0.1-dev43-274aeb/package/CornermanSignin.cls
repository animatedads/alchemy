/* CornermanSignin.cls -- sign-in by e-mailed one-time link
 *
 *  Architecture: Tom Dyer (sign-in by e-mailed one-time link, no stored
 *                passwords; 5 Dec 2026)
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-05
 *
 *  request(address)  same answer for every valid address (no enumeration).
 *                    A 256-bit token, base64url (43 characters), goes out in
 *                    one link; only its SHA-256 is stored. Five requests per
 *                    address per hour.
 *  confirmPage(token) GET on the link: a page with a button. Signs nothing in
 *                    and spends nothing: mail scanners fetch links on arrival.
 *  confirm(token)    POST from that page: single use, 15 minutes. A new
 *                    address gets a new account and tenant id. Answers a
 *                    session id and its cookie (HttpOnly, Secure,
 *                    SameSite=Lax, 14 days); only the id's SHA-256 is stored.
 *  resolve(id), signOut(id)
 *
 *  Mail goes through a mailer seam: send(to, subject, text). The recorded
 *  mailer keeps messages for tests; the SMTP mailer wraps the estate's SMTP
 *  stack once it runs. No token or session id is ever logged.
 */

::requires "SleeperHoldVault.cls"
::requires "crypto.cls"
::requires "RexxSqlBackend.cls"
::requires "LoggingCore.cls"

::class ShRecordedMailer public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2026-12-07"
::attribute sent get
::method init
  expose sent
  sent = .array~new
::method send
  expose sent
  use strict arg to, subject, text
  m = .directory~new
  m~TO = to
  m~SUBJECT = subject
  m~TEXT = text
  sent~append(m)
  return .true

::class ShSignin public
::constant module_version "0.1-dev39"
::constant module_lastChanged "2026-12-24"
::constant TOKEN_SECONDS 900
::constant SESSION_SECONDS 1209600
::constant REQUESTS_PER_HOUR 5
::constant BASE_URL "https://cornerman.rasenfalcon.com"
::constant ANSWER "If that address can sign in, a link is on its way to it. The link works once, for 15 minutes."
::attribute lastCode get
::attribute log            /* a logger, or .nil: events and codes only */
::attribute accountObserver  /* dev6: told accountCreated(id, tenant) when an account is made */
::attribute baseUrl          /* dev13 (SN01): the node's public name; the service sets it to its OAuth issuer */

::method init
  expose session mailer clock log
  use strict arg dbPath, mailer, clock, log = .nil
  self~accountObserver = .nil
  self~baseUrl = self~BASE_URL
  session = .RexxSqlSqliteSession~open(dbPath)
  ddl = .array~of( -
    "CREATE TABLE IF NOT EXISTS account (id TEXT PRIMARY KEY, email TEXT UNIQUE, tenant TEXT UNIQUE, created TEXT)", -
    "CREATE TABLE IF NOT EXISTS signin_token (hash TEXT PRIMARY KEY, email TEXT, created_us TEXT, used TEXT)", -
    "CREATE TABLE IF NOT EXISTS signin_request (email TEXT, created_us TEXT)", -
    "CREATE TABLE IF NOT EXISTS web_session (hash TEXT PRIMARY KEY, account TEXT, created_us TEXT, revoked TEXT)", -
    "CREATE TABLE IF NOT EXISTS account_state (account TEXT PRIMARY KEY, state TEXT)", -
    "CREATE TABLE IF NOT EXISTS account_identity (issuer TEXT, subject TEXT, account TEXT, created_us TEXT, PRIMARY KEY (issuer, subject))")
  do d over ddl
    r = session~execute(d)
    if r~status = "ERROR" then raise syntax 88.900 array("sign-in DDL failed:" r~message)
  end

::method close
  expose session
  if session \== .nil then session~close
  session = .nil
  return .true

::method q private
  expose session
  use strict arg sql, values = (.array~new)
  binds = .array~new
  do v over values
    binds~append(.array~of("TEXT", v))
  end
  r = session~executeBound(sql, binds)
  if r~status = "ERROR" then raise syntax 88.900 array("sign-in store:" r~message)
  return r

::method note private
  /* one log line: event and code, never a token, id or address */
  expose log
  use strict arg event, code
  if log \== .nil then log~log(.Log~INFO, "signin" event code)

::method normal class
  use strict arg address
  return address~strip~lower

::method valid class
  use strict arg a
  if a~length < 3 | a~length > 254 then return .false
  if a~verify(" ,;:<>()[]\""" || "09"x || "0a"x || "0d"x, "M") > 0 then return .false
  if a~countStr("@") <> 1 then return .false
  parse var a local "@" domain
  if local = "" | domain = "" then return .false
  if domain~pos(".") = 0 then return .false
  if domain~left(1) = "." | domain~right(1) = "." | domain~pos("..") > 0 then return .false
  return .true

::method token class
  /* 32 random bytes, base64url without padding: 43 characters */
  b = .ShKeyVault~randomBytes(32)
  t = b~encodeBase64~translate("-_", "+/")~strip("T", "=")
  return t

::method hash class
  use strict arg text
  return .SHA256~new(text)~digest~lower

::method request
  expose mailer clock
  use strict arg address
  numeric digits 20
  a = .ShSignin~normal(address)
  if \.ShSignin~valid(a) then do
    self~setCode("INVALID_ADDRESS")
    self~note("request", "INVALID_ADDRESS")
    return "That is not an e-mail address."
  end
  now = clock~now~fullDate
  hourAgo = now - 3600 * 1000000
  r = self~q("SELECT count(*) AS n FROM signin_request WHERE email = ? AND CAST(created_us AS INTEGER) > CAST(? AS INTEGER)", .array~of(a, hourAgo))
  if r~rows[1]["N"] >= self~REQUESTS_PER_HOUR then do
    self~setCode("RATE_LIMITED")
    self~note("request", "RATE_LIMITED")
    return "Too many sign-in requests for this address. Try again in an hour."
  end
  self~q("INSERT INTO signin_request (email, created_us) VALUES (?, ?)", .array~of(a, now))
  t = .ShSignin~token
  self~q("INSERT INTO signin_token (hash, email, created_us, used) VALUES (?, ?, ?, '')", .array~of(.ShSignin~hash(t), a, now))
  link = self~baseUrl || "/signin/confirm?t=" || t
  text = "Sign in to Cornerman:" || "0a"x || "0a"x || link || "0a"x || "0a"x || "The link works once, for 15 minutes. If you did not ask to sign in, ignore this message."
  /* dev14 (ML06): SENT only when the mailer says it took the mail (the SMTP
     mailer: durably spooled); otherwise its code, or MAIL_NOT_SENT */
  sent = mailer~send(a, "Your Cornerman sign-in link", text)
  if sent \== .true then do
    code = "MAIL_NOT_SENT"
    if mailer~hasMethod("LASTCODE") then if mailer~mode = "UNAVAILABLE" then code = "MAIL_UNAVAILABLE"
    self~setCode(code)
    self~note("request", code)
    return "The sign-in mail could not be sent. Try again later."
  end
  self~setCode("SENT")
  self~note("request", "SENT")
  return self~ANSWER

::method setCode private
  expose lastCode
  use strict arg code
  lastCode = code

::method tokenRow private
  use strict arg token
  r = self~q("SELECT hash, email, created_us, used FROM signin_token WHERE hash = ?", .array~of(.ShSignin~hash(token)))
  if r~rowCount = 0 then return .nil
  return r~rows[1]

::method confirmPage
  /* GET: a page with a button; spends nothing */
  use strict arg token
  row = self~tokenRow(token)
  usable = row \== .nil
  if usable then usable = row["USED"] = ""
  if \usable then do
    self~setCode("NOT_USABLE")
    return "<!DOCTYPE html><title>Cornerman sign-in</title><p>This sign-in link has been used or has expired. Ask for a new one.</p>"
  end
  self~setCode("PAGE")
  return "<!DOCTYPE html><title>Cornerman sign-in</title><form method=""post"" action=""/signin/confirm""><input type=""hidden"" name=""t"" value=""" || token || """><button type=""submit"">Sign in to Cornerman</button></form>"

::method confirm
  /* POST: single use, 15 minutes; answers a directory or .nil (code in lastCode) */
  expose clock
  use strict arg token
  numeric digits 20
  row = self~tokenRow(token)
  if row == .nil then do
    self~setCode("INVALID")
    self~note("confirm", "INVALID")
    return .nil
  end
  if row["USED"] <> "" then do
    self~setCode("USED")
    self~note("confirm", "USED")
    return .nil
  end
  now = clock~now~fullDate
  if (now - row["CREATED_US"]) / 1000000 > self~TOKEN_SECONDS then do
    self~setCode("EXPIRED")
    self~note("confirm", "EXPIRED")
    return .nil
  end
  self~q("UPDATE signin_token SET used = ? WHERE hash = ? AND used = ''", .array~of(now, row["HASH"]))
  check = self~tokenRow(token)
  if check["USED"] <> now then do
    self~setCode("USED")
    self~note("confirm", "USED")
    return .nil
  end
  email = row["EMAIL"]
  r = self~q("SELECT id, tenant FROM account WHERE email = ?", .array~of(email))
  isNew = r~rowCount = 0
  if isNew then id = self~createAccount(email)
  else id = r~rows[1]["ID"]
  out = self~openSession(id)
  out~NEW = isNew
  self~setCode("SIGNED_IN")
  self~note("confirm", "SIGNED_IN")
  return out

::method createAccount
  /* dev39: a new account for a proven address; answers its id */
  expose clock
  use strict arg email
  id = "A" || .ShSignin~token~left(16)~translate("ab", "-_")
  tenant = "T" || .SHA256~new(.ShSignin~token)~digest~lower~left(16)
  self~q("INSERT INTO account (id, email, tenant, created) VALUES (?, ?, ?, ?)", .array~of(id, email, tenant, clock~now~isoDate~left(19) || "Z"))
  if self~accountObserver \== .nil then self~accountObserver~accountCreated(id, tenant)
  return id

::method openSession
  /* dev39: a new web session for an account: ACCOUNT, TENANT, SESSION and COOKIE */
  expose clock
  use strict arg id
  sid = .ShSignin~token
  self~q("INSERT INTO web_session (hash, account, created_us, revoked) VALUES (?, ?, ?, '')", .array~of(.ShSignin~hash(sid), id, clock~now~fullDate))
  out = .directory~new
  out~ACCOUNT = id
  out~TENANT = self~accountById(id)~TENANT
  out~SESSION = sid
  out~COOKIE = "cm_session=" || sid || "; Path=/; HttpOnly; Secure; SameSite=Lax; Max-Age=" || self~SESSION_SECONDS
  return out

/* ---- dev39: who a person is at another service (issuer and its sub) ---- */
::method accountByEmail
  use strict arg email
  r = self~q("SELECT id FROM account WHERE email = ?", .array~of(email))
  if r~rowCount = 0 then return .nil
  return self~accountById(r~rows[1]["ID"])

::method identityAccount
  /* the account id, or "" */
  use strict arg issuer, subject
  r = self~q("SELECT account FROM account_identity WHERE issuer = ? AND subject = ?", .array~of(issuer, subject))
  if r~rowCount = 0 then return ""
  return r~rows[1]["ACCOUNT"]

::method hasIdentity
  use strict arg issuer, account
  return self~q("SELECT subject FROM account_identity WHERE issuer = ? AND account = ?", .array~of(issuer, account))~rowCount > 0

::method joinIdentity
  /* one identity of an issuer for one account: a new one takes the place of the old */
  expose clock
  use strict arg issuer, subject, account
  self~q("DELETE FROM account_identity WHERE issuer = ? AND account = ?", .array~of(issuer, account))
  self~q("INSERT INTO account_identity (issuer, subject, account, created_us) VALUES (?, ?, ?, ?)", .array~of(issuer, subject, account, clock~now~fullDate))
  return .true

::method resolve
  /* the account directory for a live session id, or .nil */
  expose clock
  use strict arg sid
  numeric digits 20
  r = self~q("SELECT s.account AS account, s.created_us AS created_us, s.revoked AS revoked, a.tenant AS tenant, a.email AS email FROM web_session s JOIN account a ON a.id = s.account WHERE s.hash = ?", .array~of(.ShSignin~hash(sid)))
  if r~rowCount = 0 then return .nil
  row = r~rows[1]
  if row["REVOKED"] <> "" then return .nil
  if (clock~now~fullDate - row["CREATED_US"]) / 1000000 > self~SESSION_SECONDS then return .nil
  out = .directory~new
  out~ACCOUNT = row["ACCOUNT"]
  out~TENANT = row["TENANT"]
  out~EMAIL = row["EMAIL"]
  return out

::method signOut
  expose clock
  use strict arg sid
  self~q("UPDATE web_session SET revoked = ? WHERE hash = ?", .array~of(clock~now~fullDate, .ShSignin~hash(sid)))
  self~note("signout", "DONE")
  return .true

::method accountCount
  r = self~q("SELECT count(*) AS n FROM account")
  return r~rows[1]["N"]

/* ---- dev3: moving an account into its zone ------------------------- */
/* The account row and its live web sessions (hashes only) for one tenant. */
::method exportAccount
  use strict arg tenant, file
  r = self~q("SELECT id, email, tenant, created FROM account WHERE tenant = ?", .array~of(tenant))
  if r~rowCount = 0 then return .nil
  acc = r~rows[1]
  out = .RexxSqlSqliteSession~open(file)
  x = out~execute("CREATE TABLE account (id TEXT PRIMARY KEY, email TEXT UNIQUE, tenant TEXT UNIQUE, created TEXT)")
  x = out~execute("CREATE TABLE web_session (hash TEXT PRIMARY KEY, account TEXT, created_us TEXT, revoked TEXT)")
  x = out~executeBound("INSERT INTO account (id, email, tenant, created) VALUES (?,?,?,?)", tbinds(.array~of(acc["ID"], acc["EMAIL"], acc["TENANT"], acc["CREATED"])))
  do row over self~q("SELECT hash, account, created_us, revoked FROM web_session WHERE account = ?", .array~of(acc["ID"]))~rows
    x = out~executeBound("INSERT INTO web_session (hash, account, created_us, revoked) VALUES (?,?,?,?)", tbinds(.array~of(row["HASH"], row["ACCOUNT"], row["CREATED_US"], row["REVOKED"])))
  end
  x = out~execute("CREATE TABLE account_identity (issuer TEXT, subject TEXT, account TEXT, created_us TEXT, PRIMARY KEY (issuer, subject))")      /* dev39 */
  do row over self~q("SELECT issuer, subject, account, created_us FROM account_identity WHERE account = ?", .array~of(acc["ID"]))~rows
    x = out~executeBound("INSERT INTO account_identity (issuer, subject, account, created_us) VALUES (?,?,?,?)", tbinds(.array~of(row["ISSUER"], row["SUBJECT"], row["ACCOUNT"], row["CREATED_US"])))
  end
  x = out~execute("PRAGMA wal_checkpoint(TRUNCATE)")
  out~close
  d = .directory~new
  d~ACCOUNT = acc["ID"]
  d~EMAIL = acc["EMAIL"]
  d~TENANT = acc["TENANT"]
  return d

/* The rows of an exported account file into this store; answers the
   account directory, or .nil when the address or tenant is already here. */
::method importAccount
  use strict arg file
  src = .RexxSqlSqliteSession~open(file)
  a = src~execute("SELECT id, email, tenant, created FROM account")
  s = src~execute("SELECT hash, account, created_us, revoked FROM web_session")
  idn = src~execute("SELECT issuer, subject, account, created_us FROM account_identity")      /* dev39; an older file has none */
  src~close
  if a~status = "ERROR" | a~rowCount <> 1 then return .nil
  acc = a~rows[1]
  clash = self~q("SELECT id FROM account WHERE email = ? OR tenant = ? OR id = ?", .array~of(acc["EMAIL"], acc["TENANT"], acc["ID"]))
  if clash~rowCount > 0 then return .nil
  self~q("INSERT INTO account (id, email, tenant, created) VALUES (?,?,?,?)", .array~of(acc["ID"], acc["EMAIL"], acc["TENANT"], acc["CREATED"]))
  if s~status <> "ERROR" then do row over s~rows
    self~q("INSERT OR IGNORE INTO web_session (hash, account, created_us, revoked) VALUES (?,?,?,?)", .array~of(row["HASH"], row["ACCOUNT"], row["CREATED_US"], row["REVOKED"]))
  end
  if idn~status <> "ERROR" then do row over idn~rows
    self~q("INSERT OR IGNORE INTO account_identity (issuer, subject, account, created_us) VALUES (?,?,?,?)", .array~of(row["ISSUER"], row["SUBJECT"], row["ACCOUNT"], row["CREATED_US"]))
  end
  d = .directory~new
  d~ACCOUNT = acc["ID"]
  d~EMAIL = acc["EMAIL"]
  d~TENANT = acc["TENANT"]
  return d

/* Every row naming the account or its address, then the free pages and
   the WAL cleared so the bytes are gone from the file too.              */
::method purgeAccount
  expose session
  use strict arg account, email
  self~q("DELETE FROM web_session WHERE account = ?", .array~of(account))
  self~q("DELETE FROM account WHERE id = ?", .array~of(account))
  self~q("DELETE FROM account_identity WHERE account = ?", .array~of(account))      /* dev39 */
  self~q("DELETE FROM signin_token WHERE email = ?", .array~of(email))
  self~q("DELETE FROM signin_request WHERE email = ?", .array~of(email))
  self~q("DELETE FROM account_state WHERE account = ?", .array~of(account))
  x = session~execute("VACUUM")
  x = session~execute("PRAGMA wal_checkpoint(TRUNCATE)")
  return .true

::method accountById
  /* the account directory for an account id, or .nil (dev5, OAuth) */
  use strict arg account
  r = self~q("SELECT id, email, tenant FROM account WHERE id = ?", .array~of(account))
  if r~rowCount = 0 then return .nil
  d = .directory~new
  d~ACCOUNT = r~rows[1]["ID"]
  d~EMAIL = r~rows[1]["EMAIL"]
  d~TENANT = r~rows[1]["TENANT"]
  return d

/* ---- dev6: account state, read by the front doors' authenticator ---- */
::method accountState
  /* ACTIVE unless the operator has set otherwise */
  use strict arg account
  r = self~q("SELECT state FROM account_state WHERE account = ?", .array~of(account))
  if r~rowCount = 0 then return "ACTIVE"
  return r~rows[1]["STATE"]

::method setAccountState
  use strict arg account, state
  if self~accountById(account) == .nil then return .false
  self~q("INSERT OR REPLACE INTO account_state (account, state) VALUES (?, ?)", .array~of(account, state~upper))
  self~note("state", state~upper)
  return .true

::method accountIds
  out = .array~new
  do row over self~q("SELECT id, tenant FROM account ORDER BY id")~rows
    out~append(.array~of(row["ID"], row["TENANT"]))
  end
  return out

::method accountRows
  /* dev8: every account, for the company admin's workspace (by company) */
  out = .array~new
  do row over self~q("SELECT id, email, tenant, created FROM account ORDER BY created, id")~rows
    d = .directory~new
    d~ACCOUNT = row["ID"]; d~EMAIL = row["EMAIL"]; d~TENANT = row["TENANT"]; d~CREATED = row["CREATED"]
    out~append(d)
  end
  return out

::method accountOf
  /* the account directory for a tenant, or .nil */
  use strict arg tenant
  r = self~q("SELECT id, email, tenant FROM account WHERE tenant = ?", .array~of(tenant))
  if r~rowCount = 0 then return .nil
  d = .directory~new
  d~ACCOUNT = r~rows[1]["ID"]
  d~EMAIL = r~rows[1]["EMAIL"]
  d~TENANT = r~rows[1]["TENANT"]
  return d

::method storedHashes
  /* for tests: every stored token and session hash */
  out = .array~new
  do row over self~q("SELECT hash FROM signin_token")~rows
    out~append(row["HASH"])
  end
  do row over self~q("SELECT hash FROM web_session")~rows
    out~append(row["HASH"])
  end
  return out

::routine tbinds
  use strict arg values
  binds = .array~new
  do v over values
    binds~append(.array~of("TEXT", v))
  end
  return binds

/* CornermanAllowance.cls -- the usage allowance in WLU (Cornerman v0.1-dev33).
 * Architecture and decisions: Tom Dyer (23 Dec 2026).  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-23.
 * Sealed expectations: tests/allowance/expected.txt (AL01-AL19, REQ-00014269).
 *
 *  Tom's rule: decision at the front end, routing, calculation and business rules use the person's allowance;
 *  a second opinion on the person's own key uses a small WLU, for our side of the work.
 *
 *  WLU is work and not money (oorexx_work_load_units_v0.12).  This file uses that package's facts, rate card,
 *  units and account, unchanged.  There is no price here.
 *
 *  CmWluBook    <secrets>/wlu.book, signed with zone.key like the other books:
 *     CORNERMAN-WLU-BOOK 1
 *     CARD cornerman-usage 2027-01        the rate card's id and version
 *     PLAN MONTHLY 100                    WLU for each person in a calendar month, UTC
 *     RATE OPINION.SENT 0.2               WLU for one
 *     RATE RULES.EVALUATED 0.5 PER 1000   WLU for a number
 *     MAC <HMAC-SHA-512 of the lines above, LF-joined, under zone.key>
 *  CmAllowance  one usage.sqlite for each tenant, beside its other stores.  A charge is HELD, then SETTLED or
 *     removed.  Only the activity that owns the service calls it. */

::requires "WorkLoadUnits.cls"
::requires "RexxSqlBackend.cls"
::requires "CornermanFs.cls"
::requires "crypto.cls"

/* ------------------------------------------------------------------ */
::class CmWluBook public
::constant module_version "0.1-dev34"
::constant module_lastChanged "2026-12-24"
::attribute ok get
::attribute problem get
::attribute digest get
::attribute cardId get
::attribute cardVersion get
::attribute monthlyMicro get
::attribute card get
::attribute rated get              /* set of fact names that have a rate above 0 */
::attribute named get              /* dev34: every fact name that has a RATE line, also at 0 */

::method init
  expose ok problem digest cardId cardVersion monthlyMicro card rated named
  use strict arg file, keyFile
  numeric digits 30
  ok = .false
  problem = ""
  digest = ""
  cardId = ""
  cardVersion = ""
  monthlyMicro = ""
  rated = .set~new
  named = .set~new
  signal on syntax name broken
  if \.File~new(keyFile)~exists then return self~fail("no zone.key")
  if \.File~new(file)~exists then return self~fail("no wlu.book")
  key = linein(keyFile)~strip
  call stream keyFile, "c", "close"
  lines = .stream~new(file)~arrayIn
  call stream file, "c", "close"
  do while lines~items > 0
    if lines[lines~items]~strip <> "" then leave
    lines~delete(lines~items)
  end
  if lines~items < 2 then return self~fail("wlu.book is empty")
  last = lines[lines~items]
  if last~word(1) \== "MAC" then return self~fail("wlu.book has no MAC line")
  body = lines~section(1, lines~items - 1)~makeString("L", "0a"x)
  if \.HMACSHA512~verify(key, body, last~word(2)~lower) then return self~fail("wlu.book MAC does not verify")
  if lines[1]~space \== "CORNERMAN-WLU-BOOK 1" then return self~fail("wlu.book header")
  digest = .SHA256~new(body)~digest~lower
  rules = .array~new
  seen = .set~new
  do i = 2 to lines~items - 1
    l = lines[i]~strip
    if l == "" | l~left(1) == "#" then iterate
    parse var l kind a b c d extra
    select
      when kind == "CARD" then do
        if cardId \== "" then return self~fail("line" i || ": a second CARD")
        if a == "" | b == "" | c \== "" then return self~fail("line" i || ": CARD needs an id and a version")
        cardId = a
        cardVersion = b
      end
      when kind == "PLAN" then do
        if monthlyMicro \== "" then return self~fail("line" i || ": a second PLAN")
        if a \== "MONTHLY" | c \== "" then return self~fail("line" i || ": PLAN MONTHLY and an amount of WLU")
        monthlyMicro = .CmWluBook~amount(b)
        if monthlyMicro == "" then return self~fail("line" i || ": not an amount of WLU:" b)
      end
      when kind == "RATE" then do
        fact = a~upper
        if \.CmWluBook~goodFact(fact) then return self~fail("line" i || ": not a fact name:" a)
        if seen~hasIndex(fact) then return self~fail("line" i || ": rated twice:" fact)
        seen~put(fact)
        named~put(fact)
        micro = .CmWluBook~amount(b)
        if micro == "" then return self~fail("line" i || ": not an amount of WLU:" b)
        per = 1
        if c \== "" then do
          if c \== "PER" | \datatype(d, "W") | extra \== "" then return self~fail("line" i || ": RATE FACT WLU PER NUMBER")
          if d < 1 then return self~fail("line" i || ": RATE FACT WLU PER NUMBER")
          per = d + 0
        end
        rules~append(.WLURateRule~new(fact, micro, per))
        if micro > 0 then rated~put(fact)
      end
      otherwise return self~fail("line" i || ": unknown kind" kind)
    end
  end
  if cardId == "" then return self~fail("no CARD line")
  if monthlyMicro == "" then return self~fail("no PLAN line")
  card = .WLURateCard~new(cardId, cardVersion)
  do r over rules
    x = card~addRule(r)
  end
  x = card~seal
  ok = .true
  return
broken:
  return self~fail("wlu.book does not parse:" condition("O")~message)

::method fail private
  expose ok problem
  use strict arg why
  ok = .false
  problem = why
  return .false

::method amount class
  /* an amount of WLU as whole micro-WLU, or "" */
  use strict arg text
  numeric digits 30
  signal on syntax name bad
  t = text~string~strip
  if t == "" | t~length > 16 | t~verify("0123456789.") > 0 then return ""
  if t == "." then return ""
  return .WLUUnits~parse(t) + 0
bad:
  return ""

::method goodFact class
  use strict arg f
  if f == "" | f~length > 80 then return .false
  return f~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-") = 0

::method signText class
  use strict arg bodyLines, keyHex
  body = bodyLines~makeString("L", "0a"x)
  return body || "0a"x || "MAC" .HMACSHA512~digest(keyHex, body) || "0a"x

/* ------------------------------------------------------------------ */
::class CmAllowance public
::constant module_version "0.1-dev34"
::constant module_lastChanged "2026-12-24"
::constant MAX_EXTRA_MICRO 1000000000000     /* a limit for going over: at most 1,000,000 WLU */
::attribute book get
::attribute page                             /* the address of /usage */

::method init
  expose book tenantsRoot clock logSink page saidOnce
  use strict arg book, tenantsRoot, clock, logSink
  page = "/usage"
  saidOnce = .set~new

::method sound
  expose book
  return book~ok

::method sayUnrated
  /* AL10, AL20: a fact that somebody forgot is named, once for each start */
  expose book saidOnce
  use strict arg fact
  if \book~ok then return
  if book~named~hasIndex(fact) | saidOnce~hasIndex(fact) then return
  saidOnce~put(fact)
  self~logLine("allowance: fact" fact "has no rate in card" book~cardId book~cardVersion || "; it is not charged")
  return

::method month private
  expose clock
  return clock~now~isoDate~left(7)

::method nextStart private
  use strict arg month
  parse var month y "-" m
  if m = 12 then return (y + 1) || "-01-01"
  return y || "-" || right(m + 1, 2, "0") || "-01"

::method open private
  expose tenantsRoot
  use strict arg tenant
  if tenant == "" | tenant~length > 64 | tenant~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-") > 0 then raise syntax 88.900 array("usage store: not a tenant id")
  sep = .File~separator
  d = tenantsRoot || sep || tenant
  if \.CmFs~makeDirs(d) then raise syntax 88.900 array("usage store: no folder")
  s = .RexxSqlSqliteSession~open(d || sep || "usage.sqlite")
  do ddl over .array~of("CREATE TABLE IF NOT EXISTS wlu_use (request TEXT PRIMARY KEY, month TEXT, at TEXT, kind TEXT, facts TEXT, card TEXT, card_version TEXT, micro TEXT, state TEXT)", -
      "CREATE TABLE IF NOT EXISTS wlu_setting (name TEXT PRIMARY KEY, value TEXT)")
    r = s~execute(ddl)
    if r~status = "ERROR" then raise syntax 88.900 array("usage DDL failed:" r~message)
  end
  return s

::method q private
  use strict arg s, sql, values = (.array~new)
  binds = .array~new
  do v over values
    binds~append(.array~of("TEXT", v))
  end
  r = s~executeBound(sql, binds)
  if r~status = "ERROR" then raise syntax 88.900 array("usage store:" r~message)
  return r

/* facts: an array of (name, quantity).  Answers (micro, text) for those the card rates; the others are said once. */
::method price private
  expose book saidOnce
  use strict arg facts
  numeric digits 30
  sums = .directory~new
  do f over facts
    n = f[1]~upper
    if sums~hasIndex(n) then sums[n] = sums[n] + f[2]
    else sums[n] = f[2]
  end
  total = 0
  t = ""
  do n over sums~allIndexes~sort
    t = t n || "=" || sums[n]
    r = book~card~quote(.array~of(.WLUFact~new(n, sums[n])))
    if r~ok then total = total + r~value~microWlu
    else if r~code == "WLU_UNMETERED_FACT" then do
      self~sayUnrated(n)
    end
    else raise syntax 88.900 array("usage price:" r~code r~detail)
  end
  return .array~of(total, t~strip)

::method priceOf
  /* the WLU of facts, as text for a person */
  use strict arg facts
  return .WLUUnits~format(self~price(facts)[1])

::method extraMicro private
  use strict arg s
  r = self~q(s, "SELECT value FROM wlu_setting WHERE name = 'extra'")
  if r~rowCount = 0 then return 0
  return r~rows[1]["VALUE"]

::method usedMicro private
  use strict arg s, month
  numeric digits 30
  n = 0
  do row over self~q(s, "SELECT micro FROM wlu_use WHERE month = ?", .array~of(month))~rows
    n = n + row["MICRO"]
  end
  return n

/* the person's month as a WLUAccount: what is used or held is held in it */
::method account private
  expose book
  use strict arg s, tenant, month
  numeric digits 30
  granted = book~monthlyMicro + self~extraMicro(s)
  a = .WLUAccount~new(tenant, granted)
  x = a~hold(min(self~usedMicro(s, month), granted))
  return a

/* "" when there is room for amountMicro, else the words for the person (AL13) */
::method roomFor private
  expose book page
  use strict arg s, tenant, amountMicro
  month = self~month
  if self~account(s, tenant, month)~canHold(amountMicro) then return ""
  extra = self~extraMicro(s)
  t = "this month's allowance of" .WLUUnits~format(book~monthlyMicro) "WLU"
  if extra > 0 then t = t "and your limit of" .WLUUnits~format(extra) "WLU for going over are"
  else t = t "is"
  t = t "used, or too little is left for this. Nothing was done and nothing was charged. The allowance starts again on" self~nextStart(month) || "."
  return t "To go on before that, the user can set a limit for going over at" page || ". A model cannot set it."

::method room
  /* before the work: "" or why not.  Facts known: their charge must fit.  None known: something must be left. */
  use strict arg tenant, facts = .nil
  need = 1
  if facts \== .nil then need = self~price(facts)[1]
  s = self~open(tenant)
  why = self~roomFor(s, tenant, need)
  s~close
  return why

::method hold
  /* AL06: "" when the charge is held, or was for this request before; else why not */
  expose clock book
  use strict arg tenant, request, kind, facts
  p = self~price(facts)
  s = self~open(tenant)
  if self~q(s, "SELECT state FROM wlu_use WHERE request = ?", .array~of(request))~rowCount > 0 then do
    s~close
    return ""
  end
  why = self~roomFor(s, tenant, p[1])
  if why == "" then self~q(s, "INSERT INTO wlu_use (request, month, at, kind, facts, card, card_version, micro, state) VALUES (?,?,?,?,?,?,?,?,'HELD')", -
    .array~of(request, self~month, clock~now~isoDate~left(19) || "Z", kind, p[2], book~cardId, book~cardVersion, p[1]))
  s~close
  return why

::method held
  use strict arg tenant, request
  s = self~open(tenant)
  n = self~q(s, "SELECT state FROM wlu_use WHERE request = ? AND state = 'HELD'", .array~of(request))~rowCount
  s~close
  return n > 0

::method settle
  use strict arg tenant, request
  s = self~open(tenant)
  r = self~q(s, "SELECT * FROM wlu_use WHERE request = ? AND state = 'HELD'", .array~of(request))
  if r~rowCount > 0 then do
    self~q(s, "UPDATE wlu_use SET state = 'SETTLED' WHERE request = ? AND state = 'HELD'", .array~of(request))
    row = r~rows[1]
    self~said(tenant, row["MICRO"], row["FACTS"], request)
  end
  s~close
  return r~rowCount > 0

::method release
  use strict arg tenant, request
  s = self~open(tenant)
  self~q(s, "DELETE FROM wlu_use WHERE request = ? AND state = 'HELD'", .array~of(request))
  s~close
  return .true

::method charge
  /* after an answered plugin call (AL09, AL10, AL14): one charge for all facts of one request */
  expose clock book
  use strict arg tenant, request, kind, facts
  if facts~items = 0 then return .false
  p = self~price(facts)
  if p[1] = 0 then return .false
  s = self~open(tenant)
  new = self~q(s, "SELECT state FROM wlu_use WHERE request = ?", .array~of(request))~rowCount = 0
  if new then do
    self~q(s, "INSERT INTO wlu_use (request, month, at, kind, facts, card, card_version, micro, state) VALUES (?,?,?,?,?,?,?,?,'SETTLED')", -
      .array~of(request, self~month, clock~now~isoDate~left(19) || "Z", kind, p[2], book~cardId, book~cardVersion, p[1]))
    self~said(tenant, p[1], p[2], request)
  end
  s~close
  return new

::method said private
  expose book
  use strict arg tenant, micro, facts, request
  self~logLine("allowance charged tenant" tenant .WLUUnits~format(micro) "WLU facts" facts "request" request "card" book~cardId book~cardVersion)

::method setExtra
  /* AL15: the person's limit for going over; answers "" or why not */
  use strict arg tenant, text
  micro = .CmWluBook~amount(text)
  if micro == "" then return "the limit is an amount of WLU from 0 to 1000000, with at most six decimal places"
  if micro > self~MAX_EXTRA_MICRO then return "the limit is an amount of WLU from 0 to 1000000, with at most six decimal places"
  s = self~open(tenant)
  self~q(s, "DELETE FROM wlu_setting WHERE name = 'extra'")
  self~q(s, "INSERT INTO wlu_setting (name, value) VALUES ('extra', ?)", .array~of(micro))
  s~close
  self~logLine("allowance limit for going over set tenant" tenant .WLUUnits~format(micro) "WLU")
  return ""

::method statement
  /* AL16: the page's content */
  expose book
  use strict arg tenant
  numeric digits 30
  month = self~month
  s = self~open(tenant)
  used = self~usedMicro(s, month)
  extra = self~extraMicro(s)
  rows = self~q(s, "SELECT * FROM wlu_use WHERE month = ? ORDER BY at DESC, rowid DESC LIMIT 100", .array~of(month))~rows
  v = .directory~new
  v["month"] = month
  v["startsAgain"] = self~nextStart(month)
  v["allowanceWlu"] = .WLUUnits~format(book~monthlyMicro)
  v["usedWlu"] = .WLUUnits~format(used)
  v["leftWlu"] = .WLUUnits~format(max(0, book~monthlyMicro - used))
  v["extraWlu"] = .WLUUnits~format(extra)
  v["card"] = book~cardId book~cardVersion
  list = .array~new
  do row over rows
    d = .directory~new
    d["at"] = row["AT"]
    d["kind"] = row["KIND"]
    d["facts"] = row["FACTS"]
    d["wlu"] = .WLUUnits~format(row["MICRO"])
    d["state"] = row["STATE"]
    list~append(d)
  end
  v["charges"] = list
  s~close
  return v

::method logLine private
  expose logSink
  use strict arg text
  if logSink \== .nil then logSink~logLine(text)
  return

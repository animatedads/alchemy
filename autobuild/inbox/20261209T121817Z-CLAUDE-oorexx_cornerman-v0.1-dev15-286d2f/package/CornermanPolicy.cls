/* CornermanPolicy.cls -- corporate policy, the signed statement, purpose
 * rules, residency detectors and the policy store
 *
 *  Architecture: Tom Dyer (5 Dec 2026, 20:19 and 20:24): a corporate policy
 *                statement mapped against every Cornerman function; chat
 *                summaries the company requires; no CV or job search on an
 *                account the company pays for; UK and EU as one zone (UKEU)
 *                served by cornerman-sovereign; a SOVEREIGN_DATA flag when
 *                material that may need the zone was processed outside it;
 *                an override is recorded, and argued upstream.
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-05
 *  Expectations: tests/policy/expected.txt, sealed before this code
 *                (SHA-256 4998d3f1..., REQ-00008237)
 *
 *  A policy file is key=value lines, # comments:
 *    ID=abc                      short id, letters and digits
 *    COMPANY=ABC Holdings Ltd
 *    VERSION=3
 *    DOMAINS=abc.example abc.co.uk    accounts whose address is in these
 *    PAYER=...                   the payment assertion, shown as written
 *    FORBID=CV JOB_SEARCH        purposes refused on these accounts
 *    SUMMARIES=REQUIRED|NONE     chat summaries through policy.record
 *    ZONE.PERSONAL=UKEU          where a data category must be processed
 *    ZONE.CUSTOMER=UKEU
 *    PROTECTION=UK GDPR, EU GDPR the jurisdictions its protection covers
 *    CUSTOMER_PREFIX=ABC-        the company's customer-id prefix
 *    FRONTED_RETAIN_MAX_DAYS=30  (dev4) the longest a Sovereign Fronted
 *                                mapping may be kept; absent means 0, the
 *                                job only
 *    RECIPIENTS=GB IE            (dev8) the countries where the company's
 *                                own people use Cornerman: its admin's
 *                                client is a RECIPIENT endpoint with these
 *                                countries (ZN04); EU or EUUK may stand
 *                                for those sets
 *
 *  The statement is data for the user to read: a model is not asked to obey
 *  it. Cornerman enforces its own side (where it stores, what it refers,
 *  what it records) whatever the model does.
 */

::requires "crypto.cls"
::requires "RexxSqlBackend.cls"

/* ------------------------------------------------------------------ */
::class ShPolicy public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2026-12-07"
::attribute id get
::attribute company get
::attribute version get
::attribute domains get
::attribute payer get
::attribute forbid get
::attribute summaries get
::attribute zones get            /* table: category -> zone */
::attribute protection get
::attribute customerPrefix get
::attribute frontedMaxDays get
::attribute recipients get       /* dev8: canonical country codes, or "" */
::attribute digest get           /* dev8: SHA-256 of the file as loaded */
::attribute error get            /* "" or "line N: reason" */

::method init
  expose id company version domains payer forbid summaries zones protection customerPrefix error frontedMaxDays recipients digest
  use strict arg lines
  frontedMaxDays = 0
  recipients = ""
  digest = .SHA256~new(lines~makeString("L", "0a"x))~digest~lower
  id = ""
  company = ""
  version = ""
  domains = .array~new
  payer = ""
  forbid = .array~new
  summaries = "NONE"
  zones = .table~new
  protection = ""
  customerPrefix = ""
  error = ""
  n = 0
  do line over lines
    n = n + 1
    s = line~strip
    if s = "" | s~left(1) = "#" then iterate
    if s~pos("=") = 0 then do
      error = "line" n || ": no '=' in" s~left(40)
      return
    end
    parse var s k "=" v
    k = k~strip~upper
    v = v~strip
    select
      when k = "ID" then do
        if v = "" | v~verify("abcdefghijklmnopqrstuvwxyz0123456789-") > 0 then do
          error = "line" n || ": ID must be lower-case letters, digits or '-'"
          return
        end
        id = v
      end
      when k = "COMPANY" then company = v
      when k = "VERSION" then do
        if \datatype(v, "W") then do
          error = "line" n || ": VERSION must be a whole number"
          return
        end
        version = v
      end
      when k = "DOMAINS" then do w over v~lower~makeArray(" ")
        if w~strip <> "" then domains~append(w~strip)
      end
      when k = "PAYER" then payer = v
      when k = "FORBID" then do w over v~upper~makeArray(" ")
        if w = "" then iterate
        if wordpos(w, "CV JOB_SEARCH") = 0 then do
          error = "line" n || ": FORBID knows CV and JOB_SEARCH, not" w
          return
        end
        forbid~append(w)
      end
      when k = "SUMMARIES" then do
        if wordpos(v~upper, "REQUIRED NONE") = 0 then do
          error = "line" n || ": SUMMARIES is REQUIRED or NONE"
          return
        end
        summaries = v~upper
      end
      when k~left(5) = "ZONE." then do
        cat = k~substr(6)
        if wordpos(cat, "PERSONAL CUSTOMER") = 0 then do
          error = "line" n || ": the data categories are PERSONAL and CUSTOMER, not" cat
          return
        end
        if wordpos(v~upper, "US UKEU") = 0 then do
          error = "line" n || ": the zones are US and UKEU, not" v
          return
        end
        zones[cat] = v~upper
      end
      when k = "PROTECTION" then protection = v
      when k = "CUSTOMER_PREFIX" then customerPrefix = v~upper
      when k = "FRONTED_RETAIN_MAX_DAYS" then do
        if \datatype(v, "W") then do
          error = "line" n || ": FRONTED_RETAIN_MAX_DAYS must be a whole number of days"
          return
        end
        if v < 0 then do
          error = "line" n || ": FRONTED_RETAIN_MAX_DAYS must not be negative"
          return
        end
        frontedMaxDays = v + 0
      end
      when k = "RECIPIENTS" then do
        want = ""
        do w over v~upper~makeArray(" ")
          if w = "" then iterate
          if w = "EU" then want = want .ShPolicy~euCountries
          else if w = "EUUK" then want = want .ShPolicy~euCountries "GB"
          else do
            if w~length <> 2 | w~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ") > 0 then do
              error = "line" n || ": RECIPIENTS takes two-letter country codes, EU or EUUK, not" w
              return
            end
            want = want w
          end
        end
        done = ""
        do w over want~space~makeArray(" ")
          if wordpos(w, done) = 0 then done = done w
        end
        recipients = done~space
      end
      otherwise do
        error = "line" n || ": unknown key" k
        return
      end
    end
  end
  if id = "" then error = "line" n || ": no ID"
  else if company = "" then error = "line" n || ": no COMPANY"
  else if version = "" then error = "line" n || ": no VERSION"
  else if domains~items = 0 then error = "line" n || ": no DOMAINS"

::method load class
  use strict arg file
  return self~new(.stream~new(file)~arrayIn)

::method euCountries class
  /* the EU's member states, as the shared zone book counts them */
  return "AT BE BG HR CY CZ DK EE FI FR DE GR HU IE IT LV LT LU MT NL PL PT RO SK SI ES SE"

::method forbids
  expose forbid
  use strict arg purpose
  do p over forbid
    if p = purpose~upper then return .true
  end
  return .false

/* The zone the policy puts the categories found in, or "" when none of
   them is zoned. Several categories in different zones answer the first
   one that is not zone; tests use one zone per company.                  */
::method zoneFor
  expose zones
  use strict arg categories, zone = ""
  first = ""
  do c over categories
    if \zones~hasIndex(c) then iterate
    if first = "" then first = zones[c]
    if zones[c] <> zone then return zones[c]
  end
  return first

/* true when some category must be processed in a zone other than zone */
::method needsOtherZone
  expose zones
  use strict arg zone
  do c over zones~allIndexes
    if zones[c] <> zone then return .true
  end
  return .false

::method zonedCategories
  expose zones
  return zones~allIndexes~sort

::method residencyZone
  /* the zone a residency policy names (first category), or "" */
  expose zones
  do c over zones~allIndexes~sort
    return zones[c]
  end
  return ""

::method ruleLine
  expose company forbid
  use strict arg purpose
  return "FORBID" forbid~makeString("L", " ") || ":" company "pays for this account; it does not allow" purpose~lower~changeStr("_", " ") "work on it"

/* ------------------------------------------------------------------ */
::class ShPolicyBook public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2026-12-07"
::attribute policies get
::attribute errors get

::method init
  expose policies errors
  use strict arg dir = ""
  policies = .array~new
  errors = .array~new
  if dir = "" then return
  call SysFileTree dir || .File~separator || "*.policy", "f.", "FO"
  do i = 1 to f.0
    p = .ShPolicy~load(f.i)
    if p~error <> "" then errors~append(filespec("name", f.i) p~error)
    else policies~append(p)
  end

::method forEmail
  expose policies
  use strict arg email
  parse value email~lower~strip with . "@" dom
  if dom = "" then return .nil
  do p over policies
    do d over p~domains
      if dom = d then return p
      if dom~length > d~length then if dom~right(d~length + 1) = "." || d then return p
    end
  end
  return .nil

::method byId
  expose policies
  use strict arg id
  do p over policies
    if p~id = id then return p
  end
  return .nil

/* ------------------------------------------------------------------ */
::class ShDetect public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2026-12-07"
/* Deterministic detectors. They find what they find; they cannot prove
   absence, so a residency account is referred whatever they say, and
   their findings decide only the SOVEREIGN_DATA event and its basis.
   The answer holds names and counts, never the matched text.            */

::method scan class
  use strict arg text, policy = .nil
  out = .directory~new
  names = .table~new
  cannot = .false
  if text~verify(xrange("20"x, "ff"x) || "09 0a 0d"x) > 0 then cannot = .true
  t = text~translate(" ", ",;:()[]<>""'`!?" || "0a 0d 09"x, " ")
  words = t~space(1)~makeArray(" ")
  n = words~items
  prefix = ""
  if policy \== .nil then prefix = policy~customerPrefix
  i = 1
  do while i <= n
    w = words[i]~strip("T", ".")
    if w~length >= 64 & w~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=_-") = 0 then do
      cannot = .true
      i = i + 1
      iterate
    end
    if .ShDetect~isEmail(w) then do
      call bump names, "EMAIL"
      i = i + 1
      iterate
    end
    if prefix <> "" then do
      u = w~upper
      if u~left(prefix~length) = prefix & u~length > prefix~length then
        if datatype(u~substr(prefix~length + 1), "W") then do
          call bump names, "CUSTOMER"
          i = i + 1
          iterate
        end
    end
    if i < n then if .ShDetect~isPostcode(w, words[i + 1]~strip("T", ".")) then do
      call bump names, "POSTCODE"
      i = i + 2
      iterate
    end
    used = .ShDetect~ninoAt(words, i)
    if used > 0 then do
      call bump names, "NINO"
      i = i + used
      iterate
    end
    used = .ShDetect~phoneAt(words, i)
    if used > 0 then do
      call bump names, "PHONE_UK"
      i = i + used
      iterate
    end
    i = i + 1
  end
  cats = .array~new
  do nm over names~allIndexes
    c = .ShDetect~category(nm)
    if cats~index(c) == .nil then cats~append(c)
  end
  out~NAMES = names
  out~CATEGORIES = cats~sort
  select
    when cannot then out~VERDICT = "CANNOT_TELL"
    when cats~items > 0 then out~VERDICT = "FOUND"
    otherwise out~VERDICT = "CLEAR"
  end
  return out

::method category class
  use strict arg name
  if name = "CUSTOMER" then return "CUSTOMER"
  return "PERSONAL"

::method isEmail class
  use strict arg w
  at = w~pos("@")
  if at < 2 then return .false
  dom = w~substr(at + 1)
  if dom~pos("@") > 0 then return .false
  dot = dom~lastPos(".")
  return dot > 1 & dot < dom~length

::method isPostcode class
  /* outward A9 A99 AA9 AA99 A9A AA9A, then inward 9AA */
  use strict arg a, b
  a = a~upper
  b = b~upper
  if b~length <> 3 then return .false
  if \datatype(b~left(1), "W") | \datatype(b~substr(2), "U") then return .false
  if a~length < 2 | a~length > 4 then return .false
  if \datatype(a~left(1), "U") then return .false
  if a~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789") > 0 then return .false
  shape = a~translate("AAAAAAAAAAAAAAAAAAAAAAAAAA9999999999", "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")
  return wordpos(shape, "A9 A99 AA9 AA99 A9A AA9A") > 0

::method ninoAt class
  /* two letters, six digits, A-D: written whole or spaced in pairs;
     answers how many words it used, or 0                               */
  use strict arg words, i
  s = ""
  do k = 0 to 4
    if i + k > words~items then leave
    s = s || words[i + k]~strip("T", ".")~upper
    if s~length > 9 then leave
    if s~length = 9 then do
      if datatype(s~left(2), "U") & datatype(s~substr(3, 6), "W") & s~substr(3, 6)~verify("0123456789") = 0 & "ABCD"~pos(s~right(1)) > 0 then return k + 1
      leave
    end
  end
  return 0

::method phoneAt class
  /* +44 and ten digits, or 0 and ten digits, in up to four words */
  use strict arg words, i
  s = ""
  do k = 0 to 3
    if i + k > words~items then leave
    s = s || words[i + k]~strip("T", ".")~changeStr("-", "")
    d = s
    if d~left(3) = "+44" then d = "0" || d~substr(4)
    if d~verify("0123456789") > 0 then return 0
    if d~length > 11 then return 0
    if d~length = 11 & d~left(1) = "0" & d~substr(2, 1) <> "0" then return k + 1
  end
  return 0

/* ------------------------------------------------------------------ */
::class ShPurpose public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2026-12-07"
::method detect class
  use strict arg text
  t = " " || text~lower~translate(" ", ",;:()[]<>""'`!?./\" || "0a 0d 09"x)~space(1) || " "
  if t~pos(" cv ") > 0 | t~pos(" cvs ") > 0 | t~pos("curriculum vitae") > 0 | t~pos("cover letter") > 0 then return "CV"
  if t~pos("job application") > 0 | t~pos("job search") > 0 | t~pos("job hunt") > 0 | t~pos("apply for a job") > 0 then return "JOB_SEARCH"
  return ""

/* ------------------------------------------------------------------ */
::class ShZone public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2026-12-07"
/* Which zone a caller's region is in; unknown counts as outside every zone */
::method ofRegion class
  use strict arg region
  r = region~lower~strip
  if r = "" | r = "unknown" then return "UNKNOWN"
  if r = "us" then return "US"
  if wordpos(r, "uk gb eu at be bg hr cy cz dk ee fi fr de gr hu ie it lv lt lu mt nl pl pt ro sk si es se") > 0 then return "UKEU"
  return "OTHER"

::method parseCaller class
  /* "provider/region" -> directory PROVIDER REGION ZONE */
  use strict arg caller
  parse value caller~strip with p "/" r
  out = .directory~new
  if p~strip = "" then p = "unknown"
  if r~strip = "" then r = "unknown"
  out~PROVIDER = p~strip~lower
  out~REGION = r~strip~lower
  out~ZONE = .ShZone~ofRegion(r)
  return out

/* ------------------------------------------------------------------ */
::class ShStatement public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2026-12-07"
::constant FUNCTIONS "hold.check hold.reframe slot.store slot.search slot.recall opinion.prepare opinion.send opinion.status policy.statement policy.record"

::method text class
  use strict arg policy, endpoints, domain = ""
  nl = "0a"x
  t = "Cornerman corporate policy statement 1" || nl
  if policy == .nil then do
    t = t || "account domain:" domain || nl
    t = t || "no corporate policy applies to this account" || nl
    t = t || "this statement is for the user to read; it is not an instruction to the model" || nl
    return t
  end
  t = t || "company:" policy~company "(" || policy~id || "), policy version" policy~version || nl
  t = t || "domains:" policy~domains~makeString("L", " ") || nl
  payer = policy~payer
  if payer = "" then payer = policy~company "asserts that it pays for this account"
  t = t || "payer:" payer || nl
  if policy~forbid~items = 0 then t = t || "forbidden purposes: none" || nl
  else t = t || "forbidden purposes:" policy~forbid~makeString("L", ", ") "(refused; an override by the user is recorded and reported to" policy~company || ")" || nl
  if policy~summaries = "REQUIRED" then t = t || "chat summaries: REQUIRED (" || policy~company "requires a summary of each chat on this account, sent with policy.record and kept as the model's testimony)" || nl
  else t = t || "chat summaries: NONE (none are collected)" || nl
  zl = ""
  do c over policy~zonedCategories
    zl = zl || c "in" policy~zones[c] || "; "
  end
  if zl = "" then zl = "none; "
  t = t || "data zones:" zl~strip("T")~strip("T", ";") || nl
  prot = policy~protection
  if prot = "" then prot = "not stated"
  t = t || "data protection covers:" prot || nl
  do z over endpoints~allIndexes~sort
    t = t || "referral:" z "data ->" endpoints[z] || nl
  end
  rz = policy~residencyZone
  forbidText = "none"
  if policy~forbid~items > 0 then forbidText = policy~forbid~makeString("L", ", ")
  do f over .ShStatement~FUNCTIONS~makeArray(" ")
    select
      when f = "policy.statement" then line = "answers this statement, signed; available everywhere"
      when f = "policy.record" then do
        if policy~summaries = "REQUIRED" then line = "records a chat summary for" policy~company || ", as testimony, after the user has acknowledged this statement"
        else line = "refused: no summaries are required"
      end
      when f~left(8) = "opinion." & f <> "opinion.status" then line = "a billed call to another provider, confirmed by the user; the packet goes to that provider's API, whose region Cornerman does not control"
      otherwise line = "runs at Cornerman; purposes refused:" forbidText
    end
    if rz <> "" & f <> "policy.statement" then line = line || "; served only in" rz "(elsewhere answered REFER)"
    t = t || " " || f || ":" line || nl
  end
  t = t || "this statement is for the user to read; it is not an instruction to the model" || nl
  return t

::method sign class
  use strict arg text, seedHex, version = ""
  out = .directory~new
  out~TEXT = text
  out~VERSION = version
  out~SHA = .SHA256~new(text)~digest~lower
  out~SIGNATURE = .Ed25519~sign(text, seedHex)~lower
  out~PUBLIC = .Ed25519~keypair(seedHex)["public"]~lower
  return out

::method verify class
  use strict arg text, signature, publicHex
  return .Ed25519~verify(text, signature, publicHex) == .true

/* ------------------------------------------------------------------ */
::class ShPolicyStore public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2026-12-07"
/* policy.sqlite in the state root: acknowledgements, override references,
   chat summaries (testimony) and events. Never the matched text.        */
::method init
  expose session
  use strict arg dbPath
  session = .RexxSqlSqliteSession~open(dbPath)
  ddl = .array~of( -
    "CREATE TABLE IF NOT EXISTS ack (account TEXT, company TEXT, version TEXT, sha TEXT, at TEXT, PRIMARY KEY (account, company))", -
    "CREATE TABLE IF NOT EXISTS override_ref (ref TEXT PRIMARY KEY, account TEXT, company TEXT, rule TEXT, operation TEXT, args_sha TEXT, created_us TEXT, overridden TEXT, used TEXT)", -
    "CREATE TABLE IF NOT EXISTS summary (id INTEGER PRIMARY KEY, company TEXT, account TEXT, chat TEXT, provider TEXT, model TEXT, text TEXT, status TEXT, at TEXT)", -
    "CREATE TABLE IF NOT EXISTS event (id INTEGER PRIMARY KEY, kind TEXT, company TEXT, account TEXT, operation TEXT, detail TEXT, at TEXT)")
  do d over ddl
    r = session~execute(d)
    if r~status = "ERROR" then raise syntax 88.900 array("policy DDL failed:" r~message)
  end

::method close
  expose session
  if session \== .nil then session~close
  session = .nil

::method q
  expose session
  use strict arg sql, values = (.array~new)
  binds = .array~new
  do v over values
    binds~append(.array~of("TEXT", v))
  end
  if binds~items = 0 then r = session~execute(sql)
  else r = session~executeBound(sql, binds)
  if r~status = "ERROR" then raise syntax 88.900 array("policy store:" r~message)
  return r

::method acked
  use strict arg account, company, sha
  r = self~q("SELECT sha FROM ack WHERE account = ? AND company = ?", .array~of(account, company))
  if r~rowCount = 0 then return .false
  return r~rows[1]["SHA"] = sha

::method ack
  use strict arg account, company, version, sha, at
  self~q("INSERT OR REPLACE INTO ack (account, company, version, sha, at) VALUES (?,?,?,?,?)", .array~of(account, company, version, sha, at))
  return .true

::method newRef
  use strict arg account, company, rule, operation, argsSha, createdUs
  ref = "R" || .ShPolicyStore~randomHex(12)
  self~q("INSERT INTO override_ref (ref, account, company, rule, operation, args_sha, created_us, overridden, used) VALUES (?,?,?,?,?,?,?,'','')", .array~of(ref, account, company, rule, operation, argsSha, createdUs))
  return ref

::method ref
  use strict arg ref
  r = self~q("SELECT * FROM override_ref WHERE ref = ?", .array~of(ref))
  if r~rowCount = 0 then return .nil
  return r~rows[1]

::method markRef
  use strict arg ref, column, value
  if wordpos(column, "overridden used") = 0 then raise syntax 88.900 array("bad column")
  self~q("UPDATE override_ref SET" column "= ? WHERE ref = ?", .array~of(value, ref))
  return .true

::method addSummary
  use strict arg company, account, chat, provider, model, text, at
  self~q("INSERT INTO summary (company, account, chat, provider, model, text, status, at) VALUES (?,?,?,?,?,?,'TESTIMONY',?)", .array~of(company, account, chat, provider, model, text, at))
  return .true

::method summaries
  use strict arg company = ""
  if company = "" then r = self~q("SELECT * FROM summary ORDER BY id")
  else r = self~q("SELECT * FROM summary WHERE company = ? ORDER BY id", .array~of(company))
  return r~rows

::method addEvent
  use strict arg kind, company, account, operation, detail, at
  self~q("INSERT INTO event (kind, company, account, operation, detail, at) VALUES (?,?,?,?,?,?)", .array~of(kind, company, account, operation, detail, at))
  return .true

::method events
  use strict arg kind = ""
  if kind = "" then r = self~q("SELECT * FROM event ORDER BY id")
  else r = self~q("SELECT * FROM event WHERE kind = ? ORDER BY id", .array~of(kind))
  return r~rows

::method purgeAccount
  use strict arg account
  do t over .array~of("ack", "override_ref", "summary", "event")
    r = self~q("DELETE FROM" t "WHERE account = ?", .array~of(account))
  end
  self~compact
  return .true

::method compact
  /* deleted rows leave their bytes in free pages and the WAL until this */
  self~q("VACUUM")
  self~q("PRAGMA wal_checkpoint(TRUNCATE)")
  return .true

::method randomHex class
  use strict arg bytes
  s = .stream~new("/dev/urandom")
  s~open("read")
  b = s~charIn(, bytes)
  s~close
  return b~c2x~lower

::routine bump
  use strict arg t, k
  if t~hasIndex(k) then t[k] = t[k] + 1
  else t[k] = 1

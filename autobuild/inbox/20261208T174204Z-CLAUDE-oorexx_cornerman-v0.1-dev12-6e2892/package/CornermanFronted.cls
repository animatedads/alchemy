/* CornermanFronted.cls -- Sovereign Fronted: pseudonymise a sheet in the
 * zone, let a model outside the zone work on handles, map back in the zone
 *
 *  Architecture: Tom Dyer (5 Dec 2026, 20:33, 20:36, 20:45, 20:50): the user
 *                uploads the sheet to cornerman-sovereign's own page; names
 *                and identifiers become handles; the model works on handles
 *                and hands its work back; the zone node maps the handles back
 *                and delivers in the UK. Formats .xlsx, .ods and .csv; binary
 *                .xls is not supported. How long the mapping is kept is an
 *                option the model negotiates.
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-05
 *  Expectations: tests/fronted/expected.txt, sealed before this code
 *                (SHA-256 c2aeef29..., REQ-00008243)
 *
 *  This is pseudonymisation, not anonymisation: the mapping exists, in the
 *  zone, encrypted at rest (ChaCha20, HMAC-SHA-512, keys derived from the
 *  vault master key; no new key). A model's work comes back as testimony and
 *  is delivered as proposals for review.
 *
 *  dev7 (files and storage, FS01-FS16, REQ-00008337; Claude (Opus 5.5)):
 *  the sheet arrives by a one-use upload ticket and the delivery leaves by a
 *  one-use download ticket (CornermanFiles.cls, routes in CornermanRoutes.cls).
 *  No method here takes a path from a caller. The upload, the pseudonymised
 *  copy, the model's return and the delivery are sealed at rest (ShFileBox);
 *  a sheet is opened in clear only in a scratch folder of the state root for
 *  the moment it is read or written, then deleted.
 */

::requires "crypto.cls"
::requires "RexxSqlBackend.cls"
::requires "CornermanPolicy.cls"
::requires "SpreadsheetInterchange.cls"
::requires "SleeperHoldVault.cls"
::requires "WireUIProtocol.cls"
::requires "SleeperHoldOpinion.cls"
::requires "CornermanFiles.cls"

/* ------------------------------------------------------------------ */
::class ShSheet public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-08"
/* A sheet as header names and rows of strings, read from and written to
   .xlsx, .ods and .csv through oorexx_spreadsheet_intentions.            */

::method formatOf class
  use strict arg path
  ext = filespec("E", path)~lower
  if wordpos(ext, "xlsx ods csv") > 0 then return ext
  return ""

::method read class
  /* directory COLUMNS (array), ROWS (array of arrays) */
  use strict arg path
  fmt = .ShSheet~formatOf(path)
  out = .directory~new
  out~COLUMNS = .array~new
  out~ROWS = .array~new
  if fmt = "csv" then do
    t = .SpreadsheetInterchange~readCsv(path)
    cols = t~columns
    out~COLUMNS = cols
    do row over t~rows
      r = .array~new
      do c over cols
        v = ""
        if row~hasIndex(c) then v = row[c]
        r~append(v~string)
      end
      out~ROWS~append(r)
    end
    return out
  end
  wb = .SpreadsheetReader~open(path)
  sh = wb~sheets[1]
  do c = 1 to sh~maxColumn
    cell = sh~cellAt(1, c)
    h = ""
    if cell \== .nil then h = cell~semanticValue~string
    out~COLUMNS~append(h)
  end
  do r = 2 to sh~maxRow
    row = .array~new
    blank = .true
    do c = 1 to sh~maxColumn
      cell = sh~cellAt(r, c)
      v = ""
      if cell \== .nil then v = cell~semanticValue~string
      if v <> "" then blank = .false
      row~append(v)
    end
    if \blank then out~ROWS~append(row)
  end
  return out

::method write class
  /* every value as text; a CSV value that would open as a formula is
     prefixed with an apostrophe (spreadsheets show it as text)           */
  use strict arg path, columns, rows
  fmt = .ShSheet~formatOf(path)
  data = .SpreadsheetTableData~new("Delivery", columns)
  do r over rows
    d = .directory~new
    do i = 1 to columns~items
      v = ""
      if i <= r~items then v = r[i]~string
      if fmt = "csv" then v = .ShSheet~csvSafe(v)
      d~put(v, columns[i])
    end
    data~addRow(d)
  end
  select
    when fmt = "xlsx" then .SpreadsheetInterchange~writeXlsx(data, path)
    when fmt = "ods" then .SpreadsheetInterchange~writeOds(data, path)
    otherwise .SpreadsheetInterchange~writeCsv(data, path)
  end
  return path

::method csvSafe class
  use strict arg v
  if v = "" then return v
  if pos(v~left(1), "=+-@" || "09 0d"x) = 0 then return v
  if datatype(v, "N") then return v
  return "'" || v

::method csvText class
  /* columns and rows as CSV text, for an MCP answer */
  use strict arg columns, rows
  w = .SpreadsheetDelimitedWriter~new
  nl = "0a"x
  t = w~line(columns, ",") || nl
  do r over rows
    t = t || w~line(r, ",") || nl
  end
  return t

::method parseCsvText class
  use strict arg text
  tmp = SysTempFileName("/tmp/cm_fronted_????????.csv")
  s = .stream~new(tmp)
  s~open("write replace")
  s~charOut(text)
  s~close
  out = .ShSheet~read(tmp)
  call SysFileDelete tmp
  return out

/* ------------------------------------------------------------------ */
::class ShFrontedRoles public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-08"
::constant IDENT_WORDS "name surname forename firstname lastname fullname patient customer client nhs nino email e-mail phone mobile telephone tel address street"
::constant IDENT_PHRASES "first name|last name|full name|nhs number|ni number|national insurance|e mail|street address"
::constant QUASI_PHRASES "dob|date of birth|birth|postcode|post code|zip"

::method propose class
  /* a role for each column, from its header, else from its cells */
  use strict arg columns, rows
  out = .array~new
  do i = 1 to columns~items
    out~append(.ShFrontedRoles~forColumn(columns[i], rows, i))
  end
  return out

::method forColumn class
  use strict arg header, rows, col
  h = " " || header~lower~translate(" ", "_-./()#:")~space(1) || " "
  do p over .ShFrontedRoles~QUASI_PHRASES~makeArray("|")
    if h~pos(" " || p || " ") > 0 then return "QUASI"
  end
  do p over .ShFrontedRoles~IDENT_PHRASES~makeArray("|")
    if h~pos(" " || p || " ") > 0 then return "IDENTIFIER"
  end
  do w over .ShFrontedRoles~IDENT_WORDS~makeArray(" ")
    if h~pos(" " || w || " ") > 0 then return "IDENTIFIER"
  end
  /* from the cells: most non-blank cells hold an identifier or a postcode */
  n = 0
  ident = 0
  post = 0
  do r over rows
    if col > r~items then iterate
    v = r[col]
    if v~strip = "" then iterate
    n = n + 1
    d = .ShDetect~scan(v)
    if d~NAMES~hasIndex("EMAIL") | d~NAMES~hasIndex("NINO") | d~NAMES~hasIndex("PHONE_UK") then ident = ident + 1
    else if d~NAMES~hasIndex("POSTCODE") then post = post + 1
  end
  if n > 0 & ident * 2 >= n then return "IDENTIFIER"
  if n > 0 & post * 2 >= n then return "QUASI"
  return "KEEP"

/* ------------------------------------------------------------------ */
::class ShFronted public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-08"
::constant HANDLE_PREFIX "CUS-"
::constant JOB_EXPIRY_SECONDS 604800        /* a JOB that never completes: 7 days */
::constant DEFAULT_CEILING_DAYS 30          /* an account under no company policy */
::constant WITHHELD "[WITHHELD]"
::constant REVIEW "model-proposed, for review"

::constant KINDS "upload model result delivery"

::method init
  expose root encKey macKey clock policyStore logger baseUrl box
  use strict arg root, vaultMasterHex, clock, policyStore, logger, baseUrl
  encKey = .HMACSHA512~digest(vaultMasterHex, "cornerman-fronted-encrypt")~left(64)
  macKey = .HMACSHA512~digest(vaultMasterHex, "cornerman-fronted-mac")
  box = .ShFileBox~new(vaultMasterHex)

::method note private
  expose logger
  use strict arg text
  if logger \== .nil then logger~logLine(text)

/* ---- the store: one per tenant, in the tenant's folder (moves with it) */
::method dir private
  expose root
  use strict arg tenant
  d = root || .File~separator || "tenants" || .File~separator || tenant || .File~separator || "fronted"
  call mkdirs d
  return d

/* ---- dev7: a job's files, sealed at rest (FS09) --------------------- */
::method fileOf private
  use strict arg tenant, jobId, kind
  return self~dir(tenant) || .File~separator || jobId || "." || kind

::method putFile private
  expose box
  use strict arg tenant, jobId, kind, bytes
  return box~write(self~fileOf(tenant, jobId, kind), bytes, tenant || "/" || jobId || "." || kind)

::method getFile private
  expose box
  use strict arg tenant, jobId, kind
  return box~read(self~fileOf(tenant, jobId, kind), tenant || "/" || jobId || "." || kind)

::method dropFiles private
  use strict arg tenant, jobId, kinds = (self~KINDS)
  do k over kinds~makeArray(" ")
    call SysFileDelete self~fileOf(tenant, jobId, k)
  end

::method bytesOf
  /* sealed Fronted files of a tenant: count and bytes (FS06, FS13) */
  use strict arg tenant
  out = .directory~new
  out~FILES = 0
  out~BYTES = 0
  d = self~dir(tenant)
  call SysFileTree d || .File~separator || "J*", "f.", "FL"
  do i = 1 to f.0
    parse var f.i . . size .
    out~FILES = out~FILES + 1
    out~BYTES = out~BYTES + size
  end
  return out

::method sheetFrom private
  /* a sealed sheet opened for the moment it is read (FS09) */
  expose root
  use strict arg tenant, jobId, kind, fmt
  bytes = self~getFile(tenant, jobId, kind)
  if bytes == .nil then return .nil
  work = self~scratch
  f = work || .File~separator || "sheet." || fmt
  call writeBytes f, bytes
  signal on syntax name unreadable
  sheet = .ShSheet~read(f)
  signal off syntax
  call clearScratch work
  return sheet
unreadable:
  call clearScratch work
  return .nil

::method sheetTo private
  /* a sheet written, sealed, and its clear copy deleted */
  use strict arg tenant, jobId, kind, fmt, columns, rows
  work = self~scratch
  f = work || .File~separator || "sheet." || fmt
  .ShSheet~write(f, columns, rows)
  bytes = readBytes(f)
  call clearScratch work
  self~putFile(tenant, jobId, kind, bytes)
  return bytes

::method csvInScratch private
  /* the model's CSV read in the state root's scratch, not /tmp (FS09) */
  use strict arg text
  work = self~scratch
  f = work || .File~separator || "return.csv"
  call writeBytes f, text
  sheet = .ShSheet~read(f)
  call clearScratch work
  return sheet

::method scratch private
  /* a private folder in the state root, never /tmp */
  expose root
  d = root || .File~separator || ".work" || .File~separator || .ShKeyVault~randomHex(12)
  call mkdirs d
  return d

::method open private
  use strict arg tenant
  s = .RexxSqlSqliteSession~open(self~dir(tenant) || .File~separator || "fronted.sqlite")
  ddl = .array~of( -
    "CREATE TABLE IF NOT EXISTS job (id TEXT PRIMARY KEY, account TEXT, status TEXT, format TEXT, retain_proposed TEXT, reason TEXT, retain_agreed TEXT, mapping TEXT, reuse TEXT, roles TEXT, columns TEXT, created_us TEXT, prepared_us TEXT, confirmed_us TEXT, returned_us TEXT, delivered_us TEXT, confirmed_by TEXT, rows_n TEXT, withheld TEXT, handles TEXT, unknown TEXT, leaks TEXT, pending_retain TEXT, pending_reason TEXT)", -
    "CREATE TABLE IF NOT EXISTS mapping (id TEXT PRIMARY KEY, account TEXT, retain TEXT, expires_us TEXT, deleted TEXT)", -
    "CREATE TABLE IF NOT EXISTS handle (mapping TEXT, handle TEXT, keyhash TEXT, nonce TEXT, cipher TEXT, tag TEXT, PRIMARY KEY (mapping, handle))", -
    "CREATE INDEX IF NOT EXISTS handle_key ON handle (mapping, keyhash)")
  do d over ddl
    r = s~execute(d)
    if r~status = "ERROR" then raise syntax 88.900 array("fronted DDL failed:" r~message)
  end
  /* dev7: the upload's display label (FS04); added once to older stores */
  if s~execute("SELECT label FROM job LIMIT 0")~status = "ERROR" then x = s~execute("ALTER TABLE job ADD COLUMN label TEXT DEFAULT ''")
  return s

::method q private
  use strict arg s, sql, values = (.array~new)
  binds = .array~new
  do v over values
    binds~append(.array~of("TEXT", v~string))
  end
  if binds~items = 0 then r = s~execute(sql)
  else r = s~executeBound(sql, binds)
  if r~status = "ERROR" then raise syntax 88.900 array("fronted store:" r~message)
  return r

::method job private
  use strict arg s, jobId, account
  r = self~q(s, "SELECT * FROM job WHERE id = ? AND account = ?", .array~of(jobId, account))
  if r~rowCount = 0 then return .nil
  return r~rows[1]

::method jobOf
  /* the job row of an account's job, or .nil (dev7: tickets are minted only
     for a job of the account)                                           */
  use strict arg acc, jobId
  s = self~open(acc~TENANT)
  j = self~job(s, jobId, acc~ACCOUNT)
  s~close
  return j

::method set private
  use strict arg s, jobId, column, value
  self~q(s, "UPDATE job SET" column "= ? WHERE id = ?", .array~of(value, jobId))

::method now private
  expose clock
  numeric digits 20
  return clock~now~fullDate

::method ceiling
  /* days the company allows the mapping to be kept; JOB is 0 */
  use strict arg pol
  if pol == .nil then return self~DEFAULT_CEILING_DAYS
  return pol~frontedMaxDays

::method retainDays class
  /* "JOB" or a whole number of days: answers the days (JOB = 0), or -1 */
  use strict arg v
  v = v~string~strip~upper
  if v = "" | v = "JOB" then return 0
  if datatype(v, "W") then if v >= 0 then return v + 0
  return -1

::method handle class
  /* CUS- and six random letters: no digit, so no row number fits in it */
  s = .stream~new("/dev/urandom")
  s~open("read")
  h = ""
  do while h~length < 6
    b = s~charIn(, 16)
    do i = 1 to b~length while h~length < 6
      n = b~substr(i, 1)~c2d
      if n < 234 then h = h || "ABCDEFGHIJKLMNOPQRSTUVWXYZ"~substr(n // 26 + 1, 1)
    end
  end
  s~close
  return .ShFronted~HANDLE_PREFIX || h

/* ---- fronted.open (MCP) ------------------------------------------- */
::method openJob
  expose baseUrl
  use strict arg acc, pol, args
  retain = argOf(args, "retain")
  reason = argOf(args, "reason")
  reuse = argOf(args, "reuseJob")
  days = .ShFronted~retainDays(retain)
  if days < 0 then return .WireUIResult~failure("BAD_ARGS", "retain is JOB or a whole number of days")
  ceiling = self~ceiling(pol)
  if days > ceiling then return .WireUIResult~failure("RETENTION_OVER_POLICY", "the mapping may be kept at most" ceiling "days for this account (0 means for the job only)", dir1("ceilingDays", ceiling))
  if days > 0 & reason = "" then return .WireUIResult~failure("BAD_ARGS", "a retention in days needs a reason the user will read")
  s = self~open(acc~TENANT)
  mapping = ""
  if reuse <> "" then do
    old = self~job(s, reuse, acc~ACCOUNT)
    if old == .nil then do
      s~close
      return .WireUIResult~failure("UNKNOWN_JOB", "no earlier job of this account with that id")
    end
    m = self~q(s, "SELECT * FROM mapping WHERE id = ?", .array~of(old["MAPPING"]))
    alive = m~rowCount > 0
    if alive then alive = m~rows[1]["DELETED"] = "" & m~rows[1]["RETAIN"] > 0
    if \alive then do
      s~close
      return .WireUIResult~failure("MAPPING_EXPIRED", "the earlier job's mapping has been deleted; identifiers will get new handles")
    end
    mapping = old["MAPPING"]
  end
  id = "J" || .ShPolicyStore~randomHex(8)
  if days = 0 then rp = "JOB"
  else rp = days
  self~q(s, "INSERT INTO job (id, account, status, retain_proposed, reason, reuse, mapping, created_us, rows_n, withheld, handles, unknown, leaks) VALUES (?,?,'OPEN',?,?,?,?,?,0,0,0,0,0)", .array~of(id, acc~ACCOUNT, rp, reason, reuse, mapping, self~now))
  s~close
  url = baseUrl || "/fronted/upload?j=" || id
  self~note("fronted open job" id "retain proposed" rp)
  v = .directory~new
  v["jobId"] = id
  v["uploadUrl"] = url
  v["retainProposed"] = rp
  v["note"] = "Give the user this link. The sheet is uploaded there, in the UK/EU zone; it never passes through this connection."
  return .WireUIResult~success(v, "OPEN")

/* ---- the upload page (user channel) -------------------------------- */
::method uploadPage
  use strict arg acc, jobId
  s = self~open(acc~TENANT)
  j = self~job(s, jobId, acc~ACCOUNT)
  s~close
  if j == .nil then return .WireUIResult~failure("UNKNOWN_JOB", "no such job on this account")
  rp = j["RETAIN_PROPOSED"]
  if rp = "JOB" then rt = "for this job only: deleted when you download the result"
  else rt = rp "days, so follow-up jobs keep the same handles"
  nl = "0a"x
  t = "Cornerman Sovereign Fronted: upload a sheet (.xlsx, .ods or .csv)" || nl
  t = t || "Your sheet stays in the UK/EU zone. Names and other identifiers are replaced by handles before the model sees anything." || nl
  t = t || "The model proposes keeping the mapping from handles back to identifiers " || rt || "." || nl
  if j["REASON"] <> "" then t = t || "The model's reason: " || j["REASON"] || nl
  t = t || "You may shorten this; it cannot be made longer here." || nl
  t = t || "This is pseudonymisation, not anonymisation: the mapping exists, kept in the zone, encrypted." || nl
  return .WireUIResult~success(dir2("page", t, "retainProposed", rp), "PAGE")

/* dev7: the upload route's business (FS03-FS06). The bytes are checked by
   content, sized against the limits, and sealed under a server-chosen name;
   the client's file name is a display label only.                       */
::method storeUpload
  use strict arg acc, jobId, bytes, label, maxBytes, tenantMaxBytes
  s = self~open(acc~TENANT)
  j = self~job(s, jobId, acc~ACCOUNT)
  if j == .nil then do
    s~close
    return .WireUIResult~failure("UNKNOWN_JOB", "no such job on this account")
  end
  if j["STATUS"] <> "OPEN" & j["STATUS"] <> "PREPARED" then do
    s~close
    return .WireUIResult~failure("WRONG_STATE", "this job already has its sheet")
  end
  if bytes~length > maxBytes then do
    s~close
    return .WireUIResult~failure("TOO_LARGE", "a sheet may be at most" maxBytes "bytes")
  end
  held = self~bytesOf(acc~TENANT)~BYTES
  old = self~fileOf(acc~TENANT, jobId, "upload")
  if .File~new(old)~exists then held = held - .File~new(old)~length
  if held + bytes~length > tenantMaxBytes then do
    s~close
    return .WireUIResult~failure("QUOTA", "this account's Fronted files would pass" tenantMaxBytes "bytes; finish or let earlier jobs expire first")
  end
  fmt = .ShFileBox~sniff(bytes)
  if fmt = "xls" then do
    s~close
    return .WireUIResult~failure("UNSUPPORTED_FORMAT", "binary .xls is not supported: save the sheet as .xlsx or .ods and upload that")
  end
  if fmt = "" then do
    s~close
    return .WireUIResult~failure("UNSUPPORTED_FORMAT", "upload .xlsx, .ods or .csv")
  end
  self~putFile(acc~TENANT, jobId, "upload", bytes)
  self~set(s, jobId, "format", fmt)
  self~set(s, jobId, "label", label)
  self~set(s, jobId, "status", "OPEN")
  s~close
  self~note("fronted upload stored job" jobId "format" fmt "bytes" bytes~length)
  return .WireUIResult~success(dir2("format", fmt, "bytes", bytes~length), "UPLOADED")

/* Step 1 of the upload: read the sheet and propose a role for each column.
   Nothing is pseudonymised or released until the user confirms (step 2).
   dev7: the job names the sheet; no path is taken from anyone (FS01).    */
::method prepare
  use strict arg acc, jobId
  s = self~open(acc~TENANT)
  j = self~job(s, jobId, acc~ACCOUNT)
  if j == .nil then do
    s~close
    return .WireUIResult~failure("UNKNOWN_JOB", "no such job on this account")
  end
  if j["STATUS"] <> "OPEN" & j["STATUS"] <> "PREPARED" then do
    s~close
    return .WireUIResult~failure("WRONG_STATE", "this job already has its sheet")
  end
  fmt = j["FORMAT"]
  if fmt = "" | \.File~new(self~fileOf(acc~TENANT, jobId, "upload"))~exists then do
    s~close
    return .WireUIResult~failure("NO_UPLOAD", "upload the sheet first")
  end
  sheet = self~sheetFrom(acc~TENANT, jobId, "upload", fmt)
  if sheet == .nil then do
    s~close
    return .WireUIResult~failure("UNREADABLE", "the sheet could not be read")
  end
  if sheet~COLUMNS~items = 0 then do
    s~close
    return .WireUIResult~failure("EMPTY", "the sheet has no header row")
  end
  roles = .ShFrontedRoles~propose(sheet~COLUMNS, sheet~ROWS)
  self~set(s, jobId, "status", "PREPARED")
  self~set(s, jobId, "prepared_us", self~now)
  self~set(s, jobId, "columns", .ShFronted~packList(sheet~COLUMNS))
  self~set(s, jobId, "roles", .ShFronted~packList(roles))
  s~close
  v = .directory~new
  v["columns"] = sheet~COLUMNS
  v["roles"] = roles
  v["rows"] = sheet~ROWS~items
  v["label"] = j["LABEL"]
  self~note("fronted prepare job" jobId "format" fmt "columns" sheet~COLUMNS~items "rows" sheet~ROWS~items)
  return .WireUIResult~success(v, "ROLES_PROPOSED")

/* Step 2: the user confirms the roles and the retention. roles: an array
   in column order (IDENTIFIER, QUASI, KEEP, DROP), or .nil for those
   proposed. retain: JOB or days, no longer than the model proposed.     */
::method confirm
  expose clock
  use strict arg acc, jobId, roles, retain
  numeric digits 20
  s = self~open(acc~TENANT)
  j = self~job(s, jobId, acc~ACCOUNT)
  if j == .nil then do
    s~close
    return .WireUIResult~failure("UNKNOWN_JOB", "no such job on this account")
  end
  if j["STATUS"] <> "PREPARED" then do
    s~close
    return .WireUIResult~failure("WRONG_STATE", "upload the sheet first")
  end
  days = .ShFronted~retainDays(retain)
  proposed = .ShFronted~retainDays(j["RETAIN_PROPOSED"])
  if days < 0 | days > proposed then do
    s~close
    return .WireUIResult~failure("RETENTION_LONGER_THAN_PROPOSED", "the retention can be shortened here, not lengthened")
  end
  if roles == .nil then roles = .ShFronted~unpackList(j["ROLES"])
  columns = .ShFronted~unpackList(j["COLUMNS"])
  if roles~items <> columns~items then do
    s~close
    return .WireUIResult~failure("BAD_ROLES", "one role for each column")
  end
  do r over roles
    if wordpos(r, "IDENTIFIER QUASI KEEP DROP") = 0 then do
      s~close
      return .WireUIResult~failure("BAD_ROLES", "roles are IDENTIFIER, QUASI, KEEP or DROP")
    end
  end
  if roles~index("IDENTIFIER") == .nil then do
    s~close
    return .WireUIResult~failure("BAD_ROLES", "at least one IDENTIFIER column is needed")
  end
  sheet = self~sheetFrom(acc~TENANT, jobId, "upload", j["FORMAT"])
  if sheet == .nil then do
    s~close
    return .WireUIResult~failure("UNREADABLE", "the sheet could not be read")
  end
  /* the mapping: reused, or new */
  mapping = j["MAPPING"]
  if mapping = "" then do
    mapping = "M" || .ShPolicyStore~randomHex(8)
    if days = 0 then exp = ""
    else exp = self~now + days * 86400 * 1000000
    self~q(s, "INSERT INTO mapping (id, account, retain, expires_us, deleted) VALUES (?,?,?,?,'')", .array~of(mapping, acc~ACCOUNT, days, exp))
  end
  /* identifier values in this sheet, for the free-text check */
  identValues = .array~new
  do row over sheet~ROWS
    do c = 1 to columns~items
      if roles[c] = "IDENTIFIER" & c <= row~items then if row[c]~strip~length >= 3 then identValues~append(row[c]~strip)
    end
  end
  outCols = .array~of("handle")
  do c = 1 to columns~items
    if roles[c] = "KEEP" | (roles[c] = "QUASI" & .ShFronted~quasiRule(columns[c]) <> "") then outCols~append(columns[c])
  end
  outRows = .array~new
  withheld = 0
  issued = 0
  jobDate = clock~now
  do row over sheet~ROWS
    tuple = ""
    do c = 1 to columns~items
      if roles[c] <> "IDENTIFIER" then iterate
      v = ""
      if c <= row~items then v = row[c]~strip
      tuple = tuple || v || "1f"x
    end
    h = self~handleFor(s, mapping, tuple)
    if h~left(1) = "+" then do
      h = h~substr(2)
      issued = issued + 1
    end
    out = .array~of(h)
    do c = 1 to columns~items
      v = ""
      if c <= row~items then v = row[c]
      select
        when roles[c] = "KEEP" then do
          if .ShFronted~mustWithhold(v, identValues) then do
            v = self~WITHHELD
            withheld = withheld + 1
          end
          out~append(v)
        end
        when roles[c] = "QUASI" then do
          rule = .ShFronted~quasiRule(columns[c])
          if rule = "" then iterate
          v = .ShFronted~coarsen(rule, v, jobDate)
          if v = "" then do
            v = self~WITHHELD
            withheld = withheld + 1
          end
          else if .ShFronted~mustWithhold(v, identValues) then do
            v = self~WITHHELD
            withheld = withheld + 1
          end
          out~append(v)
        end
        otherwise nop
      end
    end
    outRows~append(out)
  end
  x = self~sheetTo(acc~TENANT, jobId, "model", "csv", outCols, outRows)
  self~dropFiles(acc~TENANT, jobId, "upload")
  self~set(s, jobId, "status", "READY")
  self~set(s, jobId, "mapping", mapping)
  self~set(s, jobId, "roles", .ShFronted~packList(roles))
  if days = 0 then self~set(s, jobId, "retain_agreed", "JOB")
  else self~set(s, jobId, "retain_agreed", days)
  self~set(s, jobId, "confirmed_us", self~now)
  self~set(s, jobId, "confirmed_by", acc~ACCOUNT)
  self~set(s, jobId, "rows_n", sheet~ROWS~items)
  self~set(s, jobId, "withheld", withheld)
  self~set(s, jobId, "handles", issued)
  s~close
  self~note("fronted confirm job" jobId "rows" sheet~ROWS~items "withheld" withheld "handles issued" issued)
  return .WireUIResult~success(dir2("rows", sheet~ROWS~items, "withheld", withheld), "READY")

::method handleFor private
  /* the handle for an identifier tuple: reused when the mapping has it;
     a new one answers with a leading "+"                                */
  expose encKey macKey
  use strict arg s, mapping, tuple
  key = .HMACSHA512~digest(macKey, mapping || "|" || tuple)~lower
  r = self~q(s, "SELECT handle FROM handle WHERE mapping = ? AND keyhash = ?", .array~of(mapping, key))
  if r~rowCount > 0 then return r~rows[1]["HANDLE"]
  do forever
    h = .ShFronted~handle
    if self~q(s, "SELECT handle FROM handle WHERE mapping = ? AND handle = ?", .array~of(mapping, h))~rowCount = 0 then leave
  end
  nonce = .ShKeyVault~randomHex(12)
  c = .ChaCha20~crypt(tuple, encKey, nonce)~c2x~lower
  tag = .HMACSHA512~digest(macKey, mapping || "|" || h || "|" || nonce || "|" || c)
  self~q(s, "INSERT INTO handle (mapping, handle, keyhash, nonce, cipher, tag) VALUES (?,?,?,?,?,?)", .array~of(mapping, h, key, nonce, c, tag))
  return "+" || h

::method tuples private
  /* handle -> identifier array, for a live mapping; MACs checked */
  expose encKey macKey
  use strict arg s, mapping
  out = .table~new
  do row over self~q(s, "SELECT * FROM handle WHERE mapping = ?", .array~of(mapping))~rows
    if \.HMACSHA512~verify(macKey, mapping || "|" || row["HANDLE"] || "|" || row["NONCE"] || "|" || row["CIPHER"], row["TAG"]) then iterate
    t = .ChaCha20~crypt(row["CIPHER"]~x2c, encKey, row["NONCE"])
    out[row["HANDLE"]] = t~strip("T", "1f"x)~makeArray("1f"x)
  end
  return out

::method quasiRule class
  use strict arg header
  h = " " || header~lower~translate(" ", "_-./()#:")~space(1) || " "
  if h~pos(" dob ") > 0 | h~pos("birth") > 0 then return "AGEBAND"
  if h~pos(" postcode ") > 0 | h~pos(" post code ") > 0 then return "OUTWARD"
  return ""

::method coarsen class
  /* "" when the value cannot be coarsened (it is then withheld) */
  use strict arg rule, v, jobDate
  v = v~strip
  if v = "" then return ""
  if rule = "OUTWARD" then do
    u = v~upper
    if u~words = 2 then do
      if .ShDetect~isPostcode(u~word(1), u~word(2)) then return u~word(1)
      return ""
    end
    if u~length >= 5 & u~length <= 7 then if .ShDetect~isPostcode(u~left(u~length - 3), u~right(3)) then return u~left(u~length - 3)
    return ""
  end
  if rule = "AGEBAND" then do
    y = ""
    m = ""
    d = ""
    if v~length = 10 & v~substr(5, 1) = "-" then parse var v y "-" m "-" d
    else if v~pos("/") > 0 then parse var v d "/" m "/" y
    if \datatype(y, "W") | \datatype(m, "W") | \datatype(d, "W") then return ""
    if y < 1880 | m < 1 | m > 12 | d < 1 | d > 31 then return ""
    age = jobDate~year - y
    if jobDate~month < m | (jobDate~month = m & jobDate~day < d) then age = age - 1
    if age < 0 then return ""
    lo = (age % 10) * 10
    return lo || "-" || (lo + 9)
  end
  return ""

::method mustWithhold class
  /* a detector finding, CANNOT_TELL, or one of the sheet's identifiers */
  use strict arg v, identValues
  if v~strip = "" then return .false
  d = .ShDetect~scan(v)
  if d~VERDICT <> "CLEAR" then return .true
  return .ShFronted~containsAny(v, identValues)

::method containsAny class
  use strict arg text, values
  t = " " || text~lower~translate(" ", ",;:()[]<>""'`!?/\" || "0a 0d 09"x)~space(1) || " "
  do v over values
    w = v~lower~translate(" ", ",;:()[]<>""'`!?/\" || "0a 0d 09"x)~space(1)
    if w = "" then iterate
    if t~pos(" " || w || " ") > 0 then return .true
    if t~pos(" " || w || ". ") > 0 then return .true
  end
  return .false

/* ---- fronted.fetch (MCP): the pseudonymised copy ------------------- */
::method fetch
  use strict arg acc, args
  jobId = argOf(args, "jobId")
  s = self~open(acc~TENANT)
  j = self~job(s, jobId, acc~ACCOUNT)
  s~close
  if j == .nil then return .WireUIResult~failure("UNKNOWN_JOB", "no such job on this account")
  if wordpos(j["STATUS"], "READY RETURNED DELIVERED") = 0 then return .WireUIResult~failure("NOT_READY", "the user has not uploaded and confirmed the sheet yet")
  sheet = self~sheetFrom(acc~TENANT, jobId, "model", "csv")
  if sheet == .nil then return .WireUIResult~failure("NOT_READY", "the pseudonymised copy is gone; the job has expired")
  v = .directory~new
  v["jobId"] = jobId
  v["columns"] = sheet~COLUMNS
  v["csv"] = .ShSheet~csvText(sheet~COLUMNS, sheet~ROWS)
  v["note"] = "Rows are keyed by handle. Return your work with fronted.return as CSV with a handle column (and a rule column for the rule you applied). Your results are delivered to the user as proposals for review."
  self~note("fronted fetch job" jobId "rows" sheet~ROWS~items)
  return .WireUIResult~success(v, "OK")

/* ---- fronted.return (MCP): the model's work, as testimony ----------- */
::method returnWork
  expose policyStore clock
  use strict arg acc, pol, args, caller
  jobId = argOf(args, "jobId")
  text = argOf(args, "rows")
  s = self~open(acc~TENANT)
  j = self~job(s, jobId, acc~ACCOUNT)
  if j == .nil then do
    s~close
    return .WireUIResult~failure("UNKNOWN_JOB", "no such job on this account")
  end
  if j["STATUS"] <> "READY" then do
    s~close
    if j["STATUS"] = "RETURNED" | j["STATUS"] = "DELIVERED" then return .WireUIResult~failure("ALREADY_RETURNED", "this job's work has been returned")
    return .WireUIResult~failure("NOT_READY", "the sheet is not ready")
  end
  if text = "" then do
    s~close
    return .WireUIResult~failure("BAD_ARGS", "rows: CSV text with a handle column")
  end
  sheet = self~csvInScratch(text)
  hc = 0
  do i = 1 to sheet~COLUMNS~items
    if sheet~COLUMNS[i]~strip~lower = "handle" then hc = i
  end
  if hc = 0 then do
    s~close
    return .WireUIResult~failure("BAD_ARGS", "the rows need a handle column")
  end
  tuples = self~tuples(s, j["MAPPING"])
  identValues = .array~new
  do h over tuples~allIndexes
    do v over tuples[h]
      if v~strip~length >= 3 then identValues~append(v~strip)
    end
  end
  mapped = 0
  unknown = 0
  leaks = 0
  cats = .set~new
  do row over sheet~ROWS
    h = ""
    if hc <= row~items then h = row[hc]~strip
    if tuples~hasIndex(h) then mapped = mapped + 1
    else unknown = unknown + 1
    do c = 1 to row~items
      if c = hc then iterate
      v = row[c]
      if .ShFronted~containsAny(v, identValues) then do
        leaks = leaks + 1
        cats~put("PERSONAL")
        iterate
      end
      d = .ShDetect~scan(v, pol)
      if d~VERDICT = "FOUND" then do
        leaks = leaks + 1
        do cc over d~CATEGORIES
          cats~put(cc)
        end
      end
    end
  end
  self~putFile(acc~TENANT, jobId, "result", text)
  self~set(s, jobId, "status", "RETURNED")
  self~set(s, jobId, "returned_us", self~now)
  self~set(s, jobId, "unknown", unknown)
  self~set(s, jobId, "leaks", leaks)
  s~close
  if leaks > 0 then do
    c = .ShZone~parseCaller(caller)
    company = ""
    if pol \== .nil then company = pol~id
    catList = cats~allItems~sort~makeString("L", ",")
    policyStore~addEvent("SOVEREIGN_DATA", company, acc~ACCOUNT, "sleeperhold.fronted.return", "categories=" || catList "basis=LEAK leaks=" || leaks "hops=CALLER" c~PROVIDER || "/" || c~REGION "job=" || jobId, .ShClock~iso(clock~now))
    self~note("fronted LEAK job" jobId "cells" leaks "; SOVEREIGN_DATA raised")
  end
  self~note("fronted return job" jobId "rows" sheet~ROWS~items "mapped" mapped "unknown" unknown "leaks" leaks)
  v = .directory~new
  v["rows"] = sheet~ROWS~items
  v["mapped"] = mapped
  v["unknownHandles"] = unknown
  v["leaks"] = leaks
  v["status"] = "TESTIMONY"
  return .WireUIResult~success(v, "RETURNED")

/* ---- the delivery (user channel only) ----------------------------- */
::method buildDelivery
  /* dev7: the delivery built and sealed for a download ticket (FS07); it
     counts as delivered only when the route serves it (deliver)         */
  use strict arg acc, jobId
  s = self~open(acc~TENANT)
  j = self~job(s, jobId, acc~ACCOUNT)
  if j == .nil then do
    s~close
    return .WireUIResult~failure("UNKNOWN_JOB", "no such job on this account")
  end
  if wordpos(j["STATUS"], "RETURNED DELIVERED") = 0 then do
    s~close
    return .WireUIResult~failure("NOT_READY", "the model has not returned its work")
  end
  m = self~q(s, "SELECT * FROM mapping WHERE id = ?", .array~of(j["MAPPING"]))
  if m~rowCount = 0 then expired = .true
  else expired = m~rows[1]["DELETED"] <> ""
  if expired then do
    s~close
    return .WireUIResult~failure("MAPPING_EXPIRED", "the mapping has been deleted; the delivery cannot be rebuilt")
  end
  tuples = self~tuples(s, j["MAPPING"])
  columns = .ShFronted~unpackList(j["COLUMNS"])
  roles = .ShFronted~unpackList(j["ROLES"])
  res = self~sheetFrom(acc~TENANT, jobId, "result", "csv")
  if res == .nil then do
    s~close
    return .WireUIResult~failure("NOT_READY", "the model's return is gone; the job has expired")
  end
  hc = 0
  do i = 1 to res~COLUMNS~items
    if res~COLUMNS[i]~strip~lower = "handle" then hc = i
  end
  outCols = .array~new
  identIdx = .array~new
  do c = 1 to columns~items
    if roles[c] = "IDENTIFIER" then do
      outCols~append(columns[c])
      identIdx~append(c)
    end
  end
  do i = 1 to res~COLUMNS~items
    if i <> hc then outCols~append(res~COLUMNS[i])
  end
  outCols~append("review")
  outRows = .array~new
  do row over res~ROWS
    h = ""
    if hc <= row~items then h = row[hc]~strip
    out = .array~new
    known = tuples~hasIndex(h)
    do k = 1 to identIdx~items
      v = ""
      if known then if k <= tuples[h]~items then v = tuples[h][k]
      if \known & k = 1 then v = h
      out~append(v)
    end
    do i = 1 to res~COLUMNS~items
      if i = hc then iterate
      v = ""
      if i <= row~items then v = row[i]
      out~append(v)
    end
    if known then out~append(self~REVIEW)
    else out~append("UNKNOWN_HANDLE: not issued for this job, not mapped;" self~REVIEW)
    outRows~append(out)
  end
  s~close
  bytes = self~sheetTo(acc~TENANT, jobId, "delivery", j["FORMAT"], outCols, outRows)
  self~note("fronted delivery sealed job" jobId "rows" outRows~items)
  v = .directory~new
  v["name"] = "cornerman-" || jobId || "." || j["FORMAT"]
  v["format"] = j["FORMAT"]
  v["bytes"] = bytes~length
  return .WireUIResult~success(v, "DELIVERY_READY")

::method deliver
  /* the download route's business: the sealed delivery, once; JOB
     retention deletes the mapping and the job's files after it (FS10)   */
  use strict arg acc, jobId
  s = self~open(acc~TENANT)
  j = self~job(s, jobId, acc~ACCOUNT)
  if j == .nil then do
    s~close
    return .WireUIResult~failure("UNKNOWN_JOB", "no such job on this account")
  end
  bytes = self~getFile(acc~TENANT, jobId, "delivery")
  if bytes == .nil then do
    s~close
    return .WireUIResult~failure("MAPPING_EXPIRED", "the delivery is gone")
  end
  self~set(s, jobId, "status", "DELIVERED")
  self~set(s, jobId, "delivered_us", self~now)
  agreed = j["RETAIN_AGREED"]
  s~close
  if agreed = "JOB" then self~deleteMapping(acc~TENANT, j["MAPPING"], "delivered")
  else self~dropFiles(acc~TENANT, jobId, "delivery")
  self~note("fronted delivered job" jobId "bytes" bytes~length)
  v = .directory~new
  v["name"] = "cornerman-" || jobId || "." || j["FORMAT"]
  v["format"] = j["FORMAT"]
  v["content"] = bytes
  return .WireUIResult~success(v, "DELIVERED")

/* ---- retention ------------------------------------------------------ */
::method deleteMapping
  use strict arg tenant, mapping, why
  s = self~open(tenant)
  /* dev7: every file of every job on the mapping goes with it (FS10) */
  do row over self~q(s, "SELECT id FROM job WHERE mapping = ?", .array~of(mapping))~rows
    self~dropFiles(tenant, row["ID"])
  end
  self~q(s, "DELETE FROM handle WHERE mapping = ?", .array~of(mapping))
  self~q(s, "UPDATE mapping SET deleted = ? WHERE id = ?", .array~of(self~now, mapping))
  self~q(s, "VACUUM")
  self~q(s, "PRAGMA wal_checkpoint(TRUNCATE)")
  s~close
  self~note("fronted mapping deleted (" || why || ")")
  return .true

::method requestRetain
  /* fronted.retain (MCP): the model asks; nothing changes until the user confirms */
  use strict arg acc, pol, args
  jobId = argOf(args, "jobId")
  days = .ShFronted~retainDays(argOf(args, "days"))
  reason = argOf(args, "reason")
  if days <= 0 | reason = "" then return .WireUIResult~failure("BAD_ARGS", "days (a whole number) and a reason are required")
  ceiling = self~ceiling(pol)
  if days > ceiling then return .WireUIResult~failure("RETENTION_OVER_POLICY", "the mapping may be kept at most" ceiling "days for this account", dir1("ceilingDays", ceiling))
  s = self~open(acc~TENANT)
  j = self~job(s, jobId, acc~ACCOUNT)
  if j == .nil then do
    s~close
    return .WireUIResult~failure("UNKNOWN_JOB", "no such job on this account")
  end
  self~set(s, jobId, "pending_retain", days)
  self~set(s, jobId, "pending_reason", reason)
  s~close
  self~note("fronted retain requested job" jobId "days" days)
  return .WireUIResult~success(dir2("status", "AWAITING_USER", "days", days), "AWAITING_USER")

::method confirmRetain
  /* the user channel: the pending request takes effect */
  use strict arg acc, pol, jobId
  numeric digits 20
  s = self~open(acc~TENANT)
  j = self~job(s, jobId, acc~ACCOUNT)
  if j == .nil then do
    s~close
    return .WireUIResult~failure("UNKNOWN_JOB", "no such job on this account")
  end
  days = j["PENDING_RETAIN"]
  if days = "" then do
    s~close
    return .WireUIResult~failure("NOTHING_PENDING", "the model has not asked for a longer retention")
  end
  if days > self~ceiling(pol) then do
    s~close
    return .WireUIResult~failure("RETENTION_OVER_POLICY", "over the company's ceiling")
  end
  m = self~q(s, "SELECT * FROM mapping WHERE id = ?", .array~of(j["MAPPING"]))
  if m~rowCount = 0 then alive = .false
  else alive = m~rows[1]["DELETED"] = ""
  if \alive then do
    s~close
    return .WireUIResult~failure("MAPPING_EXPIRED", "the mapping has already been deleted")
  end
  exp = self~now + days * 86400 * 1000000
  self~q(s, "UPDATE mapping SET retain = ?, expires_us = ? WHERE id = ?", .array~of(days, exp, j["MAPPING"]))
  self~set(s, jobId, "retain_agreed", days)
  self~set(s, jobId, "pending_retain", "")
  self~set(s, jobId, "pending_reason", "")
  s~close
  self~note("fronted retain confirmed by user job" jobId "days" days)
  return .WireUIResult~success(dir2("retainAgreed", days, "status", "CONFIRMED"), "CONFIRMED")

::method sweep
  /* expired mappings and abandoned JOB jobs, for one tenant */
  use strict arg tenant
  numeric digits 20
  now = self~now
  gone = 0
  s = self~open(tenant)
  dead = .array~new
  do m over self~q(s, "SELECT id FROM mapping WHERE deleted = '' AND retain > 0 AND expires_us <> '' AND CAST(expires_us AS INTEGER) < CAST(? AS INTEGER)", .array~of(now))~rows
    dead~append(m["ID"])
  end
  limit = now - self~JOB_EXPIRY_SECONDS * 1000000
  abandoned = .array~new
  do j over self~q(s, "SELECT id, mapping, format FROM job WHERE status IN ('OPEN','PREPARED','READY','RETURNED') AND retain_proposed = 'JOB' AND CAST(created_us AS INTEGER) < CAST(? AS INTEGER)", .array~of(limit))~rows
    abandoned~append(j)
  end
  do j over abandoned
    self~q(s, "UPDATE job SET status = 'EXPIRED' WHERE id = ?", .array~of(j["ID"]))
    self~dropFiles(tenant, j["ID"])
    if j["MAPPING"] <> "" then dead~append(j["MAPPING"])
  end
  s~close
  do m over dead
    self~deleteMapping(tenant, m, "retention ended")
    gone = gone + 1
  end
  return gone

/* ---- FRONTED_JOB record: counts and times, never a value ------------ */
::method releaseDigest
  /* dev9 (DZ08): the SHA-256 of the job's fronted file, the copy released
     to the model, for the doors' zone adapter; "" when the job is not this
     account's or has no fronted file                                     */
  use strict arg acc, jobId
  if jobId = "" then return ""
  s = self~open(acc~TENANT)
  j = self~job(s, jobId, acc~ACCOUNT)
  s~close
  if j == .nil then return ""
  bytes = self~getFile(acc~TENANT, jobId, "model")
  if bytes == .nil then return ""
  return .SHA256~new(bytes)~digest~lower

::method record
  use strict arg acc, jobId
  s = self~open(acc~TENANT)
  j = self~job(s, jobId, acc~ACCOUNT)
  s~close
  if j == .nil then return .nil
  out = .directory~new
  out~KIND = "FRONTED_JOB"
  out~JOB = j["ID"]
  out~ACCOUNT = j["ACCOUNT"]
  out~STATUS = j["STATUS"]
  out~FORMAT = j["FORMAT"]
  out~ROWS = j["ROWS_N"]
  roles = .ShFronted~unpackList(j["ROLES"])
  counts = ""
  do r over .array~of("IDENTIFIER", "QUASI", "KEEP", "DROP")
    n = 0
    do x over roles
      if x = r then n = n + 1
    end
    counts = counts r || "=" || n
  end
  out~COLUMNS_BY_ROLE = counts~strip
  out~WITHHELD = j["WITHHELD"]
  out~HANDLES = j["HANDLES"]
  out~UNKNOWN_HANDLES = j["UNKNOWN"]
  out~LEAKS = j["LEAKS"]
  out~RETAIN_PROPOSED = j["RETAIN_PROPOSED"]
  out~RETAIN_AGREED = j["RETAIN_AGREED"]
  out~CONFIRMED_BY = j["CONFIRMED_BY"]
  out~CREATED = j["CREATED_US"]
  out~CONFIRMED = j["CONFIRMED_US"]
  out~RETURNED = j["RETURNED_US"]
  out~DELIVERED = j["DELIVERED_US"]
  return out

::method packList class
  use strict arg a
  return a~makeString("L", "1e"x)

::method unpackList class
  use strict arg t
  if t == .nil then return .array~new
  if t = "" then return .array~new
  return t~makeArray("1e"x)

::routine mkdirs
  /* a folder and its parents, without a shell */
  use strict arg d
  if .File~new(d)~isDirectory then return
  p = ""
  do part over d~makeArray("/")
    if part = "" then iterate
    p = p || "/" || part
    if \.File~new(p)~isDirectory then call SysMkDir p
  end

::routine clearScratch
  use strict arg d
  call SysFileTree d || .File~separator || "*", "f.", "FO"
  do i = 1 to f.0
    call SysFileDelete f.i
  end
  call SysRmDir d

::routine writeBytes
  use strict arg f, bytes
  call SysFileDelete f
  s = .stream~new(f)
  s~open("write replace")
  s~charOut(bytes)
  s~close

::routine readBytes
  use strict arg f
  s = .stream~new(f)
  s~open("read")
  n = s~chars
  b = ""
  if n > 0 then b = s~charIn(1, n)
  s~close
  return b

::routine argOf
  use strict arg args, name
  if args == .nil then return ""
  do k over args~allIndexes
    if k~upper = name~upper then return args[k]~string~strip
  end
  return ""

::routine dir1
  use strict arg k, v
  d = .directory~new
  d[k] = v
  return d

::routine dir2
  use strict arg k1, v1, k2, v2
  d = .directory~new
  d[k1] = v1
  d[k2] = v2
  return d

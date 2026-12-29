/* CornermanServices.cls -- dev10: work routed to a competent service, in
 * zone. The first job end to end is transcription.
 *
 *  Architecture: Tom Dyer (7 Dec 2026 20:08: a provider gateway for best
 *                routing, in zone, and routing at all, not "I can't
 *                transcribe this because I don't have the facility";
 *                8 Dec: deployments listed by Tom, narrowed by company
 *                admins; transcription first; recorded transport only).
 *  Code:         Claude (Opus 5.5), 2026-12-08
 *  Kit:          oorexx_cornerman_provider_gateway_v0.1-dev3 (ChatGPT):
 *                CmProviderCatalogue, CmProviderRouter, CmProviderGrade,
 *                CmProviderProfileAssembler, CmAdapterCatalogue,
 *                CmProviderIntentCompiler, CmProviderZoneGate,
 *                CmProviderJobState; StorageZoning.cls (Memory Fabric
 *                candidate8 pin); the dev9 zone file.
 *  Expectations: tests/services/expected.txt SV01-SV16 (REQ-00008685)
 *
 *  The service book (Tom's) is <secrets>/services.book, signed with
 *  zone.key like zone.book:
 *    CORNERMAN-SERVICE-BOOK 1
 *    DEPLOYMENT id=openai-transcribe-eu adapter=openai-transcribe
 *      service=openai-audio provider=openai model=gpt-4o-transcribe
 *      family=openai revision=1 base=https://eu.api.openai.com
 *      node=NODE:model-openai-eu endpoint=PROVIDER:openai-eu
 *      workspace=WORKSPACE:openai-eu route=ROUTE:https-openai-eu
 *      tariff=6000/MINUTE maxBytes=26214400 latency=60000
 *      languages=en-GB:en,fr-FR:fr
 *      custody=EGRESS:UKEU,TRANSIT:UKEU,PROCESS:UKEU,RESULT:UKEU,STORAGE:NONE,
 *        LOG:UKEU,FALLBACK:NONE,SUBPROCESSOR:NONE,CONTROL:UKEU,BACKUP:NONE,
 *        SUPPORT:UKEU                       (all on one line)
 *    EVIDENCE id=openai-transcribe-eu quality=950 samples=40 independent=1
 *      evidence=wer-2026-12 expires=1798761600   (one line)
 *    MAC <HMAC-SHA-512 of the lines above, LF-joined, under zone.key>
 *  A deployment's four endpoints must be in the zone book, and each custody
 *  label other than NONE must name a zone whose countries hold those
 *  endpoints' countries; otherwise the deployment is refused at load (SV01).
 *
 *  Nothing here is live: the transport is the one the service was given
 *  (recorded in tests). No credential is probed; the vault's key for the
 *  deployment's provider is the account (one key per provider).
 */

::requires "CornermanProviderRouting.cls"
::requires "CornermanProviderAdapters.cls"
::requires "CornermanProviderExecution.cls"
::requires "CornermanZones.cls"
::requires "CornermanFiles.cls"
::requires "WireUIProtocol.cls"
::requires "RexxSqlBackend.cls"
::requires "SleeperHoldVault.cls"
::requires "CornermanFs.cls"
::requires "json.cls"

::class CmServiceBook public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-08"
::attribute ok get
::attribute problem get
::attribute deployments get    /* table: id -> directory */
::attribute refused get        /* array of "id reason" */
::attribute digest get

::constant HOPS "EGRESS TRANSIT PROCESS RESULT STORAGE LOG FALLBACK SUBPROCESSOR CONTROL BACKUP SUPPORT"
::constant KEYS "id adapter service provider model family revision base node endpoint workspace route tariff maxBytes latency languages custody"

::method init
  expose ok problem deployments refused digest
  use strict arg file, keyFile, zoneFile
  numeric digits 20
  ok = .false
  problem = ""
  deployments = .table~new
  refused = .array~new
  digest = ""
  signal on syntax name broken
  if zoneFile == .nil then return self~fail("no zone file")
  if \zoneFile~ok then return self~fail("the zone file is not sound")
  if \.File~new(keyFile)~exists then return self~fail("no zone.key")
  if \.File~new(file)~exists then return self~fail("no services.book")
  key = linein(keyFile)~strip
  call stream keyFile, "c", "close"
  lines = .stream~new(file)~arrayIn
  do while lines~items > 0
    if lines[lines~items]~strip <> "" then leave
    lines~delete(lines~items)
  end
  if lines~items < 2 then return self~fail("services.book is empty")
  last = lines[lines~items]
  if last~word(1) <> "MAC" then return self~fail("services.book has no MAC line")
  body = lines~section(1, lines~items - 1)~makeString("L", "0a"x)
  if \.HMACSHA512~verify(key, body, last~word(2)~lower) then return self~fail("services.book MAC does not verify")
  if lines[1]~space <> "CORNERMAN-SERVICE-BOOK 1" then return self~fail("services.book header")
  digest = .SHA256~new(body)~digest~lower
  evidence = .table~new
  found = .array~new
  do i = 2 to lines~items - 1
    l = lines[i]~strip
    if l = "" | l~left(1) = "#" then iterate
    kind = l~word(1)
    d = .CmServiceBook~pairs(l~subword(2))
    select
      when kind = "DEPLOYMENT" then found~append(d)
      when kind = "EVIDENCE" then evidence[d["id"]] = d
      otherwise return self~fail("line" i || ": unknown kind" kind)
    end
  end
  do d over found
    why = self~check(d, evidence[d["id"]], zoneFile)
    if why <> "" then do
      refused~append(d["id"] why)
      iterate
    end
    deployments[d["id"]] = d
  end
  ok = .true
  return
broken:
  return self~fail("services.book does not parse:" condition("O")["MESSAGE"])

::method fail private
  expose ok problem
  use strict arg why
  ok = .false
  problem = why
  return .false

::method pairs class
  use strict arg text
  d = .directory~new
  do w over text~space~makeArray(" ")
    parse var w k "=" v
    d[k] = v
  end
  return d

::method check private
  /* the reason a deployment is refused, or "" (SV01) */
  use strict arg d, e, zoneFile
  do k over .CmServiceBook~KEYS~makeArray(" ")
    if d[k] == .nil then return "MISSING" k
    if d[k] = "" then return "MISSING" k
  end
  if e == .nil then return "NO_EVIDENCE"
  do k over .array~of("quality", "samples", "independent", "evidence", "expires")
    if e[k] == .nil then return "EVIDENCE_MISSING" k
  end
  if d["base"]~left(8) \== "https://" then return "BASE_NOT_HTTPS"
  parse value d["tariff"] with micro "/" unit
  if \datatype(micro, "W") | unit \== "MINUTE" then return "TARIFF"
  d["tariffMicro"] = micro
  d["tariffUnit"] = unit
  if \datatype(d["maxBytes"], "W") | \datatype(d["latency"], "W") then return "BOUNDS"
  lm = .table~new
  do p over d["languages"]~makeArray(",")
    parse var p from ":" to
    if from = "" | to = "" then return "LANGUAGES"
    lm[from] = to
  end
  d["languageMap"] = lm
  book = zoneFile~book
  eps = .array~of(d["node"], d["endpoint"], d["workspace"], d["route"])
  footprint = ""
  do id over eps
    ep = book~endpoint(id)
    if ep == .nil then return "ENDPOINT_NOT_IN_ZONE_BOOK" id
    footprint = footprint ep~countries
  end
  cust = .directory~new
  do p over d["custody"]~makeArray(",")
    parse var p hop ":" label
    cust[hop~upper] = label~upper
  end
  zone = ""
  do hop over .CmServiceBook~HOPS~makeArray(" ")
    label = cust[hop]
    if label == .nil then return "CUSTODY_MISSING" hop
    if label = "NONE" then iterate
    countries = zoneFile~zones[label]
    if countries == .nil then return "CUSTODY_UNKNOWN_ZONE" hop label
    if countries \== "GLOBAL" then do c over footprint~space~makeArray(" ")
      if wordpos(c, countries) = 0 then return "CUSTODY_DISAGREES" hop label c
    end
    if zone = "" then zone = label
  end
  if zone = "" then return "CUSTODY_EMPTY"
  d["custodyHops"] = cust
  d["zone"] = zone
  d["evidenceRecord"] = e
  return ""

::method deployment
  expose deployments
  use strict arg id
  if \deployments~hasIndex(id) then return .nil
  return deployments[id]

/* ------------------------------------------------------------------ */
::class CmServiceJobs public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-08"
/* the tenant's durable job journal: <tenant>/services.sqlite. Phases are
   written before the network is touched (SV12, SV13).                  */
::method init
  expose session
  use strict arg file
  session = .RexxSqlSqliteSession~open(file)
  x = session~execute("CREATE TABLE IF NOT EXISTS service_job (id TEXT PRIMARY KEY, account TEXT, operation TEXT, language TEXT, state TEXT, input_digest TEXT, input_bytes INTEGER, seconds TEXT, deployment TEXT, revision TEXT, quote_id TEXT, quote_cost INTEGER, quote_expires INTEGER, confirmed_at TEXT, sent_at TEXT, day TEXT, result_digest TEXT, created TEXT, updated TEXT)")

::method close
  expose session
  session~close

::method q
  expose session
  use strict arg sql, values = (.array~new)
  binds = .array~new
  do v over values
    binds~append(.array~of("TEXT", v~string))
  end
  if binds~items = 0 then r = session~execute(sql)
  else r = session~executeBound(sql, binds)
  if r~status = "ERROR" then raise syntax 88.900 array("service jobs:" r~message)
  return r

::method job
  use strict arg id, account
  r = self~q("SELECT * FROM service_job WHERE id = ? AND account = ?", .array~of(id, account))
  if r~rowCount = 0 then return .nil
  return r~rows[1]

::method put
  use strict arg id, field, value
  x = self~q("UPDATE service_job SET" field "= ?, updated = ? WHERE id = ?", .array~of(value, .DateTime~new~utcIsoDate, id))

::method spentOn
  /* micro-USD of jobs run or in flight on a UTC day, for one provider's
     deployments (SV08)                                                  */
  use strict arg day, deploymentIds
  r = self~q("SELECT deployment, quote_cost FROM service_job WHERE day = ? AND state IN ('SUBMITTING', 'VERIFIED', 'UNKNOWN_BILLING', 'FAILED')", .array~of(day))
  n = 0
  do row over r~rows
    if wordpos(row["DEPLOYMENT"], deploymentIds) > 0 then n = n + row["QUOTE_COST"]
  end
  return n

::method inFlight
  return self~q("SELECT id FROM service_job WHERE state = 'SUBMITTING'")~rows

/* ------------------------------------------------------------------ */
::class CmServiceOffStore public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-08"
/* SV07: deployments a company admin has turned off for the company */
::method init
  expose session
  use strict arg file
  session = .RexxSqlSqliteSession~open(file)
  x = session~execute("CREATE TABLE IF NOT EXISTS company_service_off (company TEXT, deployment TEXT, by_ref TEXT, at TEXT, PRIMARY KEY (company, deployment))")
::method q private
  expose session
  use strict arg sql, values
  binds = .array~new
  do v over values
    binds~append(.array~of("TEXT", v~string))
  end
  r = session~executeBound(sql, binds)
  if r~status = "ERROR" then raise syntax 88.900 array("company services:" r~message)
  return r
::method close
  expose session
  session~close
::method offFor
  expose session
  use strict arg company
  r = self~q("SELECT deployment FROM company_service_off WHERE company = ? ORDER BY deployment", .array~of(company~upper))
  out = ""
  do row over r~rows
    out = out row["DEPLOYMENT"]
  end
  return out~strip
::method turnOff
  expose session
  use strict arg company, deployment, byRef
  x = self~q("INSERT OR REPLACE INTO company_service_off (company, deployment, by_ref, at) VALUES (?,?,?,?)", .array~of(company~upper, deployment, .SHA256~new(byRef)~digest~left(16), .DateTime~new~utcIsoDate))
::method turnOn
  expose session
  use strict arg company, deployment
  x = self~q("DELETE FROM company_service_off WHERE company = ? AND deployment = ?", .array~of(company~upper, deployment))

/* ------------------------------------------------------------------ */
::class CmServiceAuthority public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-08"
/* the phase authority ChatGPT's CmProviderJobState asks: the live book,
   and admission only for the job this run holds confirmed              */
::method init
  expose book jobId
  use strict arg book, jobId
::method zoneBook
  expose book
  return book
::method admitPhase
  expose jobId
  use strict arg id, phase, route
  return id == jobId

/* ------------------------------------------------------------------ */
::class CmServiceDesk public
::constant module_version "0.1-dev16"
::constant module_lastChanged "2026-12-09"
/* open, upload, route, confirm, run and status for one node. host: the
   service (logLine, policyFor, vault, transport, fileBox, root, zone,
   zoneFile, companyOff).                                               */
::attribute book get
::constant QUOTE_SECONDS 900
::constant ANSWER_BYTES 65536

::method init
  expose host book catalogue adapters router compiler
  use strict arg host, book
  here = filespec("location", .CmAdapterCatalogue~package~name)
  catalogue = .CmProviderCatalogue~new(here || "providers.psv")
  adapters = .CmAdapterCatalogue~new(here || "adapters.psv", catalogue)
  router = .CmProviderRouter~new(catalogue)
  compiler = .CmProviderIntentCompiler~new(adapters)

::method ready
  expose book
  if book == .nil then return .false
  return book~ok

::method unavailable
  expose book
  why = "no service book"
  if book \== .nil then why = book~problem
  return .WireUIResult~failure("SERVICE_BOOK_UNAVAILABLE", "service routing is not available on this node:" why)

::method operations
  /* the operations Cornerman can route on this node, from Tom's book */
  expose book adapters
  out = ""
  if \self~ready then return out
  do id over book~deployments~allIndexes
    r = adapters~recipe(book~deployments[id]["adapter"])
    if r \== .nil then if wordpos(r[3], out) = 0 then out = out r[3]
  end
  return out~strip

::method jobs private
  expose host
  use strict arg tenant
  d = host~tenantDir(tenant)
  fsOk = .CmFs~makeDirs(d)
  return .CmServiceJobs~new(d || "services.sqlite")

::method dir private
  expose host
  use strict arg tenant
  d = host~tenantDir(tenant) || "services"
  fsOk = .CmFs~makeDirs(d)
  return d || .File~separator

::method place private
  use strict arg tenant, jobId, kind
  return tenant || "/services/" || jobId || "." || kind

/* ---- SV03 ---- */
::method open
  expose host
  use strict arg acc, args
  if \self~ready then return self~unavailable
  op = argOf(args, "operation")~upper
  lang = argOf(args, "language")
  if wordpos(op, self~operations) = 0 then return .WireUIResult~failure("UNSUPPORTED_OPERATION", "Cornerman cannot route" op "on this node; it can route:" self~operations, dir1("operations", self~operations))
  if op = "TRANSCRIBE" & lang = "" then return .WireUIResult~failure("INVALID_ARGUMENTS", "give the audio's language as a tag, for example en-GB")
  id = "SVC" || randomHex(8)~upper
  j = self~jobs(acc~TENANT)
  now = .DateTime~new~utcIsoDate
  x = j~q("INSERT INTO service_job (id, account, operation, language, state, created, updated) VALUES (?,?,?,?,?,?,?)", .array~of(id, acc~ACCOUNT, op, lang, "AWAITING_INPUT", now, now))
  j~close
  host~logLine("service open tenant" acc~TENANT "job" id "operation" op "code AWAITING_INPUT")
  v = .directory~new
  v["jobId"] = id
  v["state"] = "AWAITING_INPUT"
  v["next"] = "Ask the user to upload the audio for job" id "on the Cornerman site (WAV). Then call service.route."
  return .WireUIResult~success(v, "AWAITING_INPUT")

/* ---- SV04: the upload (the service has redeemed the ticket) ---- */
::method uploadAllowed
  use strict arg acc, jobId
  j = self~jobs(acc~TENANT)
  row = j~job(jobId, acc~ACCOUNT)
  j~close
  if row == .nil then return .WireUIResult~failure("UNKNOWN_JOB", "no such job on this account")
  if row["STATE"] <> "AWAITING_INPUT" & row["STATE"] <> "UPLOADED" then return .WireUIResult~failure("WRONG_STATE", "this job's audio can no longer change")
  return .nil

::method storeInput
  expose host
  use strict arg acc, jobId, bytes
  numeric digits 20
  r = self~uploadAllowed(acc, jobId)
  if r \== .nil then return r
  secs = .CmServiceDesk~wavSeconds(bytes)
  if secs < 0 then return .WireUIResult~failure("UNSUPPORTED_FORMAT", "dev10 measures WAV only, to price the job exactly; convert the audio to WAV and upload that")
  dig = .SHA256~new(bytes)~digest~lower
  f = self~dir(acc~TENANT) || jobId || ".input"
  x = host~fileBox~write(f, bytes, self~place(acc~TENANT, jobId, "input"))
  j = self~jobs(acc~TENANT)
  j~put(jobId, "input_digest", dig)
  j~put(jobId, "input_bytes", bytes~length)
  j~put(jobId, "seconds", secs)
  j~put(jobId, "state", "UPLOADED")
  j~close
  host~logLine("service upload tenant" acc~TENANT "job" jobId "bytes" bytes~length "code UPLOADED")
  return .WireUIResult~success(dir2("bytes", bytes~length, "seconds", secs), "UPLOADED")

::method wavSeconds class
  /* exact duration of a PCM WAV from its header, or -1 */
  use strict arg b
  numeric digits 20
  if b~length < 44 then return -1
  if b~left(4) \== "RIFF" | b~substr(9, 4) \== "WAVE" then return -1
  pos = 13
  byteRate = 0
  do while pos + 8 <= b~length
    id = b~substr(pos, 4)
    size = b~substr(pos + 4, 4)~reverse~c2d
    if id == "fmt " then byteRate = b~substr(pos + 16, 4)~reverse~c2d
    if id == "data" then do
      if byteRate <= 0 then return -1
      return format(size / byteRate, , 3)
    end
    pos = pos + 8 + size + size // 2
  end
  return -1

/* ---- SV05-SV08 ---- */
::method route
  expose host book router
  use strict arg acc, args, pol
  numeric digits 20
  if \self~ready then return self~unavailable
  jobId = argOf(args, "jobId")
  j = self~jobs(acc~TENANT)
  row = j~job(jobId, acc~ACCOUNT)
  if row == .nil then do
    j~close
    return .WireUIResult~failure("UNKNOWN_JOB", "no such job on this account")
  end
  if wordpos(row["STATE"], "UPLOADED QUOTED") = 0 then do
    j~close
    if row["STATE"] = "AWAITING_INPUT" then return .WireUIResult~failure("AWAITING_INPUT", "the user has not uploaded the audio for job" jobId "yet; ask them to, on the Cornerman site")
    return .WireUIResult~failure("WRONG_STATE", "job" jobId "is" row["STATE"])
  end
  zone = host~zone
  if pol \== .nil then if pol~residencyZone <> "" then zone = pol~residencyZone~upper
  day = .DateTime~new~utcIsoDate~left(10)
  req = .directory~new
  req~TENANT = acc~TENANT
  req~POLICY_ALLOWED = 1
  req~ZONE = zone
  req~NODE_ZONE = host~zone
  req~MODE = "SERVICE"
  req~OPERATION = row["OPERATION"]
  req~INPUT_BYTES = row["INPUT_BYTES"]
  maxUsd = argOf(args, "maxUsd")
  /* the router checks whole numbers at nine digits: 999999999 micro-USD
     is its ceiling                                                     */
  req~MAX_COST = 999999999
  if maxUsd <> "" & datatype(maxUsd, "N") then req~MAX_COST = min(999999999, max(0, format(maxUsd * 1000000, , 0)))
  req~MAX_LATENCY = 3600000
  req~MIN_GRADE = 0
  minGrade = argOf(args, "minGrade")
  if datatype(minGrade, "W") then req~MIN_GRADE = minGrade
  services = ""
  profiles = .array~new
  reasons = .directory~new
  remedies = .array~new
  off = host~companyOff(pol)
  do id over book~deployments~allIndexes~sortWith(.CaselessComparator~new)
    d = book~deployments[id]
    if wordpos(d["service"], services) = 0 then services = services d["service"]
    if wordpos(id, off) > 0 then do
      reasons[id] = "COMPANY_OFF"
      iterate
    end
    caps = host~vault~caps(acc~TENANT, d["provider"])
    if caps == .nil then do
      reasons[id] = "CREDENTIAL"
      rem = "register a key for" d["provider"] "on the Cornerman site"
      if \remedies~hasItem(rem) then remedies~append(rem)
      iterate
    end
    p = self~profile(acc, d, row, caps, j, day)
    profiles~append(p)
  end
  req~ALLOWED_SERVICES = services~strip
  plan = router~plan(req, profiles)
  do id over plan~REJECTED~allIndexes
    reasons[id] = plan~REJECTED[id]
    if plan~REJECTED[id] = "COST" then do
      rem = "raise the per-call or daily cap for" book~deployments[id]["provider"] "on the Cornerman site"
      if \remedies~hasItem(rem) then remedies~append(rem)
    end
  end
  v = .directory~new
  v["jobId"] = jobId
  v["zone"] = zone
  v["reasons"] = reasons
  if plan~CODE == "REFER" then do
    j~close
    return .WireUIResult~failure("REFER", "this job's zone is" zone "and this node serves" host~zone, v)
  end
  if plan~CODE \== "PROPOSED" then do
    j~close
    v["remedies"] = remedies
    detail = "no deployment Tom's service book lists can take this job as it stands"
    if remedies~items > 0 then detail = "Cornerman can do this:" remedies~makeString("L", "; ") || "; then call service.route again"
    host~logLine("service route tenant" acc~TENANT "job" jobId "code" plan~CODE)
    return .WireUIResult~failure(plan~CODE, detail, v)
  end
  d = book~deployments[plan~ROUTE]
  qid = "Q" || randomHex(8)~upper
  expires = .DateTime~new~ticks + self~QUOTE_SECONDS
  j~put(jobId, "deployment", d["id"])
  j~put(jobId, "revision", d["revision"])
  j~put(jobId, "quote_id", qid)
  j~put(jobId, "quote_cost", plan~ESTIMATED_MICROUSD)
  j~put(jobId, "quote_expires", expires)
  j~put(jobId, "state", "QUOTED")
  j~close
  v["quoteId"] = qid
  v["deployment"] = d["id"]
  v["service"] = d["service"]
  v["model"] = d["model"]
  v["grade"] = plan~GRADE
  v["band"] = plan~BAND
  v["costMicroUsd"] = plan~ESTIMATED_MICROUSD
  v["latencyMs"] = plan~ESTIMATED_MS
  v["seconds"] = row["SECONDS"]
  v["expiresInSeconds"] = self~QUOTE_SECONDS
  v["authorization"] = plan~AUTHORIZATION
  v["next"] = "Ask the user to confirm quote" qid "on the Cornerman site; then call service.run."
  host~logLine("service route tenant" acc~TENANT "job" jobId "deployment" d["id"] "cost" plan~ESTIMATED_MICROUSD "code PROPOSED")
  return .WireUIResult~success(v, "PROPOSED")

::method profile private
  /* one server projection through ChatGPT's assembler */
  expose book
  use strict arg acc, d, row, caps, j, day
  numeric digits 20
  minutes = (row["SECONDS"] + 59.999) % 60
  if minutes < 1 then minutes = 1
  same = ""
  do k over book~deployments~allIndexes
    if book~deployments[k]["provider"] == d["provider"] then same = same k
  end
  perCall = format(caps~PER_CALL_CAP * 1000000, , 0)
  remaining = format(caps~DAILY_CAP * 1000000, , 0) - j~spentOn(day, same)
  if remaining < 0 then remaining = 0
  e = d["evidenceRecord"]
  a = .directory~new
  a~TENANT = acc~TENANT; a~ACCOUNT_ID = acc~TENANT || ":" || d["provider"]; a~SERVICE = d["service"]
  a~ACTIVE = 1; a~CREDENTIAL_VERIFIED = 1
  dep = .directory~new
  dep~TENANT = a~TENANT; dep~ACCOUNT_ID = a~ACCOUNT_ID; dep~ID = d["id"]; dep~REVISION = d["revision"]
  dep~OPERATION = row["OPERATION"]; dep~SERVICE = d["service"]; dep~FAMILY = d["family"]
  dep~ADAPTER_QUALIFIED = 1; dep~DEPLOYMENT_VERIFIED = 1
  do hop over .CmServiceBook~HOPS~makeArray(" ")
    dep[hop || "_ZONE"] = d["custodyHops"][hop]
  end
  dep~FEATURES = ""
  dep~MAX_INPUT_BYTES = d["maxBytes"]
  ev = .directory~new
  ev~ID = d["id"]; ev~REVISION = d["revision"]; ev~OPERATION = row["OPERATION"]
  ev~QUALITY = e["quality"]; ev~SAMPLES = e["samples"]; ev~INDEPENDENT = (e["independent"] = 1); ev~EVIDENCE = e["evidence"]
  ev~EVIDENCE_CURRENT = (e["expires"] > .DateTime~new~ticks)
  qt = .directory~new
  qt~TENANT = a~TENANT; qt~ACCOUNT_ID = a~ACCOUNT_ID; qt~ID = d["id"]; qt~REVISION = d["revision"]; qt~OPERATION = row["OPERATION"]
  qt~CURRENT = 1
  qt~COST = minutes * d["tariffMicro"]
  qt~LATENCY = d["latency"]
  qt~PER_CALL_CAP = perCall
  qt~REMAINING_DAILY_CAP = remaining
  p = .CmProviderProfileAssembler~new~assemble(a, dep, ev, qt)
  if p == .nil then do
    /* a stale evidence record is not repairable here: the router will
       refuse it as DEPLOYMENT                                           */
    p = .directory~new
    p~TENANT = acc~TENANT; p~ID = d["id"]; p~SERVICE = d["service"]
    p~ACTIVE = 1; p~CREDENTIAL_VERIFIED = 1; p~ADAPTER_QUALIFIED = 1; p~DEPLOYMENT_VERIFIED = 1; p~EVIDENCE_CURRENT = 0
  end
  return p

/* ---- SV09 ---- */
::method confirm
  expose host
  use strict arg acc, jobId, quoteId
  numeric digits 20
  if \self~ready then return self~unavailable
  j = self~jobs(acc~TENANT)
  row = j~job(jobId, acc~ACCOUNT)
  if row == .nil then do
    j~close
    return .WireUIResult~failure("UNKNOWN_JOB", "no such job on this account")
  end
  if row["STATE"] <> "QUOTED" then do
    j~close
    return .WireUIResult~failure("WRONG_STATE", "job" jobId "is" row["STATE"])
  end
  if row["QUOTE_ID"] \== quoteId then do
    j~close
    return .WireUIResult~failure("QUOTE_MISMATCH", "that is not this job's quote")
  end
  if .DateTime~new~ticks >= row["QUOTE_EXPIRES"] then do
    j~close
    return .WireUIResult~failure("QUOTE_EXPIRED", "the quote has expired; ask the model to route the job again")
  end
  j~put(jobId, "confirmed_at", .DateTime~new~utcIsoDate)
  j~put(jobId, "state", "CONFIRMED")
  j~close
  host~logLine("service confirm tenant" acc~TENANT "job" jobId "code CONFIRMED")
  return .WireUIResult~success(dir2("jobId", jobId, "quoteId", quoteId), "CONFIRMED")

/* ---- SV10-SV15 ---- */
::method inputRef
  /* the uploaded audio's record in the live book: the job zone's countries */
  expose host
  use strict arg acc, jobId, row, zone
  countries = host~zoneFile~zones[zone]
  if countries == .nil then return .nil
  oid = "CORNERMAN:SVCIN:" || jobId~upper
  host~zoneFile~book~putPolicy(.StorageZonePolicy~new(oid, "sha256:" || row["INPUT_DIGEST"], countries, "service-input:" || acc~TENANT || ":" || jobId))
  return .CmProviderDataRef~new(oid, "sha256:" || row["INPUT_DIGEST"])

::method deploymentOf
  /* the door's zone adapter: the deployment a job's quote names */
  expose book
  use strict arg acc, jobId
  if \self~ready then return .nil
  j = self~jobs(acc~TENANT)
  row = j~job(jobId, acc~ACCOUNT)
  j~close
  if row == .nil then return .nil
  if row["DEPLOYMENT"] == .nil | row["DEPLOYMENT"] = "" then return .nil
  return book~deployment(row["DEPLOYMENT"])

::method run
  expose host book compiler adapters
  use strict arg acc, jobId, pol
  numeric digits 20
  if \self~ready then return self~unavailable
  j = self~jobs(acc~TENANT)
  row = j~job(jobId, acc~ACCOUNT)
  if row == .nil then do
    j~close
    return .WireUIResult~failure("UNKNOWN_JOB", "no such job on this account")
  end
  select
    when row["STATE"] = "VERIFIED" then code = "ALREADY_RUN"
    when row["STATE"] = "UNKNOWN_BILLING" then code = "UNKNOWN_BILLING"
    when row["STATE"] = "SUBMITTING" then code = "IN_FLIGHT"
    when row["STATE"] <> "CONFIRMED" then code = "NOT_CONFIRMED"
    when .DateTime~new~ticks >= row["QUOTE_EXPIRES"] then code = "QUOTE_EXPIRED"
    otherwise code = ""
  end
  if code <> "" then do
    j~close
    return .WireUIResult~failure(code, "job" jobId "cannot run:" code~lower~changeStr("_", " "))
  end
  d = book~deployment(row["DEPLOYMENT"])
  if d == .nil then do
    j~close
    return .WireUIResult~failure("DEPLOYMENT_GONE", "the quoted deployment is no longer in Tom's service book; route the job again")
  end
  if d["revision"] \== row["REVISION"] then do
    j~close
    return .WireUIResult~failure("DEPLOYMENT_CHANGED", "the quoted deployment has changed; route the job again")
  end
  key = host~vault~reveal(acc~TENANT, d["provider"])
  if key == .nil then do
    j~close
    return .WireUIResult~failure("CREDENTIAL", "register a key for" d["provider"] "on the Cornerman site")
  end
  zone = host~zone
  if pol \== .nil then if pol~residencyZone <> "" then zone = pol~residencyZone~upper
  input = self~inputRef(acc, jobId, row, zone)
  if input == .nil then do
    j~close
    return .WireUIResult~failure("ZONE_DENIED", "this job's zone is not in the zone file")
  end
  t = host~zoneFile~this
  route = .array~of(t~NODE, d["route"], d["node"], d["endpoint"], d["workspace"])
  authority = .CmServiceAuthority~new(host~zoneFile~book, jobId)
  gate = .CmProviderZoneGate~new(authority)
  dep = .directory~new
  dep~ADAPTER = d["adapter"]; dep~SERVICE = d["service"]; dep~ENDPOINT_ID = d["endpoint"]; dep~MODEL = d["model"]
  dep~LANGUAGE_MAP = d["languageMap"]
  r = adapters~recipe(d["adapter"])
  if r \== .nil then dep~AUTH_KIND = r[5]
  job = .directory~new
  job~OPERATION = row["OPERATION"]; job~INPUT = input; job~LANGUAGE = row["LANGUAGE"]; job~JOB_ID = jobId
  intent = compiler~submit(dep, job)
  if intent == .nil then do
    j~close
    return .WireUIResult~failure("ADAPTER", "the deployment's adapter cannot express this job (language" row["LANGUAGE"] || ")")
  end
  zc = gate~checkIntent(.array~of(input), intent, route, route)
  if zc \== "OK" then do
    j~close
    host~logLine("service run tenant" acc~TENANT "job" jobId "zone" zc "code ZONE_DENIED")
    return .WireUIResult~failure("ZONE_DENIED", "the route to" d["id"] "is outside this job's zone:" zc)
  end
  expected = .directory~new
  expected["SUBMIT"] = route; expected["COLLECT"] = route; expected["VERIFY"] = route
  js = .CmProviderJobState~new(jobId, "SYNC", .array~of(input), expected, gate, authority)
  att = js~begin("SUBMIT", route)
  if \datatype(att, "W") then do
    j~close
    return .WireUIResult~failure("ZONE_DENIED", "the submit phase was not admitted:" att)
  end
  bytes = host~fileBox~read(self~dir(acc~TENANT) || jobId || ".input", self~place(acc~TENANT, jobId, "input"))
  if bytes == .nil then do
    j~close
    return .WireUIResult~failure("INPUT_GONE", "the uploaded audio is missing or does not verify")
  end
  /* the journal first: SUBMITTING before any byte (SV12, SV13) */
  j~put(jobId, "day", .DateTime~new~utcIsoDate~left(10))
  j~put(jobId, "sent_at", .DateTime~new~utcIsoDate)
  j~put(jobId, "state", "SUBMITTING")
  boundary = "cornerman-" || randomHex(12)
  body = .CmServiceDesk~multipart(boundary, intent~BODY, bytes, "audio.wav", "audio/wav")
  headers = .directory~new
  headers["Authorization"] = "Bearer" key
  headers["Content-Type"] = "multipart/form-data; boundary=" || boundary
  url = d["base"] || intent~PATH_TEMPLATE
  host~logLine("service run tenant" acc~TENANT "job" jobId "deployment" d["id"] "zone OK code SUBMITTING")
  resp = host~transport~post(url, headers, body)
  if resp~STATUS = 0 then do
    s = js~finish(att, "AMBIGUOUS")
    j~put(jobId, "state", "UNKNOWN_BILLING")
    j~close
    host~logLine("service run tenant" acc~TENANT "job" jobId "code UNKNOWN_BILLING")
    return .WireUIResult~failure("UNKNOWN_BILLING", "the provider did not answer; the job may have been billed and is not sent again. Reconcile it with the provider before routing a new job.", dir1("jobId", jobId))
  end
  if \resp~OK then do
    s = js~finish(att, "FAILED")
    j~put(jobId, "state", "FAILED")
    j~close
    host~logLine("service run tenant" acc~TENANT "job" jobId "status" resp~STATUS "code FAILED")
    return .WireUIResult~failure("PROVIDER_FAILED", "the provider refused the job (HTTP" resp~STATUS || ")", dir1("jobId", jobId))
  end
  s = js~finish(att, "READY")
  text = .CmServiceDesk~transcriptOf(resp~BODY)
  /* collect: the transcript sealed, its policy derived from the input's */
  att = js~begin("COLLECT", route)
  outDig = .SHA256~new(text)~digest~lower
  x = host~fileBox~write(self~dir(acc~TENANT) || jobId || ".result", text, self~place(acc~TENANT, jobId, "result"))
  inPol = host~zoneFile~book~policy(input)
  outOid = "CORNERMAN:SVCOUT:" || jobId~upper
  host~zoneFile~book~putPolicy(.StorageZonePolicy~new(outOid, "sha256:" || outDig, inPol~countries, "service-result:" || acc~TENANT || ":" || jobId))
  outRef = .CmProviderDataRef~new(outOid, "sha256:" || outDig)
  s = js~finish(att, "STAGED", outRef)
  /* verify: a transcript is non-empty text; READY is never VERIFIED */
  att = js~begin("VERIFY", route)
  if text~strip = "" then do
    s = js~finish(att, "FAILED")
    j~put(jobId, "state", "FAILED")
    j~close
    return .WireUIResult~failure("RESULT_INVALID", "the provider answered with no transcript", dir1("jobId", jobId))
  end
  s = js~finish(att, "VERIFIED")
  j~put(jobId, "result_digest", outDig)
  j~put(jobId, "state", s)
  j~close
  host~logLine("service run tenant" acc~TENANT "job" jobId "deployment" d["id"] "chars" text~length "code" s)
  v = .directory~new
  v["jobId"] = jobId
  v["state"] = s
  v["deployment"] = d["id"]
  v["costMicroUsd"] = row["QUOTE_COST"]
  v["zoneCheck"] = zc
  v["resultZone"] = inPol~countries
  v["truncated"] = text~length > self~ANSWER_BYTES
  v["transcript"] = text~left(min(text~length, self~ANSWER_BYTES))
  return .WireUIResult~success(v, "VERIFIED")

::method status
  use strict arg acc, jobId
  if \self~ready then return self~unavailable
  j = self~jobs(acc~TENANT)
  row = j~job(jobId, acc~ACCOUNT)
  j~close
  if row == .nil then return .WireUIResult~failure("UNKNOWN_JOB", "no such job on this account")
  v = .directory~new
  do k over .array~of("ID", "OPERATION", "LANGUAGE", "STATE", "INPUT_BYTES", "SECONDS", "DEPLOYMENT", "QUOTE_ID", "QUOTE_COST", "CONFIRMED_AT", "SENT_AT", "CREATED", "UPDATED")
    val = row[k]
    if val == .nil then val = ""
    v[k~lower] = val
  end
  return .WireUIResult~success(v, row["STATE"])

::method recover
  /* SV13: jobs found SUBMITTING at start are UNKNOWN_BILLING */
  expose host
  use strict arg tenants
  n = 0
  do t over tenants
    f = host~tenantDir(t) || "services.sqlite"
    if \.File~new(f)~exists then iterate
    j = .CmServiceJobs~new(f)
    do row over j~inFlight
      j~put(row["ID"], "state", "UNKNOWN_BILLING")
      n = n + 1
    end
    j~close
  end
  return n

::method transcriptOf class
  use strict arg body
  t = body~strip
  if t~left(1) == "{" then do
    signal on syntax name plain
    doc = .json~fromJSON(t)
    if doc~isA(.Directory) | doc~isA(.Table) | doc~isA(.StringTable) then if doc~hasIndex("text") then return "" || doc["text"]
    return ""
  end
plain:
  return "" || t

::method multipart class
  use strict arg boundary, fields, bytes, fileName, fileType
  crlf = "0d0a"x
  out = .MutableBuffer~new
  names = fields~allIndexes~sort
  do n over names
    v = fields[n]
    out~append("--" || boundary || crlf)
    if v~isA(.CmProviderBinding) then do
      out~append('Content-Disposition: form-data; name="' || n || '"; filename="' || fileName || '"' || crlf)
      out~append("Content-Type:" fileType || crlf || crlf)
      out~append(bytes)
    end
    else do
      out~append('Content-Disposition: form-data; name="' || n || '"' || crlf || crlf)
      out~append(v~string)
    end
    out~append(crlf)
  end
  out~append("--" || boundary || "--" || crlf)
  return out~string

::routine argOf
  use strict arg args, name
  if args == .nil then return ""
  do k over args~allIndexes
    if k~upper == name~upper then do
      v = args[k]
      if v == .nil then return ""
      return v~string
    end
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

::routine randomHex
  use strict arg n
  return .ShKeyVault~randomHex(n)

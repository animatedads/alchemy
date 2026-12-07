/* Cornerman provider-routing core, Architect Tom Dyer; code ChatGPT, 2026-12-07.
 * No transport, secrets, filesystem outside discovery catalogue, or permission grants.
 * Input profiles are trusted *server projections*, never MCP arguments.
 */
::class CmProviderCatalogue public
::method init
  expose entries
  use strict arg path
  entries = .table~new
  do line over .stream~new(path)~arrayIn
    if line~strip = "" | line~left(1) = "#" then iterate
    parts = line~makeArray("|")
    if parts~items <> 6 then raise syntax 88.900 array("Malformed catalogue row")
    id = parts[1]
    if entries~hasIndex(id) then raise syntax 88.900 array("Duplicate catalogue service" id)
    if parts[6]~left(8) <> "https://" then raise syntax 88.900 array("Missing source" id)
    entries[id] = parts
  end
::method supports
  expose entries
  use strict arg id, operation
  if \entries~hasIndex(id) then return .false
  return wordpos(operation, entries[id][3]) > 0
::method size
  expose entries
  return entries~items

::class CmProviderGrade public
/* Grade is specific to workload/rubric/revision, NOT provider or brand.
 * quality is a 0..1000 independently measured score; n distinct fixtures.
 * conservative shrinkage penalty: 1000/(n+1), rounded upward.
 */
::method evaluate class
  use strict arg quality, n, independent, evidence
  if independent \== 1 | evidence == "" | evidence == .nil then return -1
  if \datatype(quality,"W") | \datatype(n,"W") then return -1
  if quality < 0 | quality > 1000 | n < 20 then return -1
  return max(0, quality - (1000 + n) % (n + 1))
::method band class
  use strict arg grade
  select
    when grade >= 900 then return "A"
    when grade >= 800 then return "B"
    when grade >= 700 then return "C"
    when grade >= 0 then return "D"
    otherwise return "UNQUALIFIED"
  end

::class CmProviderRouter public
::method init
  expose catalogue
  use strict arg catalogue

::method plan
  expose catalogue
  use strict arg req, profiles
  numeric digits 20
  out = .directory~new
  out~CODE = "NO_ELIGIBLE_ROUTE"
  out~REJECTED = .directory~new
  out~ROUTE = ""
  if req~POLICY_ALLOWED \== 1 then do
    out~CODE = "POLICY_FORBIDDEN"
    return out
  end
  zone = req~ZONE
  if zone == "UNKNOWN" | zone == "CANNOT_TELL" | zone == "CANNOT TELL" | zone == .nil then zone = "UKEU"
  if wordpos(zone,"UKEU US") = 0 then do
    out~CODE = "ZONE_UNRESOLVED"
    return out
  end
  if req~NODE_ZONE \== zone then do
    out~CODE = "REFER"
    out~REQUIRED_ZONE = zone
    return out
  end
  if req~MODE == "SECOND_OPINION" then do
    if req~HOLD_VERDICT \== "ESCALATE" & req~HOLD_VERDICT \== "BUDGET" then do
      out~CODE = "GATE_NOT_MET"
      return out
    end
    if req~OPERATION \== "REASON" | req~CALLER_FAMILY == "" | req~CALLER_FAMILY == .nil then do
      out~CODE = "INVALID_REQUEST"
      return out
    end
  end
  else if req~MODE \== "SERVICE" then do
    out~CODE = "INVALID_REQUEST"
    return out
  end
  do field over .array~of("INPUT_BYTES","MAX_COST","MAX_LATENCY","MIN_GRADE")
    if \self~nonnegative(req[field]) then do
      out~CODE = "INVALID_REQUEST"
      return out
    end
  end
  if req~MIN_GRADE > 1000 | req~TENANT == "" | req~TENANT == .nil | req~OPERATION == "" | req~OPERATION == .nil then do
    out~CODE = "INVALID_REQUEST"
    return out
  end
  best = .nil
  bestGrade = -1
  do p over profiles
    /* Never disclose other tenants' deployment ids in diagnostics. */
    if p~TENANT \== req~TENANT then iterate
    reason = self~reject(req,p,zone)
    if reason \== "" then do
      out~REJECTED[p~ID] = reason
      iterate
    end
    grade = .CmProviderGrade~evaluate(p~QUALITY,p~SAMPLES,p~INDEPENDENT,p~EVIDENCE)
    if grade < req~MIN_GRADE then do
      out~REJECTED[p~ID] = "GRADE"
      iterate
    end
    better = best == .nil
    if \better then do
      select
        when grade > bestGrade then better = .true
        when grade < bestGrade then nop
        when p~COST < best~COST then better = .true
        when p~COST > best~COST then nop
        when p~LATENCY < best~LATENCY then better = .true
        when p~LATENCY > best~LATENCY then nop
        otherwise better = p~ID << best~ID
      end
    end
    if better then do
      best = p
      bestGrade = grade
    end
  end
  if best \== .nil then do
    out~CODE = "PROPOSED"
    out~ROUTE = best~ID
    out~SERVICE = best~SERVICE
    out~GRADE = bestGrade
    out~BAND = .CmProviderGrade~band(bestGrade)
    out~ZONE = zone
    out~ESTIMATED_MICROUSD = best~COST
    out~ESTIMATED_MS = best~LATENCY
    out~AUTHORIZATION = "USER_CONFIRMATION_REQUIRED"
  end
  return out

::method reject private
  expose catalogue
  use strict arg req,p,zone
  if p~ACTIVE \== 1 | p~CREDENTIAL_VERIFIED \== 1 then return "CREDENTIAL"
  if p~ADAPTER_QUALIFIED \== 1 then return "ADAPTER"
  if p~DEPLOYMENT_VERIFIED \== 1 | p~EVIDENCE_CURRENT \== 1 then return "DEPLOYMENT"
  if p~ID == .nil | p~ID == "" | p~SERVICE == .nil then return "DEPLOYMENT"
  if p~OPERATION \== req~OPERATION then return "OPERATION"
  if \catalogue~supports(p~SERVICE,req~OPERATION) then return "CATALOGUE"
  if req~ALLOWED_SERVICES == .nil then return "POLICY"
  if wordpos(p~SERVICE,req~ALLOWED_SERVICES) == 0 then return "POLICY"
  if req~PREFERRED_SERVICE \== "" & req~PREFERRED_SERVICE \== .nil then if p~SERVICE \== req~PREFERRED_SERVICE then return "PREFERENCE"
  do field over .array~of("EGRESS_ZONE","PROCESS_ZONE","RESULT_ZONE","TRANSIT_ZONE")
    if p[field] \== zone then return "ZONE:" || field
  end
  do field over .array~of("STORAGE_ZONE","LOG_ZONE","FALLBACK_ZONE","SUBPROCESSOR_ZONE","CONTROL_ZONE","BACKUP_ZONE","SUPPORT_ZONE")
    if p[field] \== zone & p[field] \== "NONE" then return "ZONE:" || field
  end
  if req~MODE == "SECOND_OPINION" then do
    if p~FAMILY == "" | p~FAMILY == .nil | p~FAMILY~upper == req~CALLER_FAMILY~upper then return "FAMILY"
  end
  if req~FEATURES \== "" & req~FEATURES \== .nil then do
    if p~FEATURES == .nil then return "FEATURE"
    do f over req~FEATURES~makeArray(" ")
      if f \== "" then if wordpos(f,p~FEATURES) == 0 then return "FEATURE"
    end
  end
  do field over .array~of("MAX_INPUT_BYTES","COST","LATENCY","PER_CALL_CAP","REMAINING_DAILY_CAP")
    if \self~nonnegative(p[field]) then return "ESTIMATE"
  end
  if req~INPUT_BYTES > p~MAX_INPUT_BYTES then return "INPUT_BOUND"
  if p~COST > req~MAX_COST | p~COST > p~PER_CALL_CAP | p~COST > p~REMAINING_DAILY_CAP then return "COST"
  if p~LATENCY > req~MAX_LATENCY then return "LATENCY"
  if .CmProviderGrade~evaluate(p~QUALITY,p~SAMPLES,p~INDEPENDENT,p~EVIDENCE) < 0 then return "GRADE"
  return ""

::method nonnegative private
  use strict arg value
  if value == .nil then return .false
  if \datatype(value,"W") then return .false
  return value >= 0

::class CmProviderProfileAssembler public
/* Compile independently sourced server records into one operation profile.
 * Account: from user-channel vault metadata (never raw credential).
 * Deployment: operator-qualified catalogue deployment and custody manifest.
 * Evidence: independent benchmark store. Quote: server tariff/cap projector.
 * Caller must authenticate these stores and check expiries before assembly.
 * A mismatch is not repairable by the model.
 */
::method assemble
  use strict arg account, dep, evidence, quote
  do fld over .array~of("TENANT","ACCOUNT_ID")
    if account[fld] == .nil | account[fld] == "" then return .nil
    if account[fld] \== dep[fld] | account[fld] \== quote[fld] then return .nil
  end
  do fld over .array~of("ID","REVISION","OPERATION")
    if dep[fld] == .nil | dep[fld] == "" then return .nil
    if dep[fld] \== evidence[fld] | dep[fld] \== quote[fld] then return .nil
  end
  if account~SERVICE \== dep~SERVICE then return .nil
  if account~ACTIVE \== 1 | account~CREDENTIAL_VERIFIED \== 1 then return .nil
  if dep~DEPLOYMENT_VERIFIED \== 1 | dep~ADAPTER_QUALIFIED \== 1 then return .nil
  if evidence~EVIDENCE_CURRENT \== 1 | quote~CURRENT \== 1 then return .nil
  p = .directory~new
  do fld over .array~of("TENANT","ACTIVE","CREDENTIAL_VERIFIED")
    p[fld] = account[fld]
  end
  do fld over .array~of("ID","SERVICE","OPERATION","FAMILY","ADAPTER_QUALIFIED","DEPLOYMENT_VERIFIED","EGRESS_ZONE","TRANSIT_ZONE","PROCESS_ZONE","RESULT_ZONE","STORAGE_ZONE","LOG_ZONE","FALLBACK_ZONE","SUBPROCESSOR_ZONE","CONTROL_ZONE","BACKUP_ZONE","SUPPORT_ZONE","FEATURES","MAX_INPUT_BYTES")
    p[fld] = dep[fld]
  end
  do fld over .array~of("QUALITY","SAMPLES","INDEPENDENT","EVIDENCE","EVIDENCE_CURRENT")
    p[fld] = evidence[fld]
  end
  do fld over .array~of("COST","LATENCY","PER_CALL_CAP","REMAINING_DAILY_CAP")
    p[fld] = quote[fld]
  end
  return p

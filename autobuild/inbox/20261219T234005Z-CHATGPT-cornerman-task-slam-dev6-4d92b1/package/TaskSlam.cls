/* Cornerman Task SLAM. Architecture Tom Dyer. Code CHATGPT; dev2 strict comparisons Claude (Opus 5.5).
 * The host supplies authenticated authority, a signed Record journal and
 * a trusted AlchemyTest evidence reader. See README for adapter contracts.
 */
::requires "CryptoForeignRuntimeProvider.cls"

/* Install explicitly at the resident service bootstrap. Seals never silently
 * fall back to the portable provider. The bridge and key provisioning remain
 * host responsibilities. */
::class TskCrypto public
::method install class
  use strict arg bridge = (.CryptoForeignRuntimeInstaller~defaultDirectBridge)
  installed = .CryptoForeignRuntimeInstaller~install(bridge)
  probe = .SHA256~new("task-slam crypto probe")~digest
  self~requireProvider
  return "foreign.openssl.crypto"

::method requireProvider class
  broker = .RuntimeImplementationSwitch~broker
  if broker == .nil then raise syntax 88.900 array("Task SLAM crypto provider missing")
  ev = broker~lastEvidence
  if ev == .nil then raise syntax 88.900 array("Task SLAM crypto evidence missing")
  if ev~operationId \== "crypto.sha256.digest/1" | ev~providerId \== "foreign.openssl.crypto" | ,
     ev~outcomeCode \== "COMPLETED" then
    raise syntax 88.900 array("Task SLAM requires foreign.openssl.crypto SHA-256")

::method digest class
  use strict arg bytes
  digest = .SHA256~new(bytes)~digest~lower
  self~requireProvider
  return digest

::class TskData public
::method map class
  return .Directory~new

::method copy class
  use strict arg value
  if value == .nil then return .nil
  if value~isA(.Directory) then do
    copied = .Directory~new
    do key over value~allIndexes
      copied[key] = self~copy(value[key])
    end
    return copied
  end
  if value~isA(.Array) then do
    copied = .Array~new
    do item over value
      copied~append(self~copy(item))
    end
    return copied
  end
  if value~isA(.String) then return value~string
  raise syntax 88.900 array("Unsupported task data type")

::method canonical class
  use strict arg value
  if value == .nil then return "null"
  if value~isA(.Directory) then do
    keys = value~allIndexes
    keys~sort
    out = "{"
    sep = ""
    do key over keys
      if key == "" | verify(key, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_") \= 0 then
        raise syntax 88.900 array("Invalid record key")
      out ||= sep || self~quote(key) || ":" || self~canonical(value[key])
      sep = ","
    end
    return out || "}"
  end
  if value~isA(.Array) then do
    out = "["
    sep = ""
    do item over value
      out ||= sep || self~canonical(item)
      sep = ","
    end
    return out || "]"
  end
  if \value~isA(.String) then raise syntax 88.900 array("Expected string")
  return self~quote(value)

::method quote class
  use strict arg s
  out = '"'
  do i = 1 to s~length
    c = s~substr(i, 1)
    n = c~c2d
    select
      when n = 34 then out ||= '\"'
      when n = 92 then out ||= '\\'
      when n = 8 then out ||= '\b'
      when n = 9 then out ||= '\t'
      when n = 10 then out ||= '\n'
      when n = 12 then out ||= '\f'
      when n = 13 then out ||= '\r'
      when n < 32 then out ||= '\u00' || c~c2x~lower
      otherwise out ||= c
    end
  end
  return out || '"'

::method hash class
  use strict arg bytes
  return .TskCrypto~digest(bytes)

::method hashRecord class
  use strict arg value
  return "c1:" || self~hash("c1:" || self~canonical(value))

::method idOK class
  use strict arg value
  if value == .nil then return .false
  return value~length >= 1 & value~length <= 80 & ,
    verify(value, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._:-") = 0

::method hashOK class
  use strict arg value
  if value == .nil then return .false
  return value~length = 64 & verify(value, "0123456789abcdef") = 0

::method natural class
  use strict arg value
  if value == .nil then return .false
  if value == "" | value~length > 9 then return .false
  return verify(value, "0123456789") = 0 & (value == "0" | value~left(1) \== "0")

::method form class
  use strict arg template, task, step, revision, attempt, build
  s = changestr("{TASK}", template, task)
  s = changestr("{STEP}", s, step)
  s = changestr("{REVISION}", s, revision)
  s = changestr("{ATTEMPT}", s, attempt)
  s = changestr("{BUILD_SHA256}", s, build)
  s = changestr("0d"x, s, "")
  cleaned = .Array~new
  do forever
    cut = pos("0a"x, s)
    if cut = 0 then line = s
    else line = s~left(cut - 1)
    do while line~length > 0
      tail = line~right(1)
      if tail \== " " & tail \== "09"x then leave
      line = line~left(line~length - 1)
    end
    cleaned~append(line)
    if cut = 0 then leave
    s = s~substr(cut + 1)
  end
  first = 1
  last = cleaned~items
  do while first <= last
    if cleaned[first] \== "" then leave
    first += 1
  end
  do while last >= first
    if cleaned[last] \== "" then leave
    last -= 1
  end
  replyData = ""
  do i = first to last
    if i > first then replyData ||= "0a"x
    replyData ||= cleaned[i]
  end
  return replyData

::class TaskSlam public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-18"

::method init
  expose task journal authority evidence clock ids
  use strict arg task, journal, authority, evidence, clock, ids
  if \.TskData~idOK(task) then raise syntax 88.900 array("Invalid task ID")
  probe = .TskCrypto~digest("task-slam bootstrap check")

::method answer private
  use strict arg code, detail
  a = .Directory~new
  a["CODE"] = code
  a["DETAIL"] = detail
  return a

::method get public
  expose task journal authority
  use strict arg context
  if \authority~allowed(context, "TASK.GET", "") then return self~answer("DENIED", "TASK.GET")
  events = journal~readVerified(task)
  state = self~project(events)
  state["SEQUENCE"] = events~items~string
  return .TskData~copy(state)

::method execute public
  expose task journal authority evidence clock ids
  use strict arg context, request
  numeric digits 24
  req = .TskData~copy(request)
  op = req["OP"]
  rid = req["REQUEST_ID"]
  if op == .nil | \.TskData~idOK(rid) then return self~answer("INVALID", "operation or request ID")
  rh = .TskData~hashRecord(req)
  if \authority~allowed(context, op, rh) then return self~answer("DENIED", op)
  if op == "PLAN.SEAL" | op == "STEP.RECONCILE" then
    if \authority~human(context) then return self~answer("DENIED", "human approval required")
  actor = authority~actor(context)
  if \.TskData~idOK(actor) then return self~answer("DENIED", "invalid authenticated actor")
  events = journal~readVerified(task)
  do event over events
    if event["REQUEST_ID"] == rid then do
      storedHash = event["REQUEST_HASH"]
      compareHash = rh
      /* Dev2 journal entries used an untagged canonical request hash.
         Only replay against an already verified historical record this way. */
      if .TskData~hashOK(storedHash) then compareHash = .TskData~hash(.TskData~canonical(req))
      if storedHash \== compareHash | event["ACTOR"] \== actor then
        return self~answer("CONFLICT", "request ID reused")
      return .TskData~copy(event["RESULT"])
    end
  end
  expected = req["EXPECTED"]
  if \.TskData~natural(expected) then return self~answer("INVALID", "expected sequence")
  if expected \= events~items then return self~answer("CONFLICT", "stale sequence")
  state = self~project(events)
  now = clock~seconds
  if \.TskData~natural(now) then return self~answer("INVALID", "clock")
  replyData = self~decide(state, req, actor, now, context)
  if replyData["CODE"] \== "OK" then return replyData
  event = .Directory~new
  event["TASK"] = task
  event["REQUEST_ID"] = rid
  event["REQUEST_HASH"] = rh
  event["ACTOR"] = actor
  event["TIME"] = now
  event["REQUEST"] = req
  event["RESULT"] = replyData
  /* Adapter must atomically compare sequence, sign and append, returning
     false on a concurrent update. It must authenticate context itself. */
  if \journal~append(task, expected, event, context) then return self~answer("CONFLICT", "journal changed")
  return .TskData~copy(replyData)

::method project private
  use strict arg events
  s = .Directory~new
  s["SEQUENCE"] = events~items~string
  s["DRAFT"] = .nil
  s["DRAFT_HASH"] = ""
  s["DRAFT_AUTHOR"] = ""
  s["PLANNER"] = ""
  s["PLAN"] = .nil
  s["PLAN_HASH"] = ""
  s["STEPS"] = .Directory~new
  s["HISTORY"] = .Array~new
  s["CHARGED"] = "0"
  s["SPEND"] = .Directory~new
  s["COUNTS"] = .Directory~new
  s["REVISIONS"] = .Directory~new
  do event over events
    self~reduce(s, event)
  end
  return s

::method reduce private
  use strict arg s, event
  req = event["REQUEST"]
  res = event["RESULT"]
  op = req["OP"]
  select
    when op == "PLAN.PROPOSE" then do
      s["DRAFT"] = .TskData~copy(req["PLAN"])
      s["DRAFT_HASH"] = res["PLAN_HASH"]
      s["DRAFT_AUTHOR"] = event["ACTOR"]
    end
    when op == "PLAN.SEAL" then do
      s["PLAN"] = .TskData~copy(s["DRAFT"])
      s["PLAN_HASH"] = s["DRAFT_HASH"]
      s["PLANNER"] = s["DRAFT_AUTHOR"]
      s["REVISIONS"][s["PLAN"]["REVISION"]] = s["PLAN_HASH"]
      s["STEPS"] = .Directory~new
      do def over s["PLAN"]["STEPS"]
        st = .Directory~new
        st["DEF"] = .TskData~copy(def)
        st["STATUS"] = "PENDING"
        st["ATTEMPTS"] = .Array~new
        st["CHARGED"] = "0"
        if s["SPEND"][def["ID"]] \== .nil then st["CHARGED"] = s["SPEND"][def["ID"]]
        s["STEPS"][def["ID"]] = st
      end
      s["DRAFT"] = .nil
      s["DRAFT_HASH"] = ""
    end
    when op == "STEP.CLAIM" then do
      st = s["STEPS"][req["STEP"]]
      if st["STATUS"] == "RUNNING" then do
        old = st["ATTEMPTS"][st["ATTEMPTS"]~items]
        old["STATUS"] = "EXPIRED"
      end
      a = .Directory~new
      a["ID"] = res["ATTEMPT"]
      a["FENCE"] = res["FENCE"]
      a["START"] = event["TIME"]
      a["EXPIRES"] = res["EXPIRES"]
      a["ACTOR"] = event["ACTOR"]
      a["STATUS"] = "RUNNING"
      a["PLAN_HASH"] = s["PLAN_HASH"]
      a["RESERVE"] = req["RESERVE"]
      a["BUILD"] = ""
      a["EVIDENCE"] = ""
      st["ATTEMPTS"]~append(a)
      st["STATUS"] = "RUNNING"
      st["CHARGED"] = (st["CHARGED"] + req["RESERVE"])~string
      s["CHARGED"] = (s["CHARGED"] + req["RESERVE"])~string
      s["SPEND"][req["STEP"]] = st["CHARGED"]
      n = 0
      if s["COUNTS"][req["STEP"]] \== .nil then n = s["COUNTS"][req["STEP"]]
      s["COUNTS"][req["STEP"]] = (n + 1)~string
    end
    when op == "STEP.RENEW" then do
      st = s["STEPS"][req["STEP"]]
      a = st["ATTEMPTS"][st["ATTEMPTS"]~items]
      a["EXPIRES"] = res["EXPIRES"]
    end
    when op == "STEP.EXPIRE" then do
      st = s["STEPS"][req["STEP"]]
      a = st["ATTEMPTS"][st["ATTEMPTS"]~items]
      a["STATUS"] = res["STATUS"]
      st["STATUS"] = res["STATUS"]
    end
    when op == "STEP.SUBMIT" then do
      st = s["STEPS"][req["STEP"]]
      a = st["ATTEMPTS"][st["ATTEMPTS"]~items]
      a["BUILD"] = req["BUILD"]
      a["STATUS"] = "AWAITING_VERIFICATION"
      st["STATUS"] = "AWAITING_VERIFICATION"
    end
    when op == "STEP.VERIFY" then do
      st = s["STEPS"][req["STEP"]]
      a = st["ATTEMPTS"][st["ATTEMPTS"]~items]
      a["EVIDENCE"] = req["EVIDENCE_REF"]
      a["STATUS"] = res["STATUS"]
      st["STATUS"] = res["STATUS"]
    end
    when op == "STEP.RECONCILE" then do
      st = s["STEPS"][req["STEP"]]
      a = st["ATTEMPTS"][st["ATTEMPTS"]~items]
      a["STATUS"] = res["STATUS"]
      st["STATUS"] = res["STATUS"]
      a["EVIDENCE"] = req["EVIDENCE_REF"]
      if res["STATUS"] == "PASSED" then a["BUILD"] = req["BUILD"]
    end
    otherwise nop
  end
  s["HISTORY"]~append(.TskData~copy(event))
  return

::method validatePlan private
  use strict arg plan
  if plan == .nil then return "missing plan"
  if \.TskData~idOK(plan["REVISION"]) then return "revision ID"
  if plan["SCOPE"] == .nil then return "scope required"
  if plan["SCOPE"] == "" then return "scope required"
  if \.TskData~natural(plan["BUDGET"]) then return "task budget"
  defs = plan["STEPS"]
  if defs == .nil then return "missing steps"
  if \defs~isA(.Array) then return "steps must be an array"
  if defs~items = 0 then return "empty steps"
  seen = .Directory~new
  do d over defs
    id = d["ID"]
    if \.TskData~idOK(id) then return "step ID"
    if seen[id] \== .nil then return "duplicate step"
    seen[id] = d
    if \.TskData~natural(d["BUDGET"]) then return "step budget"
    if \.TskData~natural(d["MAX_ATTEMPTS"]) then return "attempt limit"
    if d["MAX_ATTEMPTS"] < 1 then return "attempt limit"
    if \.TskData~natural(d["LEASE_SECONDS"]) then return "lease duration"
    if d["LEASE_SECONDS"] < 1 then return "lease duration"
    if \.TskData~natural(d["MAX_SECONDS"]) then return "time limit"
    if d["MAX_SECONDS"] < 1 then return "time limit"
    if d["EFFECT"] \== "INTERNAL" & d["EFFECT"] \== "EXTERNAL" then return "effect"
    if d["DEPENDS"] == .nil then return "dependencies"
    if \d["DEPENDS"]~isA(.Array) then return "dependencies"
    t = d["TEST_TEMPLATE"]
    if t == .nil then return "test template"
    do token over .Array~of("{TASK}", "{STEP}", "{REVISION}", "{ATTEMPT}", "{BUILD_SHA256}")
      if pos(token, t) = 0 then return "missing template binding" token
    end
    if \.TskData~hashOK(d["TEMPLATE_HASH"]) then return "template hash"
    if .TskData~hash(t) \== d["TEMPLATE_HASH"] then return "template hash mismatch"
  end
  /* Topological elimination detects missing dependencies and cycles. */
  done = .Directory~new
  do while done~items < seen~items
    progress = .false
    do id over seen~allIndexes
      if done[id] \== .nil then iterate
      ready = .true
      do dep over seen[id]["DEPENDS"]
        if seen[dep] == .nil then return "unknown dependency"
        if done[dep] == .nil then ready = .false
      end
      if ready then do
        done[id] = "yes"
        progress = .true
      end
    end
    if \progress then return "dependency cycle"
  end
  return ""

::method decide private
  expose task authority evidence ids
  use strict arg s, req, actor, now, context
  numeric digits 24
  op = req["OP"]
  ok = self~answer("OK", "")
  select
    when op == "PLAN.PROPOSE" then do
      plan = req["PLAN"]
      why = self~validatePlan(plan)
      if why \= "" then return self~answer("INVALID", why)
      if s["REVISIONS"][plan["REVISION"]] \== .nil then return self~answer("INVALID", "revision reused")
      if s["PLAN"] \== .nil then do
        if plan["PARENT_HASH"] \== s["PLAN_HASH"] then return self~answer("CONFLICT", "parent plan")
        if plan["REVISION"] == s["PLAN"]["REVISION"] then return self~answer("INVALID", "revision reused")
      end
      else if plan["PARENT_HASH"] \== "" then return self~answer("INVALID", "initial parent")
      ok["PLAN_HASH"] = .TskData~hashRecord(plan)
    end
    when op == "PLAN.SEAL" then do
      if s["DRAFT"] == .nil then return self~answer("INVALID", "no draft")
      if req["PLAN_HASH"] \== s["DRAFT_HASH"] then return self~answer("CONFLICT", "draft hash")
      if s["PLAN"] \== .nil then do
        if s["DRAFT"]["PARENT_HASH"] \== s["PLAN_HASH"] then return self~answer("CONFLICT", "parent plan")
        do st over s["STEPS"]~allItems
          if st["STATUS"] == "RUNNING" | st["STATUS"] == "AWAITING_VERIFICATION" | st["STATUS"] == "UNCERTAIN" then
            return self~answer("BLOCKED", "resolve active work before sealing")
        end
      end
      ok["PLAN_HASH"] = s["DRAFT_HASH"]
    end
    when op == "STEP.CLAIM" | op == "STEP.SUBMIT" | op == "STEP.VERIFY" | op == "STEP.RECONCILE" | op == "STEP.RENEW" | op == "STEP.EXPIRE" then do
      if s["PLAN"] == .nil then return self~answer("BLOCKED", "no sealed plan")
      if req["PLAN_HASH"] \== s["PLAN_HASH"] then return self~answer("CONFLICT", "plan hash")
      step = req["STEP"]
      if \.TskData~idOK(step) then return self~answer("INVALID", "step ID")
      st = s["STEPS"][step]
      if st == .nil then return self~answer("INVALID", "unknown step")
      d = st["DEF"]
      count = st["ATTEMPTS"]~items
      a = .nil
      if count > 0 then a = st["ATTEMPTS"][count]
      if op == "STEP.CLAIM" then do
        do dep over d["DEPENDS"]
          if s["STEPS"][dep]["STATUS"] \== "PASSED" then return self~answer("BLOCKED", "dependency" dep)
        end
        if st["STATUS"] == "RUNNING" then do
          if now < a["EXPIRES"] then return self~answer("BLOCKED", "lease active")
          if d["EFFECT"] == "EXTERNAL" then return self~answer("UNCERTAIN", "expired external lease needs reconciliation")
        end
        else if st["STATUS"] \== "PENDING" & st["STATUS"] \== "FAILED" then
          return self~answer("BLOCKED", st["STATUS"])
        total = 0
        if s["COUNTS"][step] \== .nil then total = s["COUNTS"][step]
        if total >= d["MAX_ATTEMPTS"] then return self~answer("BLOCKED", "attempt limit")
        reserve = req["RESERVE"]
        if \.TskData~natural(reserve) then return self~answer("INVALID", "reserve")
        if st["CHARGED"] + reserve > d["BUDGET"] | s["CHARGED"] + reserve > s["PLAN"]["BUDGET"] then
          return self~answer("BLOCKED", "SPEND_CAP")
        ok["ATTEMPT"] = ids~make(task || ":" || req["REQUEST_ID"], "attempt", 1)
        ok["FENCE"] = ids~make(task || ":" || req["REQUEST_ID"], "lease", 1)
        if \.TskData~idOK(ok["ATTEMPT"]) | \.TskData~idOK(ok["FENCE"]) then return self~answer("INVALID", "ID provider")
        ok["EXPIRES"] = min(now + d["LEASE_SECONDS"], now + d["MAX_SECONDS"])~string
      end
      else do
        if a == .nil then return self~answer("INVALID", "no attempt")
        if req["ATTEMPT"] \== a["ID"] | req["FENCE"] \== a["FENCE"] then return self~answer("CONFLICT", "stale fence")
        select
          when op == "STEP.RENEW" then do
            if st["STATUS"] \== "RUNNING" | actor \== a["ACTOR"] | now >= a["EXPIRES"] then
              return self~answer("DENIED", "lease owner or expiry")
            ok["EXPIRES"] = min(now + d["LEASE_SECONDS"], a["START"] + d["MAX_SECONDS"])~string
          end
          when op == "STEP.EXPIRE" then do
            if st["STATUS"] \== "RUNNING" | now < a["EXPIRES"] then return self~answer("BLOCKED", "lease active")
            if d["EFFECT"] == "EXTERNAL" then ok["STATUS"] = "UNCERTAIN"
            else ok["STATUS"] = "FAILED"
          end
          when op == "STEP.SUBMIT" then do
            if st["STATUS"] \== "RUNNING" then return self~answer("BLOCKED", "not running")
            if actor \== a["ACTOR"] | now >= a["EXPIRES"] then return self~answer("DENIED", "lease owner or expiry")
            if \.TskData~hashOK(req["BUILD"]) then return self~answer("INVALID", "build hash")
            if \evidence~artifactExists(req["BUILD"]) then return self~answer("INCONCLUSIVE", "artifact unavailable")
          end
          when op == "STEP.VERIFY" then do
            if st["STATUS"] \== "AWAITING_VERIFICATION" then return self~answer("BLOCKED", "not awaiting verification")
            if actor == a["ACTOR"] | \authority~independent(context, a["ACTOR"]) then return self~answer("DENIED", "independent verifier required")
            if actor == s["PLANNER"] | \authority~independent(context, s["PLANNER"]) then
              return self~answer("DENIED", "independent planner review required")
            checked = self~checkEvidence(req["EVIDENCE_REF"], d, s["PLAN"]["REVISION"], step, a["ID"], a["BUILD"])
            if checked["CODE"] \== "OK" then return checked
            ok["STATUS"] = checked["STATUS"]
            if ok["STATUS"] == "FAILED" & d["EFFECT"] == "EXTERNAL" then ok["STATUS"] = "UNCERTAIN"
            ok["RESULT_SHA256"] = checked["RESULT_SHA256"]
          end
          when op == "STEP.RECONCILE" then do
            if d["EFFECT"] \== "EXTERNAL" | st["STATUS"] \== "UNCERTAIN" then
              return self~answer("BLOCKED", "no uncertain external attempt")
            ref = req["EVIDENCE_REF"]
            if ref == .nil then return self~answer("INVALID", "reconciliation evidence required")
            if ref~string~strip == "" then return self~answer("INVALID", "reconciliation evidence required")
            outcome = req["OUTCOME"]
            /* Preserve the dev2 explicit safe-to-retry form. */
            if outcome == .nil then if req["SAFE_TO_RETRY"] == "YES" then outcome = "NOT_DONE"
            select
              when outcome == "NOT_DONE" then ok["STATUS"] = "FAILED"
              when outcome == "DONE" then do
                build = req["BUILD"]
                if \.TskData~hashOK(build) then return self~answer("INVALID", "build hash")
                if \evidence~artifactExists(build) then return self~answer("INCONCLUSIVE", "artifact unavailable")
                checked = self~checkEvidence(ref, d, s["PLAN"]["REVISION"], step, a["ID"], build)
                if checked["CODE"] \== "OK" then return checked
                if checked["STATUS"] \== "PASSED" then return self~answer("INCONCLUSIVE", "completion requires PASS")
                ok["STATUS"] = "PASSED"
                ok["RESULT_SHA256"] = checked["RESULT_SHA256"]
              end
              otherwise return self~answer("INVALID", "reconciliation outcome")
            end
          end
          otherwise nop
        end
      end
    end
    otherwise return self~answer("INVALID", "unknown operation")
  end
  return ok

::method checkEvidence private
  expose task evidence
  use strict arg ref, def, revision, step, attempt, build
  if ref == .nil then return self~answer("INCONCLUSIVE", "evidence unavailable")
  ev = evidence~readVerified(ref)
  if ev == .nil then return self~answer("INCONCLUSIVE", "evidence unavailable")
  form = .TskData~form(def["TEST_TEMPLATE"], task, step, revision, attempt, build)
  if ev["SCHEMA"] \== "alchemytest.testbox.result/1" | ev["TASK"] \== task | ,
     ev["STEP"] \== step | ev["REVISION"] \== revision | ,
     ev["ATTEMPT"] \== attempt | ev["BUILD_SHA256"] \== build | ,
     ev["FORM_SHA256"] \== .TskData~hash(form) then return self~answer("INCONCLUSIVE", "evidence binding mismatch")
  if \.TskData~hashOK(ev["RESULT_SHA256"]) then return self~answer("INCONCLUSIVE", "result hash")
  select
    when ev["VERDICT"] == "PASS" then status = "PASSED"
    when ev["VERDICT"] == "FAIL" then status = "FAILED"
    otherwise return self~answer("INCONCLUSIVE", ev["VERDICT"])
  end
  answer = self~answer("OK", "")
  answer["STATUS"] = status
  answer["RESULT_SHA256"] = ev["RESULT_SHA256"]
  return answer

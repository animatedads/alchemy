/* SleeperHoldMcp.cls -- Sleeper Hold v0.3: MCP broker for chat LLMs
 *
 *  Architecture: Tom Dyer (an MCP so chat LLMs can check their logic with
 *                the hold, reframe a cycle, and store, search and recall
 *                knowledge slots)
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-05
 *
 *  ShMcpBroker follows the estate's broker contract, the one the ooRexx MCP
 *  Project Service (oorexx_mcp_service_v0.2-dev9) uses for the Qualification
 *  Execution Broker: dispatch(operation, args, actorId) answers a WireUIResult
 *  (wire_ui_server_v0.17 WireUIProtocol.cls). The MCP service owns transport,
 *  HTTPS identity and the tool list; this class owns the semantics. It is
 *  injected the same way: no broker configured, no Sleeper Hold tools.
 *
 *  Tools (canonical names; operation in capitals):
 *    hold.check     SLEEPERHOLD.HOLD.CHECK     sessionId, reply; question and optional
 *                                              concepts (concepts.src text) on the first call
 *    hold.reframe   SLEEPERHOLD.HOLD.REFRAME   sessionId
 *    slot.store     SLEEPERHOLD.SLOT.STORE     kind, themeId, fields of that kind
 *    slot.search    SLEEPERHOLD.SLOT.SEARCH    text, as ('message' or 'build')
 *    slot.recall    SLEEPERHOLD.SLOT.RECALL    themeId or slot
 *
 *  Authority:
 *    - The tenant is actorId, the authenticated principal the MCP service
 *      passes in. MCP clientInfo is never used. Each tenant has its own slot
 *      store (<storeDir>/<tenant>/slots.sqlite) and session folders, so no
 *      tenant can read another's slots, facts or sessions.
 *    - Sessions are stateless on the server side: hold.check appends the
 *      reply to <storeDir>/<tenant>/sessions/<sessionId>/reply_<n>.txt and
 *      replays the folder, the same relay format sleeperhold.rex reads.
 *    - P1 holds at slot.store: a fact needs VIA TOOL, SOURCE or HUMAN and a
 *      reference; a model's own claim is testimony and is refused.
 *    - A COMMITMENT-CANDIDATE is reported, never stored by the hold: the
 *      user's acceptance is stored through slot.store kind=commitment.
 */

::requires "SleeperHoldSlots.cls"
::requires "WireUIProtocol.cls"

::class ShMcpBroker public
::constant module_version "0.3"
::constant module_lastChanged "2026-12-05"
::attribute storeDir get
::attribute pkg get

::method init
  expose storeDir pkg bridge echo
  use strict arg storeDir, pkg, bridge = "", echo = .false
  sep = .File~separator
  if storeDir~right(1) <> sep then storeDir = storeDir || sep
  if pkg~right(1) <> sep then pkg = pkg || sep
  call SysMkDir storeDir

/* The tool list, for the MCP service's buildTools: name, title,
   description, required and optional argument names.                   */
::method tools class
  out = .array~new
  out~append(.array~of("hold.check", "Check reasoning with the hold", "Send your reply to a question; the hold checks it against its ledger (regressions, relabels, re-promoted assumptions, arithmetic, registered facts, theme slots) and answers the verdict and the next challenge.", .array~of("sessionId", "reply"), .array~of("sessionId", "reply", "question", "concepts")))
  out~append(.array~of("hold.reframe", "Reframe a cycling session", "When a session escalates, return the fork packet: the question answered twice, with the disputed premise accepted and rejected, for a fresh model.", .array~of("sessionId"), .array~of("sessionId")))
  out~append(.array~of("slot.store", "Store a knowledge slot", "Store a theme, or add an alias, artefact (location and SHA-256), decision, commitment or commitment state to a theme, or register a fact with its reference and grade. Facts from a model's own reply are refused.", .array~of("kind"), .array~of("kind", "themeId", "id", "name", "status", "alias", "location", "sha256", "state", "names", "by", "datum", "text", "requires", "owner", "made", "slot", "subject", "predicate", "object", "reference", "grade", "scope", "via")))
  out~append(.array~of("slot.search", "Search knowledge slots", "Find the themes a text names, by alias, not by recency. With as=build, also report DUPLICATE (an artefact already exists) and CONTRADICTS-DECISION before you build.", .array~of("text"), .array~of("text", "as")))
  out~append(.array~of("slot.recall", "Recall a knowledge slot", "Return a theme slot in full (decisions, artefacts, open commitments, fact slots), or one fact slot.", .array~new, .array~of("themeId", "slot")))
  return out

::method operation class
  use strict arg toolName
  n = toolName~changeStr("_", ".")~lower
  select
    when n = "hold.check" then return "SLEEPERHOLD.HOLD.CHECK"
    when n = "hold.reframe" then return "SLEEPERHOLD.HOLD.REFRAME"
    when n = "slot.store" then return "SLEEPERHOLD.SLOT.STORE"
    when n = "slot.search" then return "SLEEPERHOLD.SLOT.SEARCH"
    when n = "slot.recall" then return "SLEEPERHOLD.SLOT.RECALL"
    otherwise return ""
  end

::method dispatch
  use strict arg operation, args = .nil, actorId = ""
  if args == .nil then args = .directory~new
  tenant = actorId~strip
  if \.ShMcpBroker~safeId(tenant) then return .WireUIResult~failure("UNAUTHENTICATED", "no authenticated principal, or an unusable one")
  signal on syntax name failed
  select
    when operation~upper = "SLEEPERHOLD.HOLD.CHECK" then return self~holdCheck(args, tenant)
    when operation~upper = "SLEEPERHOLD.HOLD.REFRAME" then return self~holdReframe(args, tenant)
    when operation~upper = "SLEEPERHOLD.SLOT.STORE" then return self~slotStore(args, tenant)
    when operation~upper = "SLEEPERHOLD.SLOT.SEARCH" then return self~slotSearch(args, tenant)
    when operation~upper = "SLEEPERHOLD.SLOT.RECALL" then return self~slotRecall(args, tenant)
    otherwise return .WireUIResult~failure("UNKNOWN_OPERATION", "Unknown Sleeper Hold operation:" operation)
  end
failed:
  c = condition("O")
  return .WireUIResult~failure("INTERNAL", c~message)

::method safeId class
  use strict arg id
  if id = "" | id~length > 64 then return .false
  return id~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-") = 0

::method arg class
  use strict arg args, name, default = ""
  if \args~hasIndex(name) then return default
  v = args[name]
  if v == .nil then return default
  return v

::method tenantDir private
  expose storeDir
  use strict arg tenant
  d = storeDir || tenant || .File~separator
  call SysMkDir d
  return d

::method openSlots private
  /* the tenant's slot store; seeded with the package's fact slots once */
  expose pkg bridge echo
  use strict arg tenant
  d = self~tenantDir(tenant)
  isNew = \.File~new(d || "slots.sqlite")~exists
  slots = .ShSlots~new(d || "slots.sqlite", d || "progress.log", echo, bridge)
  if isNew then slots~seed(pkg)
  return slots

/* ---- hold ------------------------------------------------------------ */

::method sessionDir private
  use strict arg tenant, sessionId
  d = self~tenantDir(tenant) || "sessions" || .File~separator
  call SysMkDir d
  d = d || sessionId || .File~separator
  call SysMkDir d
  return d

::method replay private
  /* run the hold over the session folder; answers a directory */
  expose pkg
  use strict arg tenant, folder, slots
  question = .stream~new(folder || "question.txt")~arrayIn~makeString("L", " ")
  lexicon = .ShLexicon~new~load(pkg || "concepts.src")~load(folder || "concepts.src")
  sources = .ShSources~new~load(pkg || "sources.src")
  templates = .ShTemplates~new~load(pkg || "templates.src")
  hold = .ShHold~new(question, lexicon, sources, templates)
  hold~tenant = tenant
  hold~facts = slots~guard
  hold~themes = slots~themes
  out = .directory~new
  out~QUESTION_EVENTS = .array~new
  do e over slots~themes~beforeModel(question)
    out~QUESTION_EVENTS~append(e~LINE)
  end
  n = 0
  last = .nil
  first = .nil
  do forever
    f = folder || "reply_" || n || ".txt"
    if \.File~new(f)~exists then leave
    last = hold~feed(.stream~new(f)~arrayIn)
    if last~verdict = "ESCALATE" & first == .nil then do
      first = last
      leave
    end
    n = n + 1
  end
  out~HOLD = hold
  out~LAST = last
  out~FIRST_ESCALATION = first
  return out

::method holdCheck private
  use strict arg args, tenant
  sessionId = .ShMcpBroker~arg(args, "sessionId")
  reply = .ShMcpBroker~arg(args, "reply")
  question = .ShMcpBroker~arg(args, "question")
  if \.ShMcpBroker~safeId(sessionId) then return .WireUIResult~failure("INVALID_ARGUMENT", "sessionId: 1 to 64 letters, digits, - or _")
  if reply~strip = "" then return .WireUIResult~failure("INVALID_ARGUMENT", "reply is required")
  folder = self~sessionDir(tenant, sessionId)
  if \.File~new(folder || "question.txt")~exists then do
    if question~strip = "" then return .WireUIResult~failure("INVALID_ARGUMENT", "question is required on a session's first call")
    call writeText folder || "question.txt", question
    concepts = .ShMcpBroker~arg(args, "concepts")
    if concepts~strip <> "" then call writeText folder || "concepts.src", concepts
  end
  n = 0
  do while .File~new(folder || "reply_" || n || ".txt")~exists
    n = n + 1
  end
  call writeText folder || "reply_" || n || ".txt", reply
  slots = self~openSlots(tenant)
  r = self~replay(tenant, folder, slots)
  slots~close
  v = r~LAST
  value = .directory~new
  value["sessionId"] = sessionId
  value["round"] = n
  value["verdict"] = v~verdict
  if r~FIRST_ESCALATION \== .nil then do
    value["verdict"] = "ESCALATE"
    value["escalatedAtRound"] = r~FIRST_ESCALATION~round
  end
  flags = .array~new
  do fl over v~flags
    flags~append(fl[1] || ":" fl[3])
  end
  value["flags"] = flags
  value["facts"] = r~HOLD~lastFactLine
  themes = .array~new
  do e over r~HOLD~themeEvents
    themes~append(e~LINE)
  end
  value["themes"] = themes
  value["questionThemes"] = r~QUESTION_EVENTS
  if v~challenge \== .nil & r~FIRST_ESCALATION == .nil then value["challenge"] = v~challenge~makeString("L", "0a"x)
  if r~FIRST_ESCALATION \== .nil then value["next"] = "call hold.reframe for the fork packet"
  return .WireUIResult~success(value, "CHECKED")

::method holdReframe private
  use strict arg args, tenant
  sessionId = .ShMcpBroker~arg(args, "sessionId")
  if \.ShMcpBroker~safeId(sessionId) then return .WireUIResult~failure("INVALID_ARGUMENT", "sessionId: 1 to 64 letters, digits, - or _")
  folder = self~tenantDir(tenant) || "sessions" || .File~separator || sessionId || .File~separator
  if \.File~new(folder || "question.txt")~exists then return .WireUIResult~failure("NOT_FOUND", "no session" sessionId "for this principal")
  slots = self~openSlots(tenant)
  r = self~replay(tenant, folder, slots)
  slots~close
  e = r~FIRST_ESCALATION
  if e == .nil then return .WireUIResult~failure("NOT_ESCALATED", "the session has not escalated: answer the challenge from hold.check")
  value = .directory~new
  value["sessionId"] = sessionId
  value["escalatedAtRound"] = e~round
  value["claim"] = e~forkClaim~id
  value["fork"] = e~fork~makeString("L", "0a"x)
  return .WireUIResult~success(value, "FORK")

/* ---- slots ----------------------------------------------------------- */

::method slotStore private
  use strict arg args, tenant
  kind = .ShMcpBroker~arg(args, "kind")~lower
  slots = self~openSlots(tenant)
  t = slots~themes
  themeId = .ShMcpBroker~arg(args, "themeId")
  id = .ShMcpBroker~arg(args, "id")
  answer = .nil
  select
    when kind = "fact" then do
      f = .directory~new
      map = .array~of("slot", "subject", "predicate", "object", "text", "reference", "datum", "grade", "scope", "via")
      do k over map
        f[k~upper] = .ShMcpBroker~arg(args, k)
      end
      f["PROVIDER"] = tenant        /* audit only: who stored it, never weighed */
      reason = slots~storeFact(f)
      if reason = "" then answer = .WireUIResult~success(dir2("slot", f["SLOT"], "hash", f["HASH"]), "STORED")
      else answer = .WireUIResult~failure("REFUSED", reason)
    end
    when kind = "theme" then do
      if \.ShMcpBroker~safeId(themeId) then answer = .WireUIResult~failure("INVALID_ARGUMENT", "themeId is required")
      else do
        nt = t~theme(themeId)
        if nt == .nil then nt = .ShThemeRegister~newTheme(themeId)
        if .ShMcpBroker~arg(args, "name") <> "" then nt~NAME = .ShMcpBroker~arg(args, "name")
        if .ShMcpBroker~arg(args, "status") <> "" then nt~STATUS = .ShMcpBroker~arg(args, "status")~lower
        nt~TOUCHED = date("S")~left(4) || "-" || date("S")~substr(5, 2) || "-" || date("S")~right(2)
        h = t~store(nt)
        answer = .WireUIResult~success(dir2("themeId", themeId, "hash", h), "STORED")
      end
    end
    when t~theme(themeId) == .nil then answer = .WireUIResult~failure("NOT_FOUND", "no theme" themeId "for this principal")
    when kind = "alias" then do
      a = .ShThemeRegister~aliasEntry(.ShMcpBroker~arg(args, "alias"))
      if a~ALIAS = "" then answer = .WireUIResult~failure("INVALID_ARGUMENT", "alias is required")
      else answer = .WireUIResult~success(dir2("themeId", themeId, "hash", t~add(themeId, "ALIAS", a)), "STORED")
    end
    when kind = "artefact" then do
      sha = .ShMcpBroker~arg(args, "sha256")~lower
      if sha~length <> 64 | sha~verify("0123456789abcdef") > 0 then answer = .WireUIResult~failure("INVALID_ARGUMENT", "sha256 must be 64 hex digits: an artefact is registered by its hash")
      else do
        a = .ShThemeRegister~artefactEntry(id, .ShMcpBroker~arg(args, "location"), sha, .ShMcpBroker~arg(args, "state", "local"), .ShMcpBroker~arg(args, "names"))
        answer = .WireUIResult~success(dir2("themeId", themeId, "hash", t~add(themeId, "ARTEFACT", a)), "STORED")
      end
    end
    when kind = "decision" then do
      d = .ShThemeRegister~decisionEntry(id, .ShMcpBroker~arg(args, "by"), .ShMcpBroker~arg(args, "datum"), .ShMcpBroker~arg(args, "text"), .ShMcpBroker~arg(args, "requires"))
      answer = .WireUIResult~success(dir2("themeId", themeId, "hash", t~add(themeId, "DECISION", d)), "STORED")
    end
    when kind = "commitment" then do
      c = .ShThemeRegister~commitmentEntry(id, .ShMcpBroker~arg(args, "owner"), .ShMcpBroker~arg(args, "state", "open"), .ShMcpBroker~arg(args, "made"), .ShMcpBroker~arg(args, "text"))
      answer = .WireUIResult~success(dir2("themeId", themeId, "hash", t~add(themeId, "COMMITMENT", c)), "STORED")
    end
    when kind = "commitment-state" then do
      if t~setCommitment(themeId, id, .ShMcpBroker~arg(args, "state")) then answer = .WireUIResult~success(dir2("themeId", themeId, "commitment", id), "STORED")
      else answer = .WireUIResult~failure("NOT_FOUND", "no commitment" id "in" themeId)
    end
    otherwise answer = .WireUIResult~failure("INVALID_ARGUMENT", "kind must be theme, alias, artefact, decision, commitment, commitment-state or fact")
  end
  slots~close
  return answer

::method slotSearch private
  use strict arg args, tenant
  text = .ShMcpBroker~arg(args, "text")
  as = .ShMcpBroker~arg(args, "as", "message")~lower
  if text~strip = "" then return .WireUIResult~failure("INVALID_ARGUMENT", "text is required")
  slots = self~openSlots(tenant)
  t = slots~themes
  weights = t~weigh(text)
  matches = .array~new
  do id over t~matching(text)
    m = .directory~new
    m["themeId"] = id
    m["name"] = t~theme(id)~NAME
    m["weight"] = weights[id]
    m["artefacts"] = t~theme(id)~ARTEFACTS~items
    m["openCommitments"] = t~openCommitments(id)~items
    matches~append(m)
  end
  events = .array~new
  if as = "build" then do e over t~afterModel(text)
    events~append(e~LINE)
  end
  else do e over t~beforeModel(text)
    if e~KIND = "COMMITMENT" then events~append(e~LINE)
  end
  slots~close
  value = .directory~new
  value["matches"] = matches
  value["events"] = events
  return .WireUIResult~success(value, "SEARCHED")

::method slotRecall private
  use strict arg args, tenant
  themeId = .ShMcpBroker~arg(args, "themeId")
  slot = .ShMcpBroker~arg(args, "slot")
  slots = self~openSlots(tenant)
  answer = .nil
  if themeId <> "" then do
    if slots~themes~theme(themeId) == .nil then answer = .WireUIResult~failure("NOT_FOUND", "no theme" themeId "for this principal")
    else answer = .WireUIResult~success(dir2("themeId", themeId, "slot", slots~themes~reloadLines(themeId)~makeString("L", "0a"x)), "RECALLED")
  end
  else if slot <> "" then do
    f = slots~registry~fact(slot)
    if f == .nil then answer = .WireUIResult~failure("NOT_FOUND", "no fact slot" slot "for this principal")
    else do
      v = .directory~new
      do k over .array~of("SLOT", "SUBJECT", "PREDICATE", "OBJECT", "TEXT", "REFERENCE", "DATUM", "GRADE", "SCOPE", "STATUS", "HASH")
        v[k~lower] = f[k]
      end
      v["corroborations"] = slots~registry~corroborationCount(slot)
      answer = .WireUIResult~success(v, "RECALLED")
    end
  end
  else answer = .WireUIResult~failure("INVALID_ARGUMENT", "themeId or slot is required")
  slots~close
  return answer

::routine writeText
  use strict arg file, text
  s = .stream~new(file)
  s~open("write replace")
  s~charOut(text)
  if text~right(1) <> "0a"x then s~charOut("0a"x)
  s~close

::routine dir2
  use strict arg k1, v1, k2, v2
  d = .directory~new
  d[k1] = v1
  d[k2] = v2
  return d

/* SleeperHoldOpinion.cls -- second opinion: a hold-gated, user-confirmed,
 *                           billed call to another provider's model
 *
 *  Architecture: Tom Dyer (second opinion is a Sleeper Hold gated query: a
 *                worked-over example, sent for the user, marked and confirmed
 *                as billed, carrying only the knowledge needed to short-cut
 *                a repeating cycle; BYOK)
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-05
 *
 *  ShServiceBroker extends the v0.3 MCP broker (ShMcpBroker) with three tools:
 *
 *    opinion.prepare  sessionId, ask, [provider], [model], [callerFamily], [maxOutputTokens], [confirmBy: client]
 *       The gate: the hold must have found the session stuck (ESCALATE or
 *       BUDGET). "I am lost" from the model is not enough; the ledger has to
 *       agree. The hold then builds the packet itself: question, the
 *       clarification asked, the disputed premise, the ledger claims by id
 *       with status, the fact slots in play with references, the open flags,
 *       and a fixed reply specification. No transcript. It answers a quote:
 *       packet, SHA-256, provider, model, estimated cost, PENDING_CONFIRMATION.
 *    opinion.send     quoteId
 *       Only after the user confirmed the quote through the user channel
 *       (MCP elicitation or the confirmation page: confirm(), never a tool),
 *       within 15 minutes, and only if the session still gives the same
 *       packet. The key comes out of the vault into one request header and
 *       nowhere else. The reply is stored in the session as opinion_<n>.txt,
 *       marked SECOND OPINION: it is testimony (P1). References it cites are
 *       returned as candidates to verify, never registered.
 *    opinion.status   quoteId
 *       The quote and its billing record.
 *
 *  Prices and endpoints come from providers.src, each with its source and
 *  date. Cost = (input - cached) x input rate + cached x cached rate
 *  + output x output rate, at the peak or off-peak rate for the moment the
 *  call is made; the estimate uses the dearer rate and the full output cap.
 */

::requires "CornermanFault.cls"
::requires "SleeperHoldMcp.cls"
::requires "SleeperHoldVault.cls"
::requires "json.cls"

/* ------------------------------------------------------------------ */
::class ShClock public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-08"
/* now() in UTC; tests fix the time */
::attribute fixed
::method init
  self~fixed = .nil
::method now
  if self~fixed \== .nil then return self~fixed
  return .DateTime~new~toTimeZone(0)
::method micros class
  use strict arg dt
  return dt~fullDate
::method iso class
  use strict arg dt
  return dt~isoDate~left(19) || "Z"

/* ------------------------------------------------------------------ */
::class ShJsonPath public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-08"
/* get(object, "a.b[k=v].c[0] | x.y"): the first alternative that resolves */
::method get class
  use strict arg obj, paths
  do alt over paths~makeArray("|")
    v = .ShJsonPath~walk(obj, alt~strip)
    if v \== .nil then return v
  end
  return .nil

::method walk class
  use strict arg obj, path
  cur = obj
  do seg over path~makeArray(".")
    if cur == .nil then return .nil
    parse var seg name "[" sel "]"
    if name <> "" then do
      if \cur~isA(.MapCollection) then return .nil
      if \cur~hasIndex(name) then return .nil
      cur = cur[name]
    end
    if sel <> "" then do
      if \cur~isA(.Array) then return .nil
      if datatype(sel, "W") then do
        if sel + 1 > cur~items then return .nil
        cur = cur[sel + 1]
      end
      else do
        parse var sel k "=" want
        found = .nil
        do item over cur
          if item~isA(.MapCollection) then if item~hasIndex(k) then if item[k] = want then do
            found = item
            leave
          end
        end
        cur = found
      end
    end
  end
  return cur

/* ------------------------------------------------------------------ */
::class ShProviders public
::constant module_version "0.1-dev41"
::constant module_lastChanged "2026-12-25"
::attribute order get

::method init
  expose providers order
  providers = .table~new
  order = .array~new

::method load
  expose providers order
  use strict arg file
  p = .nil
  lines = .stream~new(file)~arrayIn
  lines~append("")
  do line over lines
    if line~strip = "" | line~strip~left(1) = "#" then do
      if p \== .nil then do
        providers[p~ID] = p
        order~append(p~ID)
      end
      p = .nil
      iterate
    end
    parse var line key ":" val
    key = key~strip~upper
    val = val~strip
    if key = "PROVIDER" then do
      p = .directory~new
      p~ID = val~lower
      p~HEADERS = .array~new
      p~MODELS = .table~new
      p~PEAK = ""
      p~OUTLIMIT = 2000
      p~STOP = ""
      p~PAYS = "key"
      iterate
    end
    if p == .nil then iterate
    select
      when key = "MODEL" then do
        parse var val id "|" rin "|" rcached "|" rout
        m = .directory~new
        m~IN = rin~strip
        m~CACHED = rcached~strip
        m~OUT = rout~strip
        p~MODELS[id~strip] = m
      end
      when key = "HEADER" then p~HEADERS~append(val)
      when key = "AUTH" then p~AUTH = val
      otherwise p[key] = val
    end
  end
  return self

::method provider
  expose providers
  use strict arg id
  return providers[id~lower]

::method isPeak
  /* "Mon-Fri 01:00-04:00 06:00-10:00 UTC" */
  use strict arg p, dt
  if p~PEAK = "" then return .false
  days = p~PEAK~word(1)
  parse var days d1 "-" d2
  names = "Mon Tue Wed Thu Fri Sat Sun"
  day = dt~dayName~left(3)
  if wordpos(day, names) < wordpos(d1, names) | wordpos(day, names) > wordpos(d2, names) then return .false
  mins = dt~hours * 60 + dt~minutes
  do i = 2 to p~PEAK~words
    w = p~PEAK~word(i)
    if w~pos("-") = 0 then iterate
    parse var w h1 ":" m1 "-" h2 ":" m2
    if mins >= h1 * 60 + m1 & mins < h2 * 60 + m2 then return .true
  end
  return .false

::method rate
  /* one rate: "a/b" is off-peak/peak */
  use strict arg value, peak
  if value~pos("/") = 0 then return value
  parse var value offPeak "/" onPeak
  if peak then return onPeak
  return offPeak

::method cost
  use strict arg providerId, model, tokensIn, tokensCached, tokensOut, dt
  numeric digits 20
  p = self~provider(providerId)
  m = p~MODELS[model]
  peak = self~isPeak(p, dt)
  cost = ((tokensIn - tokensCached) * self~rate(m~IN, peak) + tokensCached * self~rate(m~CACHED, peak) + tokensOut * self~rate(m~OUT, peak)) / 1000000
  return cost + 0

::method estimate
  /* the dearer rate, no cache, the full output cap */
  use strict arg providerId, model, tokensIn, maxOut
  numeric digits 20
  p = self~provider(providerId)
  m = p~MODELS[model]
  return ((tokensIn * self~rate(m~IN, .true) + maxOut * self~rate(m~OUT, .true)) / 1000000) + 0

/* ------------------------------------------------------------------ */
::class ShRecordedTransport public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-08"
/* Recorded provider responses, for tests: this workspace cannot reach the
   providers. queue() the next response; post() records what was sent.   */
::attribute last get
::method init
  expose queue last
  queue = .queue~new
  last = .nil
::method queue
  expose queue
  use strict arg body, status = 200
  d = .directory~new
  d~BODY = body
  d~STATUS = status
  queue~queue(d)
::method post
  expose queue last
  use strict arg url, headers, body
  last = .directory~new
  last~URL = url
  last~HEADERS = headers
  last~BODY = body
  if queue~items = 0 then do
    none = .directory~new
    none~OK = .false
    none~STATUS = 0
    none~BODY = ""
    none~ERROR = "no recorded response"
    return none
  end
  r = queue~pull
  out = .directory~new
  out~OK = r~STATUS = 200
  out~STATUS = r~STATUS
  out~BODY = r~BODY
  out~ERROR = ""
  return out

/* ------------------------------------------------------------------ */
::class ShServiceBroker public subclass ShMcpBroker
::constant module_version "0.1-dev44"
::constant module_lastChanged "2026-12-28"
::constant QUOTE_SECONDS 900
::attribute vault get
::attribute providers get
::attribute placement          /* dev38: may(provider) for the account of this call, or .nil */
::attribute linked             /* dev41: a CmLinkedAccounts, or .nil: no customer's own account pays here */
::attribute allowance          /* dev33: a CmAllowance, or .nil when nothing is counted */
::attribute transport
::attribute clock get

::method init
  expose vault providers clock
  use strict arg storeDir, pkg, servicePkg, vault, transport, clock = (.ShClock~new), bridge = ""
  self~init:super(storeDir, pkg, bridge)
  sep = .File~separator
  if servicePkg~right(1) <> sep then servicePkg = servicePkg || sep
  providers = .ShProviders~new~load(servicePkg || "providers.src")
  self~transport = transport
  self~placement = .nil
  self~linked = .nil

::method tools class
  out = self~tools:super
  out~append(.array~of("opinion.prepare", "Prepare a second opinion", "When the hold has found this session stuck, build a second-opinion packet for another provider's model and quote its cost. Nothing is sent or billed until the user confirms.", .array~of("sessionId", "ask"), .array~of("sessionId", "ask", "provider", "model", "callerFamily", "maxOutputTokens", "confirmBy")))
  out~append(.array~of("opinion.send", "Send a confirmed second opinion", "Send a quote the user has confirmed. The reply comes back as testimony, with its references as candidates to verify.", .array~of("quoteId"), .array~of("quoteId")))
  out~append(.array~of("opinion.status", "Second opinion status", "The quote and its billing record.", .array~of("quoteId"), .array~of("quoteId")))
  return out

::method operation class
  use strict arg toolName
  n = toolName~changeStr("_", ".")~lower
  select
    when n = "opinion.prepare" then return "SLEEPERHOLD.OPINION.PREPARE"
    when n = "opinion.send" then return "SLEEPERHOLD.OPINION.SEND"
    when n = "opinion.status" then return "SLEEPERHOLD.OPINION.STATUS"
    otherwise return self~operation:super(toolName)
  end

::method dispatch
  use strict arg operation, args = .nil, actorId = ""
  if operation~upper~left(20) <> "SLEEPERHOLD.OPINION." then return self~dispatch:super(operation, args, actorId)
  if args == .nil then args = .directory~new
  tenant = actorId~strip
  if \.ShMcpBroker~safeId(tenant) then return .WireUIResult~failure("UNAUTHENTICATED", "no authenticated principal, or an unusable one")
  signal on syntax name failed
  select
    when operation~upper = "SLEEPERHOLD.OPINION.PREPARE" then return self~opinionPrepare(args, tenant)
    when operation~upper = "SLEEPERHOLD.OPINION.SEND" then return self~opinionSend(args, tenant)
    when operation~upper = "SLEEPERHOLD.OPINION.STATUS" then return self~opinionStatus(args, tenant)
    otherwise return .WireUIResult~failure("UNKNOWN_OPERATION", "Unknown Sleeper Hold operation:" operation)
  end
failed:
  c = condition("O")
  return .WireUIResult~failure("INTERNAL", .CmFault~of(c)~string)

/* ---- quote store: one SQLite file per tenant -------------------- */

::method quotes private
  use strict arg tenant
  s = .RexxSqlSqliteSession~open(self~tenantDir(tenant) || "service.sqlite")
  r = s~execute("CREATE TABLE IF NOT EXISTS quote (id TEXT PRIMARY KEY, session TEXT, provider TEXT, model TEXT, ask TEXT, caller_family TEXT, max_out TEXT, packet TEXT, packet_sha TEXT, estimate TEXT, status TEXT, created_us TEXT, created TEXT, confirmed_by TEXT, confirmed_at TEXT, sent_at TEXT, tokens_in TEXT, tokens_cached TEXT, tokens_out TEXT, cost TEXT, reply_sha TEXT, reply_file TEXT, dispatched_at TEXT, request_sha TEXT)")
  if r~status = "ERROR" then raise syntax 88.900 array("quote DDL failed:" r~message)
  /* dev22 (AS11): a table made by an earlier version gains the two columns; a duplicate column is the only error accepted */
  do col over .array~of("dispatched_at", "request_sha", "outcome", "paid_by")
    r = s~execute("ALTER TABLE quote ADD COLUMN" col "TEXT")
    if r~status = "ERROR" then if r~message~lower~pos("duplicate column") = 0 then raise syntax 88.900 array("quote DDL failed:" r~message)
  end
  /* dev36: the questions of plugins, and the person's caps for them.  No prompt and no reply (QA16). */
  do ddl over .array~of("CREATE TABLE IF NOT EXISTS question (id TEXT PRIMARY KEY, plugin TEXT, tool TEXT, name TEXT, provider TEXT, model TEXT, estimate TEXT, status TEXT, at TEXT, request_sha TEXT, cost TEXT, tokens_in TEXT, tokens_out TEXT)", -
      "CREATE TABLE IF NOT EXISTS question_cap (plugin TEXT PRIMARY KEY, one TEXT, day TEXT)")
    r = s~execute(ddl)
    if r~status = "ERROR" then raise syntax 88.900 array("question DDL failed:" r~message)
  end
  return s

/* ---- dev36: what the question desk (CornermanAsk.cls) uses ---- */
::method store
  use strict arg tenant
  return self~quotes(tenant)
::method bound
  use strict arg s, sql, values = (.array~new)
  return self~q(s, sql, values)
::method providerFor
  use strict arg tenant, wanted
  return self~chooseProvider(tenant, wanted, "")
::method spentOn
  use strict arg tenant, provider
  return self~spentToday(tenant, provider)

::method questionsCost
  /* today's questions of one plugin or one provider: the real cost, or the estimate where it is not known (QA04) */
  use strict arg tenant, column, value
  numeric digits 20
  if wordpos(column, "plugin provider") = 0 then raise syntax 93.900 array("questionsCost: plugin or provider")
  day = .ShClock~iso(self~clock~now)~left(10)
  s = self~quotes(tenant)
  r = self~q(s, "SELECT status, estimate, cost FROM question WHERE" column "= ? AND substr(at, 1, 10) = ?", .array~of(value, day))
  s~close
  total = 0
  do row over r~rows
    select
      when row["COST"] \== .nil & row["COST"] \== "" then total = total + row["COST"]
      when wordpos(row["STATUS"], "NOT_SENT FAILED") > 0 then nop
      otherwise total = total + row["ESTIMATE"]
    end
  end
  return total

::method callFor
  /* the headers, with the customer's key, and the body of one call; .nil without a sound key */
  use strict arg tenant, provider, model, system, text, maxOut
  p = self~providers~provider(provider)
  headers = self~headersFor(tenant, provider)
  if headers == .nil then return .nil
  d = .directory~new
  d["headers"] = headers
  d["body"] = self~requestBody(p, model, text, maxOut, system)
  return d

/* ---- dev41: who pays (LB10-LB13) ---- */
::method payer
  /* KEY, or LINKED while a link is there, also one that has ended */
  use strict arg tenant, provider
  row = self~vault~linkRow(tenant, provider)
  if row == .nil then return "KEY"
  if row~STATE == "NONE" then return "KEY"
  return "LINKED"

::method payerProblem
  /* .nil, or an array: the code and the sentence of a refusal.  The key is never used in place of a link */
  use strict arg tenant, provider
  if self~payer(tenant, provider) == "KEY" then return .nil
  if self~linked == .nil | self~opinionMode \== "LIVE" then return .array~of("LINK_OFF", "the user's" provider "account is linked, and this node cannot bill it now; the stored key is not used instead. The user can remove the link on the account page")
  if self~linked~stateOf(tenant, provider) == "ENDED" then return .array~of("LINK_ENDED", self~class~linkWords("LINK_ENDED"))
  return .nil

::method linkWords class
  /* LB18: what the person can do; "" for another word */
  use strict arg word
  select
    when word == "LINK_LIMIT" then return "Anthropic refused it: the monthly limit for Cornerman or for the user's organization is reached, or there is no credit left. An Admin or Billing member of that organization can change this in the Claude Console."
    when word == "LINK_BILLING" then return "Anthropic cannot bill the user's organization now. It needs prepaid credit or invoiced billing on the Claude Platform; a Claude subscription does not count."
    when word == "LINK_ENDED" then return "The link to the user's account has ended. The user can link it again, or remove the link, on the account page. The stored key is not used instead."
    when word == "LINK_NEW" then return "The link is only seconds old and Anthropic does not know it yet. Prepare a new quote in a minute."
    when word == "LINK_OURS" then return "Cornerman's own organization has reached its limit at Anthropic. The user can do nothing about it; the operator can."
    when word == "LINK_TOKEN" then return "Anthropic did not accept the access token. Prepare a new quote; Cornerman renews the token first."
    when word == "LINK_RENEWAL" then return "The access to the user's account could not be renewed just now. Nothing was sent and nothing was billed. Prepare a new quote in a minute."
    otherwise return ""
  end

::method paidWords class
  use strict arg payer
  if payer == "LINKED" then return "linked account"
  return "key"

::method headersFor private
  use strict arg tenant, provider
  p = self~providers~provider(provider)
  headers = .directory~new
  if self~payer(tenant, provider) == "KEY" then do      /* dev41 (LB10): else the egress puts the customer's token in */
    key = self~vault~reveal(tenant, provider)
    if key == .nil then return .nil
    parse value p~AUTH with hname ":" hprefix
    headers[hname~strip~lower] = (hprefix~strip key)~strip
  end
  headers["content-type"] = "application/json"
  do h over p~HEADERS
    parse var h hn ":" hv
    headers[hn~strip~lower] = hv~strip
  end
  return headers

::method answerOf
  /* the provider's answer, read and priced: directory text in cached out cost ending */
  use strict arg provider, model, body, now
  p = self~providers~provider(provider)
  doc = .json~fromJSON(body)
  text = .ShJsonPath~get(doc, p~TEXT)
  if text == .nil then text = ""
  d = .directory~new
  d["text"] = "" || text      /* dev9: json.cls answers a JsonString, which the doors' projection refuses */
  do pair over .array~of(.array~of("in", p~USAGE_IN), .array~of("out", p~USAGE_OUT), .array~of("cached", p~USAGE_CACHED))
    n = .ShJsonPath~get(doc, pair[2])
    if n == .nil then n = 0
    d[pair[1]] = n
  end
  d["cost"] = self~providers~cost(provider, model, d["in"], d["cached"], d["out"], now)
  d["ending"] = self~endingOf(p, doc)
  return d

::method q private
  use strict arg s, sql, values = (.array~new)
  binds = .array~new
  do v over values
    binds~append(.array~of("TEXT", v))
  end
  r = s~executeBound(sql, binds)
  if r~status = "ERROR" then raise syntax 88.900 array("quote store:" r~message)
  return r

::method quoteProvider
  /* dev9 (DZ09): the provider a quote would be sent to, for the doors'
     zone adapter; "" when there is no such quote                        */
  use strict arg tenant, quoteId
  row = self~quote(tenant, quoteId)
  if row == .nil then return ""
  return row["PROVIDER"]

::method quote private
  use strict arg tenant, quoteId
  s = self~quotes(tenant)
  r = self~q(s, "SELECT * FROM quote WHERE id = ?", .array~of(quoteId))
  row = .nil
  if r~rowCount > 0 then row = r~rows[1]
  s~close
  return row

::method spentToday private
  use strict arg tenant, provider
  numeric digits 20
  day = .ShClock~iso(self~clock~now)~left(10)
  s = self~quotes(tenant)
  r = self~q(s, "SELECT cost, sent_at FROM quote WHERE provider = ? AND status = 'SENT'", .array~of(provider))
  total = 0
  do row over r~rows
    if row["SENT_AT"]~left(10) = day then total = total + row["COST"]
  end
  /* dev30 (OU12): a call that runs, or that may have been billed, counts at its estimate */
  r = self~q(s, "SELECT estimate, dispatched_at FROM quote WHERE provider = ? AND status IN ('DISPATCHED', 'UNCERTAIN')", .array~of(provider))
  do row over r~rows
    if row["DISPATCHED_AT"]~left(10) = day then total = total + row["ESTIMATE"]
  end
  s~close
  return total + self~questionsCost(tenant, "provider", provider)      /* dev36 (QA03): questions count here too */

/* ---- the packet: the worked-over example ------------------------ */

::constant SYSTEM "You are giving a second opinion to another model that is stuck on a problem. Work only from the packet below and your own knowledge, say plainly when you cannot tell, and reply in exactly the format the packet gives."

::method sessionFolder private
  use strict arg tenant, sessionId
  return self~tenantDir(tenant) || "sessions" || .File~separator || sessionId || .File~separator

::method buildPacket private
  /* answers a directory: TEXT (the packet), STUCK (.true/.false), VERDICT.
     dev20: asOf is the quote's own time (whole seconds, UTC), so the packet
     rebuilt at send is the packet quoted (OF05); the hooks below answer
     nothing here, so this class's packet is dev19's byte for byte (OF07). */
  use strict arg tenant, sessionId, ask, asOf = .nil
  if asOf == .nil then asOf = .ShServiceBroker~wholeSecond(self~clock~now)
  folder = self~sessionFolder(tenant, sessionId)
  slots = self~openSlots(tenant)
  r = self~replay(tenant, folder, slots)
  hold = r~HOLD
  out = .directory~new
  out~VERDICT = "NONE"
  if r~LAST \== .nil then out~VERDICT = r~LAST~verdict
  e = r~FIRST_ESCALATION
  out~STUCK = e \== .nil | out~VERDICT = "BUDGET"
  if e \== .nil then out~VERDICT = "ESCALATE"
  n = 0
  do while .File~new(folder || "reply_" || n || ".txt")~exists
    n = n + 1
  end
  question = .stream~new(folder || "question.txt")~arrayIn~makeString("L", " ")
  lines = .array~new
  lines~append("SECOND OPINION REQUEST, prepared by Sleeper Hold from a session the hold found stuck.")
  lines~append("Question:" question)
  checked = .array~of(question)
  lines~append("Clarification asked:" ask)
  lines~append("Rounds answered so far:" n)
  if e \== .nil then do
    premise = ""
    do l over e~fork
      if l~left(8) = "Premise:" then premise = l~substr(9)~strip
    end
    lines~append("Disputed premise ([" || e~forkClaim~id || "], the hold escalated at round" e~round || "):" premise)
  end
  lines~append("Ledger after round" hold~round "(claim id, status, claim):")
  do c over hold~claims
    if c~lastRound < hold~round - 1 & c~status \= "VERIFIED" then iterate
    lines~append("[" || c~id || "]" c~status || ":" c~text)
    if c~status \= "WITHDRAWN" then checked~append(c~text)
  end
  slotsUsed = hold~factInjections~allIndexes~sort
  if slotsUsed~items > 0 then do
    lines~append("Registered facts in play (slot, node, reference, datum, grade):")
    do slot over slotsUsed
      f = slots~registry~fact(slot)
      if f == .nil then iterate
      lines~append(slot || ":" f["SUBJECT"] f["PREDICATE"] f["OBJECT"] "| reference" f["REFERENCE"] "| datum" f["DATUM"] "| grade" f["GRADE"])
    end
  end
  if r~LAST \== .nil then if r~LAST~flags~items > 0 then do
    lines~append("Open flags at the last round:")
    do fl over r~LAST~flags
      lines~append(fl[1] || ":" fl[3])
    end
  end
  do l over self~packetNotes(folder, asOf, slots~registry~facts, checked~makeString("L", "0a"x))
    lines~append(l)
  end
  lines~append("Reply format:")
  lines~append("1. One line per ledger claim id: [Cn] AGREE, DISAGREE or CANNOT TELL, then one sentence why.")
  lines~append("2. PREMISE: whether the disputed premise holds, and why.")
  lines~append("3. ANSWER: your answer to the clarification asked.")
  lines~append("4. NEW: anything the ledger misses.")
  lines~append("5. REFERENCES: the URLs you rely on, one per line.")
  lines~append("6. LIKELIHOOD: your estimate on the UK PHIA yardstick (Remote chance, Highly unlikely, Unlikely, Realistic possibility, Likely or probable, Highly likely, Almost certain).")
  do l over self~packetReplyRules
    lines~append(l)
  end
  slots~close
  out~TEXT = lines~makeString("L", "0a"x)
  return out

/* dev20 hooks: a subclass adds lines to the packet and notes to a sent
   reply (Cornerman: Sleeper Hold check B14).  Here they add nothing.  */
::method packetNotes
  use strict arg folder, asOf, facts, text
  return .array~new

::method packetReplyRules
  return .array~new

::method replyNotes
  use strict arg text, tenant, now
  return .nil

/* dev22: how opinion.send works (SYNC by default; ASYNC for a resident service), and where identifiers come from */
::method opinionMode
  expose opinionMode
  if symbol("opinionMode") \== "VAR" then return "SYNC"
  return opinionMode

::method confirmAt
  /* dev31 (KP12): the address of the node's own opinions page, or "" */
  expose confirmAt
  if symbol("confirmAt") \== "VAR" then return ""
  return confirmAt
::method "confirmAt="
  expose confirmAt
  use strict arg confirmAt

/* dev31 (KP06, KP08): this tenant's quotes for the person's own page: those that wait, and the last 10 others */
::method quotesFor
  use strict arg tenant
  numeric digits 20
  waiting = .array~new
  past = .array~new
  now = .ShClock~micros(self~clock~now)
  s = self~quotes(tenant)
  r = self~q(s, "SELECT id, provider, model, ask, estimate, status, created_us, created, cost, packet, paid_by FROM quote ORDER BY created_us DESC, rowid DESC", .array~new)
  s~close
  do row over r~rows
    fresh = (now - row["CREATED_US"]) / 1000000 <= self~QUOTE_SECONDS
    d = .directory~new
    d["quoteId"] = row["ID"]
    d["provider"] = row["PROVIDER"]
    d["model"] = row["MODEL"]
    d["created"] = row["CREATED"]
    if row["STATUS"] = "PENDING_CONFIRMATION" & fresh then do
      d["ask"] = row["ASK"]
      d["estimatedCostUsd"] = row["ESTIMATE"]
      d["packet"] = row["PACKET"]
      d["paidBy"] = self~class~paidWords(row["PAID_BY"])
      waiting~append(d)
    end
    else if past~items < 10 then do
      d["status"] = row["STATUS"]
      if row["STATUS"] = "PENDING_CONFIRMATION" | (row["STATUS"] = "CONFIRMED" & \fresh) then d["status"] = "EXPIRED"
      d["costUsd"] = ""
      if row["COST"] \== .nil then d["costUsd"] = row["COST"]
      past~append(d)
    end
  end
  v = .directory~new
  v["waiting"] = waiting
  v["past"] = past
  return v

::method egress
  /* dev30: what makes the calls in LIVE mode (a CmEgress), or .nil */
  expose egress
  if symbol("egress") \== "VAR" then return .nil
  return egress

::method "egress="
  expose egress
  use strict arg egress

::method "opinionMode="
  expose opinionMode
  use strict arg mode
  if wordpos(mode~upper, "SYNC ASYNC LIVE OFF") = 0 then raise syntax 93.900 array("opinionMode is SYNC, ASYNC, LIVE or OFF, not" mode)
  opinionMode = mode~upper

::method "idSource="
  expose idSource
  use strict arg idSource

::method newId
  /* hexLen hex digits: crypto random, or from the request when a resident service set an ID source (AS10) */
  expose idSource
  use strict arg purpose, hexLen
  if symbol("idSource") == "VAR" then if idSource \== .nil then return idSource~next(purpose, hexLen)
  return .ShKeyVault~randomHex(hexLen / 2)

::method wholeSecond class
  /* a DateTime cut to the whole second, as the quote's created column holds it */
  use strict arg dt
  return .DateTime~fromIsoDate(dt~isoDate~left(19) || ".000000")

::method chooseProvider private
  use strict arg tenant, wanted, callerFamily
  registered = .set~new
  do p over self~vault~providers(tenant)
    registered~put(p~PROVIDER)
  end
  if wanted <> "" then do
    if \registered~hasIndex(wanted~lower) then return ""
    return wanted~lower
  end
  do id over self~providers~order
    if registered~hasIndex(id) then if self~providers~provider(id)~FAMILY <> callerFamily~lower then return id
  end
  do id over self~providers~order
    if registered~hasIndex(id) then return id
  end
  return ""

/* ---- tools ------------------------------------------------------ */

::method opinionPrepare private
  use strict arg args, tenant
  numeric digits 20
  if self~opinionMode == "OFF" then return .WireUIResult~failure("OUTSIDE_OFF", "this node makes no calls to other providers; second opinions are not available here")
  sessionId = .ShMcpBroker~arg(args, "sessionId")
  ask = .ShMcpBroker~arg(args, "ask")
  if \.ShMcpBroker~safeId(sessionId) then return .WireUIResult~failure("INVALID_ARGUMENT", "sessionId: 1 to 64 letters, digits, - or _")
  if ask~strip = "" then return .WireUIResult~failure("INVALID_ARGUMENT", "ask: the one clarification you want answered")
  if \.File~new(self~sessionFolder(tenant, sessionId) || "question.txt")~exists then return .WireUIResult~failure("NOT_FOUND", "no session" sessionId "for this principal")
  maxOut = .ShMcpBroker~arg(args, "maxOutputTokens", "")
  if maxOut \== "" then if \datatype(maxOut, "W") | maxOut < 1 then return .WireUIResult~failure("INVALID_ARGUMENT", "maxOutputTokens must be a whole number")
  confirmBy = .ShMcpBroker~arg(args, "confirmBy")      /* dev39 (CF01, CF02) */
  if confirmBy \== "" & confirmBy \== "client" then return .WireUIResult~failure("INVALID_ARGUMENT", "confirmBy is client, or left out")
  now = .ShServiceBroker~wholeSecond(self~clock~now)
  pk = self~buildPacket(tenant, sessionId, ask, now)
  if \pk~STUCK then return .WireUIResult~failure("GATE_NOT_MET", "verdict" pk~VERDICT || ": the hold has not found this session stuck. Answer its challenge with hold.check; a second opinion opens when the hold escalates.")
  provider = self~chooseProvider(tenant, .ShMcpBroker~arg(args, "provider"), .ShMcpBroker~arg(args, "callerFamily"))
  if provider = "" then return .WireUIResult~failure("NO_KEY", "no API key registered for that provider: the user adds keys on the account page")
  if self~placement \== .nil then if \self~placement~may(provider) then return .WireUIResult~failure("ZONE_DENIED", "the operator's zone book does not let this account's data go to" provider "from here; nothing was quoted")
  why = self~payerProblem(tenant, provider)
  if why \== .nil then return .WireUIResult~failure(why[1], why[2])
  payer = self~payer(tenant, provider)
  p = self~providers~provider(provider)
  if maxOut == "" then maxOut = p~OUTLIMIT   /* dev32 (VR05): it covers the model's thinking too */
  why = self~allowanceRoom(tenant)
  if why \== .nil then return why
  model = .ShMcpBroker~arg(args, "model", p~DEFAULT)
  if \p~MODELS~hasIndex(model) then return .WireUIResult~failure("INVALID_ARGUMENT", "model" model "is not priced for" provider)
  tokensIn = (length(self~SYSTEM) + length(pk~TEXT) + 3) % 4
  estimate = self~providers~estimate(provider, model, tokensIn, maxOut)
  caps = self~vault~caps(tenant, provider)
  if estimate > caps~PER_CALL_CAP then return .WireUIResult~failure("OVER_CAP", "estimated" estimate "USD is over the per-call cap of" caps~PER_CALL_CAP "USD for" provider)
  if self~spentToday(tenant, provider) + estimate > caps~DAILY_CAP then return .WireUIResult~failure("OVER_CAP", "estimated" estimate "USD would pass today's cap of" caps~DAILY_CAP "USD for" provider)
  sha = .SHA256~new(pk~TEXT)~digest~lower
  quoteId = "Q" || self~newId("quote", 16)
  s = self~quotes(tenant)
  self~q(s, "INSERT INTO quote (id, session, provider, model, ask, caller_family, max_out, packet, packet_sha, estimate, status, created_us, created, paid_by) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?)", -
    .array~of(quoteId, sessionId, provider, model, ask, .ShMcpBroker~arg(args, "callerFamily"), maxOut, pk~TEXT, sha, estimate, "PENDING_CONFIRMATION", .ShClock~micros(now), .ShClock~iso(now), payer))
  s~close
  v = .directory~new
  v["quoteId"] = quoteId
  v["status"] = "PENDING_CONFIRMATION"
  v["provider"] = provider
  v["model"] = model
  v["packetSha256"] = sha
  v["estimatedCostUsd"] = estimate
  v["paidBy"] = self~class~paidWords(payer)
  v["maxOutputTokens"] = maxOut
  v["expiresInSeconds"] = self~QUOTE_SECONDS
  if self~counts then v["wlu"] = self~allowance~priceOf(self~class~SENT_FACTS)
  v["packet"] = pk~TEXT
  v["confirmation"] = "The user confirms this billed call in their client or on the confirmation page. A model cannot confirm it."
  if confirmBy == "client" then v["confirmation"] = "The client asks the person to confirm this billed call. A model cannot confirm it."
  else if self~confirmAt \== "" then do
    v["confirmAt"] = self~confirmAt
    v["confirmation"] = "Give the user this address to confirm the billed call:" self~confirmAt || ". A model cannot confirm it. After the user says it is confirmed, call opinion.send."
  end
  return .WireUIResult~success(v, "QUOTED")

/* The user channel: MCP elicitation answer or the confirmation page,
   both on the user's authenticated session. Not an MCP tool.          */
::method confirm
  use strict arg quoteId, tenant, who
  if \.ShMcpBroker~safeId(tenant) then return .WireUIResult~failure("UNAUTHENTICATED", "no authenticated user")
  row = self~quote(tenant, quoteId)
  if row == .nil then return .WireUIResult~failure("NOT_FOUND", "no quote" quoteId "for this user")
  if row["STATUS"] <> "PENDING_CONFIRMATION" then return .WireUIResult~failure("NOT_PENDING", "quote" quoteId "is" row["STATUS"])
  now = .ShClock~iso(self~clock~now)
  s = self~quotes(tenant)
  self~q(s, "UPDATE quote SET status = 'CONFIRMED', confirmed_by = ?, confirmed_at = ? WHERE id = ?", .array~of(who, now, quoteId))
  s~close
  return .WireUIResult~success(dir2("quoteId", quoteId, "status", "CONFIRMED"), "CONFIRMED")

/* ---- dev33 (AL03-AL08): our side of a second opinion uses a small WLU ---- */
::method SENT_FACTS class
  return .array~of(.array~of("OPINION.SENT", 1))

::method counts private
  expose allowance
  if \var("ALLOWANCE") then return .false
  return allowance \== .nil

::method allowanceRoom private
  /* .nil when the work may go on, else the refusal */
  if \self~counts then return .nil
  if \self~allowance~sound then return .WireUIResult~failure("ALLOWANCE_UNAVAILABLE", "this node's usage book is not sound, so work that is counted is not done; the operator must repair it")
  why = self~allowance~room(arg(1), self~class~SENT_FACTS)
  if why \== "" then return .WireUIResult~failure("ALLOWANCE_USED", why)
  return .nil

::method opinionSend private
  /* AL06, AL07: a send that was refused leaves no hold of its own */
  use strict arg args, tenant
  if \self~counts then return self~sendQuote(args, tenant)
  if \self~allowance~sound then return self~allowanceRoom(tenant)
  id = "opinion:" || .ShMcpBroker~arg(args, "quoteId")
  before = self~allowance~held(tenant, id)
  signal on syntax name broken
  r = self~sendQuote(args, tenant)
  if \r~ok then if \before then self~allowance~release(tenant, id)
  return r
broken:
  /* DISPATCHED on disk may mean that it left: closeQuote ends that hold */
  row = self~quote(tenant, .ShMcpBroker~arg(args, "quoteId"))
  if row \== .nil then if row["STATUS"] <> "DISPATCHED" then if \before then self~allowance~release(tenant, id)
  raise propagate

::method sendQuote private
  /* dev22: dispatch, then accept.  SYNC (the default) calls the transport between them, as before.  ASYNC answers the
     request body and its SHA-256 for the host to send once as an outside effect, never the credential: the egress
     attaches the tenant's key.  The provider's answer then comes back through receive (REQ-00011259 A).        */
  use strict arg args, tenant
  numeric digits 20
  if self~opinionMode == "OFF" then return .WireUIResult~failure("OUTSIDE_OFF", "this node makes no calls to other providers; second opinions are not available here")
  quoteId = .ShMcpBroker~arg(args, "quoteId")
  row = self~quote(tenant, quoteId)
  if row == .nil then return .WireUIResult~failure("NOT_FOUND", "no quote" quoteId "for this principal")
  if row["STATUS"] = "UNCERTAIN" then return .WireUIResult~failure("UNCERTAIN", "quote" quoteId "may have reached the provider and may have been billed: it is never sent twice")
  if row["STATUS"] = "SENT" then return .WireUIResult~failure("ALREADY_SENT", "quote" quoteId "was sent at" row["SENT_AT"])
  if row["STATUS"] = "DISPATCHED" then return .WireUIResult~failure("ALREADY_DISPATCHED", "quote" quoteId "was dispatched at" row["DISPATCHED_AT"] || ": it is never sent twice")
  if row["STATUS"] <> "CONFIRMED" then return .WireUIResult~failure("NOT_CONFIRMED", "the user has not confirmed quote" quoteId)
  now = self~clock~now
  if (.ShClock~micros(now) - row["CREATED_US"]) / 1000000 > self~QUOTE_SECONDS then return .WireUIResult~failure("EXPIRED", "quote" quoteId "is older than" self~QUOTE_SECONDS "seconds: prepare a new one")
  pk = self~buildPacket(tenant, row["SESSION"], row["ASK"], .DateTime~fromIsoDate(row["CREATED"]~left(19) || ".000000"))
  if .SHA256~new(pk~TEXT)~digest~lower <> row["PACKET_SHA"] then return .WireUIResult~failure("STALE", "the session has moved on since the quote: prepare a new one")
  provider = row["PROVIDER"]
  model = row["MODEL"]
  p = self~providers~provider(provider)
  /* dev41 (LB11, LB13): the person said yes to one payer and to no other */
  was = row["PAID_BY"]
  if was == .nil then was = "KEY"
  if was \== self~payer(tenant, provider) then return .WireUIResult~failure("PAYER_CHANGED", "who pays has changed since the quote; nothing was sent. Prepare a new one")
  why = self~payerProblem(tenant, provider)
  if why \== .nil then return .WireUIResult~failure(why[1], why[2])
  if self~counts then do
    why = self~allowance~hold(tenant, "opinion:" || quoteId, "second opinion" provider, self~class~SENT_FACTS)
    if why \== "" then return .WireUIResult~failure("ALLOWANCE_USED", why)
  end
  body = self~requestBody(p, model, row["PACKET"], row["MAX_OUT"])
  if self~opinionMode == "ASYNC" then do
    requestSha = .SHA256~new(body)~digest~lower
    s = self~quotes(tenant)
    self~q(s, "UPDATE quote SET status = 'DISPATCHED', dispatched_at = ?, request_sha = ? WHERE id = ?", .array~of(.ShClock~iso(now), requestSha, quoteId))
    s~close
    v = .directory~new
    v["quoteId"] = quoteId
    v["status"] = "DISPATCHED"
    v["provider"] = provider
    v["model"] = model
    v["url"] = p~URL
    v["body"] = body
    v["requestSha256"] = requestSha
    v["note"] = "Send this body once to the provider through the egress, which attaches the tenant's key; return the answer through receive with this requestSha256."
    return .WireUIResult~success(v, "DISPATCHED")
  end
  headers = self~headersFor(tenant, provider)
  if headers == .nil then return .WireUIResult~failure("NO_KEY", "the key for" provider "is missing or failed its integrity check")
  if self~opinionMode == "LIVE" then return self~sendLive(row, tenant, p, headers, body, now)
  resp = self~transport~post(p~URL, headers, body)
  headers = .nil
  if \resp~OK then return .WireUIResult~failure("PROVIDER_ERROR", provider "answered status" resp~STATUS || "; nothing was recorded as billed")
  return self~acceptOpinion(row, tenant, resp~BODY, now)

::method sendLive private
  /* dev30 (OU03, OU11, OU12): the quote is marked DISPATCHED, on disk, before anything can leave; then the egress
     makes the one call on an activity of its own.  settle records what came of it. */
  use strict arg row, tenant, p, headers, body, now
  numeric digits 20
  quoteId = row["ID"]
  provider = row["PROVIDER"]
  egress = self~egress
  if egress == .nil then return .WireUIResult~failure("OUTSIDE_OFF", "this node makes no calls to other providers; second opinions are not available here")
  if \egress~free then return .WireUIResult~failure("BUSY", "too many second opinions are being asked at once; send quote" quoteId "again shortly")
  caps = self~vault~caps(tenant, provider)
  if self~spentToday(tenant, provider) + row["ESTIMATE"] > caps~DAILY_CAP then return .WireUIResult~failure("OVER_CAP", "estimated" row["ESTIMATE"] "USD would pass today's cap of" caps~DAILY_CAP "USD for" provider)
  requestSha = .SHA256~new(body)~digest~lower
  s = self~quotes(tenant)
  self~q(s, "UPDATE quote SET status = 'DISPATCHED', dispatched_at = ?, request_sha = ? WHERE id = ?", .array~of(.ShClock~iso(now), requestSha, quoteId))
  s~close
  ticket = .directory~new
  ticket~NAME = tenant || "|" || quoteId
  ticket~TENANT = tenant
  ticket~QUOTE = quoteId
  ticket~SHA = requestSha
  ticket~PROVIDER = provider
  ticket~URL = p~URL
  ticket~HEADERS = headers
  ticket~BODY = body
  ticket~PAYER = row["PAID_BY"]
  x = egress~send(ticket)
  v = .directory~new
  v["quoteId"] = quoteId
  v["status"] = "DISPATCHED"
  v["provider"] = provider
  v["model"] = row["MODEL"]
  v["requestSha256"] = requestSha
  v["note"] = "The provider is being asked now. Call opinion.status with this quoteId in about 15 seconds, and again until the status is no longer DISPATCHED. Do not send it again."
  return .WireUIResult~success(v, "DISPATCHED")

/* dev30 (OU06-OU09): what came of a live call.  The owner's activity calls this with an outcome of the egress.
   Not an MCP tool. */
::method settle
  use strict arg o
  numeric digits 20
  row = self~quote(o~TENANT, o~QUOTE)
  if row == .nil then return "GONE"
  if row["STATUS"] <> "DISPATCHED" then return row["STATUS"]
  if o~KIND == "NOT_SENT" then return self~closeQuote(o~TENANT, o~QUOTE, "FAILED", "NOT_SENT" o~CODE)
  if o~KIND == "UNCERTAIN" then return self~closeQuote(o~TENANT, o~QUOTE, "UNCERTAIN", o~CODE)
  if o~STATUS \= 200 then return self~closeQuote(o~TENANT, o~QUOTE, "FAILED", ("PROVIDER_ERROR" o~STATUS wordOf(o))~strip)
  signal on syntax name unreadable
  r = self~receive(o~QUOTE, o~TENANT, o~SHA, 200, o~BODY)
  if r~ok then return "SENT"
  return r~code
unreadable:
  return self~closeQuote(o~TENANT, o~QUOTE, "UNCERTAIN", "BAD_ANSWER")

::method closeQuote private
  use strict arg tenant, quoteId, status, outcome
  s = self~quotes(tenant)
  self~q(s, "UPDATE quote SET status = ?, sent_at = ?, outcome = ? WHERE id = ? AND status = 'DISPATCHED'", .array~of(status, .ShClock~iso(self~clock~now), outcome~strip, quoteId))
  s~close
  if self~counts then self~allowance~release(tenant, "opinion:" || quoteId)
  return status

/* The egress channel: the provider's answer to a dispatched quote.  Not an MCP tool (AS09): a model cannot forge it. */
::method receive
  use strict arg quoteId, tenant, requestSha, status, body
  numeric digits 20
  if \.ShMcpBroker~safeId(tenant) then return .WireUIResult~failure("UNAUTHENTICATED", "no authenticated principal")
  row = self~quote(tenant, quoteId)
  if row == .nil then return .WireUIResult~failure("NOT_FOUND", "no quote" quoteId "for this principal")
  if row["STATUS"] = "SENT" then return .WireUIResult~failure("ALREADY_SENT", "quote" quoteId "was answered at" row["SENT_AT"])
  if row["STATUS"] <> "DISPATCHED" then return .WireUIResult~failure("NOT_DISPATCHED", "quote" quoteId "is" row["STATUS"] || ", not dispatched")
  if requestSha~lower \== row["REQUEST_SHA"] then return .WireUIResult~failure("MISMATCH", "the answer is for another request than quote" quoteId "dispatched")
  now = self~clock~now
  if status \= 200 then do
    s = self~quotes(tenant)
    self~q(s, "UPDATE quote SET status = 'FAILED', sent_at = ? WHERE id = ?", .array~of(.ShClock~iso(now), quoteId))
    s~close
    if self~counts then self~allowance~release(tenant, "opinion:" || quoteId)
    return .WireUIResult~failure("PROVIDER_ERROR", row["PROVIDER"] "answered status" status || "; nothing was recorded as billed")
  end
  return self~acceptOpinion(row, tenant, body, now)

::method acceptOpinion private
  /* parse the provider's answer, price it, store it as testimony and add the B14 notes: the same for both modes */
  use strict arg row, tenant, respBody, now
  numeric digits 20
  quoteId = row["ID"]
  provider = row["PROVIDER"]
  model = row["MODEL"]
  a = self~answerOf(provider, model, respBody, now)
  text = a["text"]
  tin = a["in"]
  tout = a["out"]
  tcached = a["cached"]
  cost = a["cost"]
  ending = a["ending"]
  folder = self~sessionFolder(tenant, row["SESSION"])
  n = 1
  do while .File~new(folder || "opinion_" || n || ".txt")~exists
    n = n + 1
  end
  fileName = "opinion_" || n || ".txt"
  stored = "SECOND OPINION (testimony, not fact) from" provider model "| quote" quoteId "| cost" cost "USD" || "0a"x || text
  call writeFile folder || fileName, stored
  replySha = .SHA256~new(text)~digest~lower
  s = self~quotes(tenant)
  self~q(s, "UPDATE quote SET status = 'SENT', sent_at = ?, tokens_in = ?, tokens_cached = ?, tokens_out = ?, cost = ?, reply_sha = ?, reply_file = ?, outcome = ? WHERE id = ?", -
    .array~of(.ShClock~iso(now), tin, tcached, tout, cost, replySha, fileName, ending, quoteId))
  s~close
  if self~counts then self~allowance~settle(tenant, "opinion:" || quoteId)
  v = .directory~new
  v["quoteId"] = quoteId
  v["provider"] = provider
  v["model"] = model
  v["text"] = text
  v["references"] = urlsIn(text)
  v["tokensIn"] = tin
  v["tokensCached"] = tcached
  v["tokensOut"] = tout
  v["costUsd"] = cost
  v["storedAs"] = fileName
  v["note"] = "A second opinion is testimony (P1). Verify its references before registering any of them as a fact slot."
  call endingNote v, ending, text
  notes = self~replyNotes(text, tenant, now)
  if notes \== .nil then do k over notes~allIndexes
    v[k] = notes[k]
  end
  return .WireUIResult~success(v, "SENT")

::method endingOf private
  /* dev32 (VR06-VR09): how the provider says its reply ended: "", CUT_SHORT or REFUSED */
  use strict arg p, doc
  if p~STOP == "" then return ""
  why = .ShJsonPath~get(doc, p~STOP)
  if why == .nil then return ""
  why = why~string~lower
  if wordpos(why, "max_tokens max_output_tokens length model_context_window_exceeded") > 0 then return "CUT_SHORT"
  if wordpos(why, "refusal content_filter") > 0 then return "REFUSED"
  return ""

::method requestBody private
  use strict arg p, model, packet, maxOut, system = (self~SYSTEM)
  b = .directory~new
  b["model"] = model
  select
    when p~SHAPE = "responses" then do
      b["instructions"] = system
      b["input"] = packet
      b["max_output_tokens"] = maxOut + 0
      b["store"] = .json~false
    end
    when p~SHAPE = "chat" then do
      b["messages"] = .array~of(dir2("role", "system", "content", system), dir2("role", "user", "content", packet))
      b["max_tokens"] = maxOut + 0
    end
    otherwise do
      /* dev32 (VR01): Anthropic refuses a first message with the role system; the instructions have a field of their own */
      b["system"] = system
      b["messages"] = .array~of(dir2("role", "user", "content", packet))
      b["max_tokens"] = maxOut + 0
    end
  end
  return .json~toJSON(b)

::method opinionStatus private
  use strict arg args, tenant
  quoteId = .ShMcpBroker~arg(args, "quoteId")
  row = self~quote(tenant, quoteId)
  if row == .nil then return .WireUIResult~failure("NOT_FOUND", "no quote" quoteId "for this principal")
  live = self~opinionMode == "LIVE"
  if live then if row["STATUS"] = "DISPATCHED" then do
    /* OU10: this process does not know the call, so an earlier one made it and its answer is lost */
    if \self~egress~knows(tenant || "|" || quoteId) then do
      x = self~closeQuote(tenant, quoteId, "UNCERTAIN", "SERVICE_RESTARTED")
      row = self~quote(tenant, quoteId)
    end
  end
  v = .directory~new
  map = .array~of(.array~of("quoteId", "ID"), .array~of("sessionId", "SESSION"), .array~of("ask", "ASK"), .array~of("status", "STATUS"), .array~of("provider", "PROVIDER"), .array~of("model", "MODEL"), -
    .array~of("packetSha256", "PACKET_SHA"), .array~of("estimatedCostUsd", "ESTIMATE"), .array~of("created", "CREATED"), .array~of("confirmedBy", "CONFIRMED_BY"), -
    .array~of("confirmedAt", "CONFIRMED_AT"), .array~of("sentAt", "SENT_AT"), .array~of("tokensIn", "TOKENS_IN"), .array~of("tokensCached", "TOKENS_CACHED"), -
    .array~of("tokensOut", "TOKENS_OUT"), .array~of("costUsd", "COST"), .array~of("replySha256", "REPLY_SHA"), .array~of("storedAs", "REPLY_FILE"), -
    .array~of("dispatchedAt", "DISPATCHED_AT"), .array~of("requestSha256", "REQUEST_SHA"))
  do m over map
    val = row[m[2]]
    if val == .nil then val = ""
    v[m[1]] = val
  end
  v["paidBy"] = self~class~paidWords(row["PAID_BY"])      /* dev41 (LB11) */
  if live then self~liveStatus(v, row, tenant)
  return .WireUIResult~success(v, "STATUS")

::method liveStatus private
  /* dev30: the reply (OU06), or in words what became of the call (OU07-OU09) */
  use strict arg v, row, tenant
  outcome = row["OUTCOME"]
  if outcome == .nil then outcome = ""
  select
    when row["STATUS"] = "DISPATCHED" then v["note"] = "The provider has not answered yet. Ask again in about 15 seconds."
    when row["STATUS"] = "UNCERTAIN" then do
      v["outcome"] = outcome
      v["note"] = "The request may have reached the provider and may have been billed, but no whole answer came. It is never sent again; prepare a new quote if the user wants one."
    end
    when row["STATUS"] = "FAILED" then do
      v["outcome"] = outcome
      if self~class~linkWords(outcome~word(outcome~words)) \== "" then v["note"] = self~class~linkWords(outcome~word(outcome~words))      /* dev41 (LB18) */
      else if outcome~word(1) == "NOT_SENT" then v["note"] = "Nothing reached the provider and nothing was billed. Prepare a new quote to try again."
      else v["note"] = "The provider refused the request; nothing was recorded as billed."
    end
    when row["STATUS"] = "SENT" then do
      text = self~replyText(tenant, row)
      if text == .nil then v["note"] = "The reply file is no longer there."
      else do
        v["text"] = text
        v["references"] = urlsIn(text)
        v["note"] = "A second opinion is testimony (P1). Verify its references before registering any of them as a fact slot."
        call endingNote v, outcome, text
        notes = self~replyNotes(text, tenant, self~clock~now)
        if notes \== .nil then do k over notes~allIndexes
          v[k] = notes[k]
        end
      end
    end
    otherwise nop
  end
  return

::method replyText private
  /* the stored reply without its first line, or .nil; writeFile may have added one line end */
  use strict arg tenant, row
  file = self~sessionFolder(tenant, row["SESSION"]) || row["REPLY_FILE"]
  if \.File~new(file)~exists then return .nil
  s = .stream~new(file)
  if s~open("read") \== "READY:" then return .nil
  all = s~charIn(1, s~chars)
  s~close
  parse var all . "0a"x text
  if .SHA256~new(text)~digest~lower \== row["REPLY_SHA"] then if text~right(1) == "0a"x then text = text~left(text~length - 1)
  return text

/* ------------------------------------------------------------------ */
::routine urlsIn
  use strict arg text
  out = .array~new
  t = text
  do forever
    p = t~pos("http")
    if p = 0 then leave
    t = t~substr(p)
    if t~left(8) <> "https://" & t~left(7) <> "http://" then do
      t = t~substr(5)
      iterate
    end
    stop = t~verify(" " || "0a"x || "0d"x || "09"x || ")]>""'", "M")
    if stop = 0 then url = t
    else url = t~left(stop - 1)
    url = url~strip("T", ".,;:")
    if out~index(url) == .nil then out~append(url)
    t = t~substr(url~length + 1)
  end
  return out

::routine wordOf
  /* dev41: the word of a link's refusal, "" for another outcome */
  use strict arg o
  if o~WORD == .nil then return ""
  return o~WORD

::routine writeFile
  use strict arg file, text
  s = .stream~new(file)
  s~open("write replace")
  s~charOut(text)
  if text~right(1) <> "0a"x then s~charOut("0a"x)
  s~close

::routine endingNote
  /* dev32: put how the reply ended into the answer, in words; a whole reply gets nothing (VR09) */
  use strict arg v, ending, text
  select
    when ending == "CUT_SHORT" then do
      v["outcome"] = ending
      if text == "" then v["note"] = "The model used its whole output limit before it wrote any text. The call was billed. Prepare a new quote with a larger maxOutputTokens if the user wants one."
      else v["note"] = "This reply is not whole: it reached its output limit. Prepare a new quote with a larger maxOutputTokens if the user wants all of it." v["note"]
    end
    when ending == "REFUSED" then do
      v["outcome"] = ending
      v["note"] = "The provider's model declined to answer. The call was billed."
    end
    otherwise nop
  end
  return

::routine dir2
  use strict arg k1, v1, k2, v2
  d = .directory~new
  d[k1] = v1
  d[k2] = v2
  return d

/* ------------------------------------------------------------------ */
::class ShRequestIds public
::constant module_version "0.1-dev22"
::constant module_lastChanged "2026-12-13"
/* Identifiers from the request (REQ-00011259 B): the n-th identifier for a purpose in one service request is
   HMAC-SHA512(key, requestId|purpose|n), cut to the length asked.  Unpredictable without the key, the same on
   replay.  Keys are scratch test values in tests; a production key is Tom's decision.                        */
::method init
  expose keyHex requestId counts
  use strict arg keyHex, requestId
  counts = .directory~new
::method next
  expose keyHex requestId counts
  use strict arg purpose, hexLen
  n = 1
  if counts~hasIndex(purpose) then n = counts[purpose] + 1
  counts[purpose] = n
  return .HMACSHA512~digest(keyHex, requestId || "|" || purpose || "|" || n)~lower~left(hexLen)

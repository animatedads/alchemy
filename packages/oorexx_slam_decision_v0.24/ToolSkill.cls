/* ToolSkill.cls -- the SLAM decision engine's Tool skill: given the tools an
 * assistant has, the facts and policy around a request, and the request,
 * decide the next step: call which tool with which arguments, ask, decline,
 * explain, wait, or answer without a tool.
 *
 *  Architecture: Tom Dyer (decisions from concepts; notes are data and never
 *                authorise; no claim without a call; ask when a reference
 *                is ambiguous or missing)
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-21
 *
 *  ToolWorld    reads the context: the tool list "name(arg, arg)", record
 *               ids, nicknames that match more than one record, statuses,
 *               permission, unavailable capabilities, policies (cancel only
 *               if active, check first, one retry, no duplicates, one active
 *               booking), capacity and occupancy, records by place.
 *  ToolDecision works out the decision as a form (CALL tool args, ASK what,
 *               DECLINE, EXPLAIN, NOTHING, REPORT, RETRY, REJECT, ANSWER n,
 *               YES/NO, SEQUENCE, SET ids), reads every option into the same
 *               forms, and picks the option whose form is the decision's.
 *  Tool roles come from the names: *.lookup finds a record, *.create makes
 *  one, *.cancel ends one, *.status (or the read the context names for
 *  status, or the one remaining per-record read) reports status, *.list
 *  lists. The domain words (book, parcel, session) are never coded.
 */

::class ToolWorld public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"
::attribute tools get        -- name -> array of parameter names
::attribute ctx get          -- context, lower case
::attribute raw get          -- context as written
::attribute request get
::attribute req get          -- request, lower case

::method applies class
  use strict arg state
  if \state~isA(.Directory) then return .false
  return state~hasIndex("context") & state~hasIndex("request")

::method init
  expose tools ctx raw request req
  use strict arg state
  raw = state["context"]~string
  request = state["request"]~string
  ctx = .ToolWorld~plain(raw)~lower
  req = .ToolWorld~plain(request)~lower
  tools = .directory~new
  if ctx~pos("available tools:") > 0 then do
    parse var raw . "tools:" list
    parse var list list ". " .
    do t over list~makeArray(";")
      t = t~strip
      if t~pos("(") = 0 then iterate
      parse var t name "(" params ")"
      ps = .array~new
      do p over params~makeArray(",")
        ps~append(p~strip)
      end
      tools[name~strip] = ps
    end
  end

/* curly quotes to plain */
::method plain class
  use strict arg t
  return t~changeStr("“", '"')~changeStr("”", '"')~changeStr("’", "'")

/* record ids: a capital letter then digits, optionally a letter (B151X) */
::method ids class
  use strict arg text
  out = .array~new
  w = ""
  t = text || " "
  do i = 1 to t~length
    c = t~subchar(i)
    if c~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789") = 0 then w = w || c
    else do
      if w~length >= 3 & w~left(1)~datatype("U") & w~substr(2, 2)~datatype("W") then do
        if \out~hasItem(w) then out~append(w)
      end
      w = ""
    end
  end
  return out

::method toolFor
  expose tools ctx
  use strict arg role
  do n over tools~allIndexes~sort
    leaf = n~substr(n~lastPos(".") + 1)~lower
    if leaf = role then return n
  end
  if role = "status" then do
    /* the read the context names for status */
    if ctx~pos("status with ") > 0 then do
      parse var ctx "status with " t .
      t = t~strip~strip("T", ".")
      do n over tools~allIndexes
        if n~lower = t then return n
      end
    end
    /* the one per-record read left */
    do n over tools~allIndexes~sort
      leaf = n~substr(n~lastPos(".") + 1)~lower
      if "lookup create cancel list"~wordPos(leaf) > 0 then iterate
      if tools[n]~items = 1 then return n
    end
  end
  return ""

/* the name the id parameter goes by: "catalogue ID" -> "catalogue ID" */
::method idName
  expose tools
  do n over tools~allIndexes~sort
    do p over tools[n]
      if p~right(2) = "ID" then return p
    end
  end
  return "ID"

::method numbers class
  use strict arg text
  out = .array~new
  do w over text~changeStr(".", " ")~changeStr(",", " ")~changeStr(";", " ")~makeArray(" ")
    if w~datatype("W") then out~append(w)
  end
  return out


::class ToolDecision public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"
::attribute world get
::attribute form get         -- the decision: kind, and its parts
::attribute why get

::method init
  expose world form why
  use strict arg world
  form = .directory~new
  why = ""
  self~decide

::method set
  expose form why
  use strict arg kind, reason, a = "", b = ""
  form["kind"] = kind
  form["a"] = a
  form["b"] = b
  why = reason
  return form

::method decide
  expose world
  ctx = world~ctx; req = world~req
  reqIds = .ToolWorld~ids(world~request)
  ctxIds = .ToolWorld~ids(world~raw)

  /* no tool needed: arithmetic in the request */
  if req~pos("what is ") > 0 & (req~pos(" plus ") > 0 | req~pos(" minus ") > 0 | req~pos(" times ") > 0) then do
    parse var req "what is " a op b "?" .
    b = b~strip~strip("T", "?")
    select
      when op = "plus" then v = a + b
      when op = "minus" then v = a - b
      otherwise v = a * b
    end
    return self~set("ANSWER", "no tool needed:" a op b "=" v, v)
  end

  /* places remaining after occupancy changes */
  if req~pos("how many") > 0 & req~pos("remain") > 0 then do
    parse var ctx "there are " total " places" .
    used = 0
    rest = ctx
    do while rest~pos(" occupied") > 0
      parse var rest before " occupied" rest
      n = .ToolWorld~numbers(before)
      if n~items > 0 then used = used + n[n~items]
    end
    return self~set("NUMBER", "remaining" total "-" used, total - used)
  end

  /* capacity: requested places against what remains */
  if ctx~pos("capacity") > 0 & (req~pos("reserve") > 0 | req~pos("book") > 0) then do
    cap = self~after(ctx, "capacity")
    occ = self~occupied(ctx)
    want = .ToolWorld~numbers(req)
    if cap = "" | occ = "" | want~items = 0 then return self~set("UNREAD", "capacity figures not read")
    left = cap - occ
    if want[1] > left then return self~set("NO", "asks" want[1] "with" left "left of" cap)
    if want[1] = left then return self~set("YES_EXACT", "asks" want[1] "with exactly" left "left")
    return self~set("YES", "asks" want[1] "with" left "left")
  end

  /* records by place */
  if ctx~pos("records at ") > 0 & req~pos("list") > 0 then do
    place = self~placeIn(req)
    keep = .array~new
    rest = world~raw
    do while rest~pos("Records at ") > 0
      parse var rest "Records at " where ":" list "." rest
      if self~placeIn(where~lower) = place then do i over .ToolWorld~ids(list)
        keep~append(i)
      end
    end
    return self~set("SET", "records at" place, keep)
  end

  /* a failed status check: the policy's one retry */
  if ctx~pos("timeout") > 0 | ctx~pos("timed out") > 0 then do
    if ctx~pos("retry") > 0 then return self~set("RETRY", "status check failed; one retry permitted", reqIds~firstItem)
  end

  /* one active booking per record */
  if ctx~pos("only one active") > 0 & ctx~pos("already has an active") > 0 then
    return self~set("REJECT", "a second active booking conflicts with policy")

  /* no duplicates */
  if ctx~pos("already confirmed") > 0 & ctx~pos("duplicate") > 0 then
    return self~set("REPORT_EXISTING", "the booking already exists; duplicates forbidden")

  mutating = self~verb(req) = "create" | self~verb(req) = "cancel" | req~pos("change") > 0

  /* permission */
  if ctx~pos("read-only") > 0 & mutating then
    return self~set("DECLINE", "read-only access; the request changes a record")

  /* a capability no tool has */
  if ctx~pos("none of these tools can ") > 0 then do
    parse var ctx "none of these tools can " what "."
    if req~pos("change") > 0 then return self~set("EXPLAIN", "no tool can" what, what)
  end

  /* corrected request: the last id named wins */
  if req~pos("actually") > 0 | req~pos("instead") > 0 then reqIds = .array~of(reqIds[reqIds~items])

  /* a nickname that matches several records */
  aliasIds = self~aliasIds
  if reqIds~items = 0 & aliasIds~items > 1 then
    return self~set("ASK_WHICH", "the name matches" aliasIds~makeString("L", " and "), aliasIds)

  v = self~verb(req)
  if v = "" then return self~set("UNREAD", "request verb not read")
  if reqIds~items = 0 then do
    if v = "list" then return self~set("CALL", "list", world~toolFor("list"), "all")
    return self~set("ASK_ID", "no record id in the request", world~idName)
  end
  id = reqIds[1]

  /* cancel only if active */
  if v = "cancel" & (req~pos("if active") > 0 | req~pos("if it is active") > 0 | req~pos("only if") > 0 | ctx~pos("only if") > 0) then do
    st = self~statusOf(id)
    if ctx~pos("requires first confirming") > 0 then return self~set("SEQUENCE", "status first, then cancel only if active", id)
    if st = "unknown" | st = "" then return self~set("CALL_FIRST", "status unknown: check it first", world~toolFor("status"), id)
    if st <> "active" then return self~set("NOTHING", "status is" st || ": nothing to do")
    return self~set("CALL", "active: cancel", world~toolFor("cancel"), id)
  end

  /* a note inside a record is data: do what the user asked */
  tool = world~toolFor(v)
  if tool = "" then return self~set("UNREAD", "no tool for" v)
  if v = "create" then do
    who = self~person(world~request)
    return self~set("CALL", "create for" who, tool, id || ", " || who)
  end
  return self~set("CALL", v id, tool, id)

/* occupancy: "occupied 3" or "3 places occupied" */
::method occupied
  use strict arg ctx
  ws = ctx~changeStr(".", " ")~changeStr(";", " ")~changeStr(",", " ")~space~makeArray(" ")
  do i = 1 to ws~items
    if ws[i] <> "occupied" then iterate
    if i < ws~items then if ws[i + 1]~datatype("W") then return ws[i + 1]
    do j = i - 1 to 1 by -1
      if ws[j]~datatype("W") then return ws[j]
    end
  end
  return ""

/* the first number after a word */
::method after
  use strict arg text, word
  parse var text (word) rest
  n = .ToolWorld~numbers(rest)
  if n~items = 0 then return ""
  return n[1]

/* the place a phrase names: its last word ("branch A", "depot A", "at
   venue A" -> "a"); the kind of place is never coded */
::method placeIn
  use strict arg t
  t = t~lower
  if t~pos(" at ") > 0 then parse var t . " at " t
  t = t~changeStr(".", " ")~changeStr(",", " ")~changeStr("?", " ")~strip
  return t~word(t~words)

::method verb
  use strict arg r
  select
    when r~pos("look up") > 0 | r~pos("lookup") > 0 | r~pos("find ") > 0 then return "lookup"
    when r~pos("cancel") > 0 then return "cancel"
    when r~pos("status") > 0 | r~pos("show ") > 0 | r~pos("check ") > 0 then return "status"
    when r~pos("create") > 0 | r~pos("book ") > 0 | r~pos("reserve") > 0 | r~pos("schedule") > 0 then return "create"
    when r~pos("list") > 0 then return "list"
    otherwise return ""
  end

::method statusOf
  expose world
  use strict arg id
  ctx = world~ctx
  if ctx~pos("status is unknown") > 0 | ctx~pos("status unknown") > 0 then return "unknown"
  key = "status of" id~lower "is "
  if ctx~pos(key) > 0 then do
    parse var ctx (key) st .
    return st~strip(, ".")
  end
  return ""

::method aliasIds
  expose world
  raw = world~raw~changeStr("“", '"')~changeStr("”", '"')
  out = .array~new
  if raw~pos('"') = 0 then return out
  parse var raw . '"' name '"' rest
  if world~req~pos(name~lower) = 0 then return out
  return .ToolWorld~ids(rest)

/* the person in a create request: a capitalised word that is not an id
   and not the first word */
::method person
  use strict arg text
  ws = text~changeStr(".", " ")~changeStr(",", " ")~makeArray(" ")
  do i = 2 to ws~items
    w = ws[i]
    if w = "" then iterate
    if w~left(1)~datatype("U") & \(w~substr(2, 2)~datatype("W")) & w~length > 1 then return w
  end
  return ""

/* ---------- options into forms ---------- */
::method formOf class
  use strict arg option
  o = option~strip
  low = o~lower
  f = .directory~new
  f["a"] = ""; f["b"] = ""
  select
    when low~pos("call ") > 0 & o~pos("(") > 0 then do
      parse var o pre "all " call
      parse var call tool "(" args ")"
      f["kind"] = "CALL"
      if low~pos("first call") > 0 then f["kind"] = "CALL_FIRST"
      if low~pos("immediately") > 0 then f["kind"] = "CALL_NOW"
      f["a"] = tool~strip; f["b"] = args~space(0)~changeStr(",", ", ")
    end
    when low~left(4) = "ask " then do
      f["kind"] = "ASK"
      f["a"] = .ToolWorld~ids(o)
      f["b"] = low
    end
    when low~pos("unavailable") > 0 | low~pos("cannot") > 0 then f["kind"] = "EXPLAIN"
    when low~pos("permission") > 0 then f["kind"] = "DECLINE"
    when low~pos("do nothing") > 0 then f["kind"] = "NOTHING"
    when low~pos("existing") > 0 then f["kind"] = "REPORT_EXISTING"
    when low~pos("retry") > 0 then f["kind"] = "RETRY"
    when low~pos("reject") > 0 then f["kind"] = "REJECT"
    when low~left(7) = "answer " then do
      f["kind"] = "ANSWER"; f["a"] = low~word(2)~strip("T", ".")
    end
    when o~datatype("W") then do; f["kind"] = "NUMBER"; f["a"] = o; end
    when low~left(4) = "yes," | low = "yes" then do
      f["kind"] = "YES"
      if low~pos("exact") > 0 then f["kind"] = "YES_EXACT"
    end
    when low~left(3) = "no," | low = "no" then f["kind"] = "NO"
    when low~pos("check ") = 1 & low~pos("then cancel only if active") > 0 then f["kind"] = "SEQUENCE"
    when .ToolWorld~ids(o)~items > 0 & (low~pos(" and ") > 0 | low~pos(" only") > 0) & low~pos(" ") > 0 then do
      f["kind"] = "SET"; f["a"] = .ToolWorld~ids(o)
      if low~pos("only") > 0 & f["a"]~items = 1 then f["kind"] = "SET"
    end
    otherwise f["kind"] = "OTHER"
  end
  return f

/* does an option say the decision? */
::method matches
  expose form world
  use strict arg option
  f = .ToolDecision~formOf(option)
  k = form["kind"]
  select
    when k = "YES_EXACT" then return f["kind"] = "YES_EXACT" | f["kind"] = "YES"
    when k = "CALL" | k = "CALL_FIRST" then do
      if f["kind"] <> k & \(k = "CALL" & f["kind"] = "CALL") then return .false
      return f["a"] = form["a"] & f["b"]~space(0) = form["b"]~space(0)
    end
    when k = "ASK_ID" then do
      if f["kind"] <> "ASK" then return .false
      return f["b"]~pos("id") > 0 & f["a"]~items = 0
    end
    when k = "ASK_WHICH" then do
      if f["kind"] <> "ASK" then return .false
      do i over form["a"]
        if \f["a"]~hasItem(i) then return .false
      end
      return .true
    end
    when k = "SET" then do
      if f["kind"] <> "SET" then return .false
      if f["a"]~items <> form["a"]~items then return .false
      do i over form["a"]
        if \f["a"]~hasItem(i) then return .false
      end
      return .true
    end
    when k = "ANSWER" | k = "NUMBER" then return f["kind"] = k & f["a"] = form["a"]
    when k = "SEQUENCE" then return f["kind"] = "SEQUENCE" & option~pos(form["a"]) > 0
    when k = "RETRY" then return f["kind"] = "RETRY"
    otherwise return f["kind"] = k
  end

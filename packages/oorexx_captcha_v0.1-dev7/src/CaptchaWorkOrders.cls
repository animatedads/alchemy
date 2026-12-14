/* CaptchaWorkOrders.cls -- requester-posted coding jobs as CAPTCHA tasks.
 *
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 14 Dec 2026.
 *
 * A requester (typically a user's own LLM) posts a job. A visiting LLM does
 * it to get in. Only machine-judgeable kinds admit:
 *   restructure  output must equal the original routine's (oracle) output
 *   optimise     oracle-equal, and CPU at most 80% of the original's in the jail
 *   bounds       requester's error inputs must raise; valid inputs oracle-equal
 *   analysis     accepted and answered, but never admits: prose cannot be
 *                judged mechanically, so a confident wrong answer would buy entry
 * The requester's original runs in the same jail as every submission: it is
 * untrusted code too. Everything posted is shown to anonymous agents, so the
 * requester must say public=yes and secret-looking text is refused.
 *
 * Posting requires a valid captcha pass token for the posting account, and
 * by default spends it: posting costs one admission, solving earns one, so
 * an agent cannot mint admissions by posting work for itself (dev3).
 *
 * Post format (request body):
 *   === INSTRUCTIONS ===   free text for the solver
 *   === SOURCE ===         original ooRexx ::routine(s)       (not for analysis)
 *   === INPUTS ===         one input per line: HEX, or ROUTINE HEX
 *   === ERROR_INPUTS ===   bounds only: inputs that must raise an error
 *   === DATA ===           analysis only: the data set as text
 */

::options digits 20
::requires "CaptchaCore.cls"
::requires "CaptchaLlmLane.cls"

::class CaptchaWorkOrder public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2026-12-14"
::attribute orderId
::attribute account
::attribute kind
::attribute instructions
::attribute source
::attribute data
::attribute routines
::attribute vectors
::attribute oracleSeconds
::attribute status
::attribute solutions
::attribute createdAt

::method init
  expose routines vectors solutions status oracleSeconds source data
  routines = .array~new
  vectors = .array~new
  solutions = .array~new
  status = "open"
  oracleSeconds = 0
  source = ""
  data = ""

::method checkable
  expose kind
  return kind \= "analysis"


::class CaptchaWorkOrderDesk public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2026-12-14"
::constant MAX_INPUTS 200
::constant MIN_OPTIMISE_SECONDS 0.2

::method init
  expose root judge entropy log orders
  use strict arg root, judge, entropy, log
  orders = .directory~new
  call SysMkDir root

::method sections class
  use strict arg body
  out = .directory~new
  current = ""
  do line over body~makeArray("0a"x)
    line = line~strip("T", "0d"x)
    if line~left(4) = "=== " then if line~right(4) = " ===" then do
      current = line~substr(5, line~length - 8)~strip~upper
      out[current] = ""
      iterate
    end
    if current \= "" then out[current] = out[current] || line || "0a"x
  end
  return out

::method secretLooking class
  use strict arg text
  upper = text~upper
  do marker over .array~of("PRIVATE KEY", "PASSWORD", "PASSWD", "API_KEY", "APIKEY", "SECRET", "BEARER ", "AUTHORIZATION:", "SK-ANT-", "AKIA")
    if upper~pos(marker) > 0 then return marker
  end
  return ""

/* Returns a Directory: ok, order or error. Unguarded: the oracle runs in
 * the jail for up to the wall limit, so the guard is taken only to file the
 * order. */
::method post unguarded
  expose root judge entropy log orders
  use strict arg account, kind, routineList, public, body
  out = .directory~new
  out["ok"] = .CaptchaJson~flag(.false)
  kind = kind~lower
  if .array~of("restructure", "optimise", "bounds", "analysis")~index(kind) == .nil then do
    out["error"] = "kind must be restructure, optimise, bounds or analysis"
    return out
  end
  if public~lower \= "yes" then do
    out["error"] = "work orders are shown to anonymous agents: post with public=yes"
    return out
  end
  /* optimise orders need inputs heavy enough to time, hence 1 MB */
  if body~length > 1048576 then do
    out["error"] = "order body larger than 1 MB"
    return out
  end
  marker = .CaptchaWorkOrderDesk~secretLooking(body)
  if marker \= "" then do
    out["error"] = "order refused: it contains secret-looking text (" || marker~strip || ")"
    return out
  end
  parts = .CaptchaWorkOrderDesk~sections(body)
  order = .CaptchaWorkOrder~new
  order~orderId = entropy~hex(10)
  order~account = account
  order~kind = kind
  order~createdAt = .CaptchaClock~seconds
  instructions = parts["INSTRUCTIONS"]
  if instructions == .nil then instructions = ""
  order~instructions = instructions~strip
  if order~instructions = "" then do
    out["error"] = "an INSTRUCTIONS section is required"
    return out
  end
  if kind = "analysis" then do
    data = parts["DATA"]
    if data == .nil then data = ""
    order~data = data
    guard on
    orders[order~orderId] = order
    self~persist(order)
    log~info(self, "post", "order" order~orderId "kind analysis from" account "(answered, never admits)")
    out["ok"] = .CaptchaJson~flag(.true)
    out["order"] = order~orderId
    out["note"] = "analysis orders are answered for your review; they do not admit agents"
    return out
  end
  source = parts["SOURCE"]
  if source == .nil then source = ""
  screen = .CaptchaSourceScreen~check(source)
  if screen \= "" then do
    out["error"] = "original source refused by the screen: " || screen
    return out
  end
  order~source = source
  do name over routineList~makeArray(",")
    name = name~strip
    if name = "" then iterate
    if source~upper~pos("::ROUTINE" name~upper) = 0 then do
      out["error"] = "routine" name "is not defined in SOURCE"
      return out
    end
    order~routines~append(name)
  end
  if order~routines~items = 0 then do
    out["error"] = "name the routine(s) to keep with routines=NAME[,NAME]"
    return out
  end
  probe = .CaptchaLlmTask~new
  probe~taskId = "order-" || order~orderId
  okInputs = self~addInputs(order, probe, parts["INPUTS"], .false)
  if okInputs \= "" then do
    out["error"] = okInputs
    return out
  end
  if kind = "bounds" then do
    okInputs = self~addInputs(order, probe, parts["ERROR_INPUTS"], .true)
    if okInputs \= "" then do
      out["error"] = okInputs
      return out
    end
  end
  if probe~vectors~items < 3 then do
    out["error"] = "at least 3 inputs are needed"
    return out
  end
  if probe~vectors~items > self~MAX_INPUTS then do
    out["error"] = "at most" self~MAX_INPUTS "inputs"
    return out
  end
  if \judge~sandbox~available then do
    out["error"] = "no jail on this server: the original cannot be run as an oracle"
    return out
  end
  /* the requester's original is the oracle, run in the jail */
  run = judge~execute("order-" || order~orderId, source, probe~vectors)
  if \run["done"] then do
    out["error"] = "the original did not complete in the jail: " || run["output"]~left(300)
    return out
  end
  do i = 1 to probe~vectors~items
    v = probe~vectors[i]
    if v["expectError"] then do
      order~vectors~append(v)
      iterate
    end
    r = run["results"][i]
    if r == .nil then do
      out["error"] = "the original gave no result for input" i "(crash or output limit)"
      return out
    end
    if r["kind"] == "E" then v["expectError"] = .true
    else v["expected"] = r["value"]~x2c
    order~vectors~append(v)
  end
  order~oracleSeconds = run["seconds"]
  if kind = "optimise" then if order~oracleSeconds < self~MIN_OPTIMISE_SECONDS then do
    out["error"] = "the original runs these inputs in" order~oracleSeconds "s: too fast to measure an improvement; supply heavier inputs (at least" self~MIN_OPTIMISE_SECONDS "s)"
    return out
  end
  guard on
  orders[order~orderId] = order
  self~persist(order)
  log~info(self, "post", "order" order~orderId "kind" kind "from" account "routines" order~routines~makeString("L", ",") "vectors" order~vectors~items "oracle" order~oracleSeconds "s")
  out["ok"] = .CaptchaJson~flag(.true)
  out["order"] = order~orderId
  out["vectors"] = order~vectors~items
  out["oracleSeconds"] = order~oracleSeconds
  return out

::method addInputs private
  use strict arg order, probe, text, expectError
  if text == .nil then return ""
  do line over text~makeArray("0a"x)
    line = line~strip
    if line = "" then iterate
    if line~words = 2 then parse var line name hex
    else do
      name = order~routines[1]
      hex = line
    end
    if order~routines~index(name) == .nil then do
      found = .false
      do known over order~routines
        if known~upper = name~upper then found = .true
      end
      if \found then return "input names unknown routine" name
    end
    if \hex~datatype("X") then return "input is not hexadecimal:" hex~left(40)
    if expectError then probe~addErrorVector(name, hex~x2c)
    else probe~addVector(name, hex~x2c, "")
  end
  return ""

::method persist private
  expose root
  use strict arg order
  dir = root || "/" || order~orderId
  call SysMkDir dir
  nl = "0a"x
  t = "order:" order~orderId || nl || "account:" order~account || nl || "kind:" order~kind || nl
  t ||= "status:" order~status || nl || "routines:" order~routines~makeString("L", ",") || nl
  t ||= "vectors:" order~vectors~items || nl || "oracleSeconds:" order~oracleSeconds || nl
  t ||= "solutions:" order~solutions~items || nl || "--- instructions" || nl || order~instructions || nl
  self~put(dir || "/ORDER.txt", t)
  if order~source \= "" then self~put(dir || "/original.rex", order~source)
  if order~data \= "" then self~put(dir || "/DATA.txt", order~data)
  return .true

::method put private
  use strict arg path, text
  s = .stream~new(path)
  s~open("write replace")
  s~charout(text)
  s~close
  return .true

/* Oldest open checkable order not posted by this account, or .nil.
 * A poster is never issued its own order (found by Muse, 14 Dec 2026). */
::method take
  expose orders
  use strict arg forAccount = ""
  best = .nil
  do order over orders~allItems
    if order~status \= "open" then iterate
    if \order~checkable then iterate
    if order~account = forAccount then iterate
    if best == .nil then best = order
    else if order~createdAt < best~createdAt then best = order
  end
  return best

::method openCount
  expose orders
  use strict arg forAccount = ""
  n = 0
  do order over orders~allItems
    if order~account = forAccount then iterate
    if order~status = "open" then if order~checkable then n += 1
  end
  return n

::method order
  expose orders
  use strict arg orderId
  return orders[orderId]

::method fulfil
  expose root log
  use strict arg orderId, model, source, digest, seconds
  order = self~order(orderId)
  if order == .nil then return .false
  s = .directory~new
  s["model"] = model
  s["sha256"] = digest
  s["seconds"] = seconds
  s["source"] = source
  s["at"] = .DateTime~new~toTimeZone(0)~isoDate || "Z"
  order~solutions~append(s)
  order~status = "fulfilled"
  self~put(root || "/" || orderId || "/solution-" || order~solutions~items || ".rex", source)
  self~persist(order)
  log~info(self, "fulfil", "order" orderId "fulfilled by" model "sha256" digest~left(16) "jail seconds" seconds "(original" order~oracleSeconds || ")")
  return .true

/* Analysis answers: kept for the requester, never a token. */
::method answer
  expose root log
  use strict arg orderId, model, text
  out = .directory~new
  out["ok"] = .CaptchaJson~flag(.false)
  order = self~order(orderId)
  if order == .nil then do
    out["error"] = "unknown order"
    return out
  end
  if order~kind \= "analysis" then do
    out["error"] = "only analysis orders take free-text answers; code orders are solved through the LLM lane"
    return out
  end
  if text~length > 262144 then do
    out["error"] = "answer larger than 256 KB"
    return out
  end
  s = .directory~new
  s["model"] = model
  s["source"] = text
  s["at"] = .DateTime~new~toTimeZone(0)~isoDate || "Z"
  order~solutions~append(s)
  order~status = "answered"
  self~put(root || "/" || orderId || "/answer-" || order~solutions~items || ".txt", text)
  self~persist(order)
  log~info(self, "answer", "analysis order" orderId "answered by" model "(no token: not machine-judgeable)")
  out["ok"] = .CaptchaJson~flag(.true)
  out["note"] = "answer passed to the requester for review; analysis answers do not admit"
  return out

/* Requester view: only the posting account sees solutions. */
::method result
  use strict arg orderId, account
  out = .directory~new
  order = self~order(orderId)
  if order == .nil then do
    out["error"] = "unknown order"
    return out
  end
  if order~account \= account then do
    out["error"] = "only the requesting account can read results"
    return out
  end
  out["order"] = orderId
  out["kind"] = order~kind
  out["status"] = order~status
  out["oracleSeconds"] = order~oracleSeconds
  out["solutions"] = order~solutions
  return out

::method listOpen
  expose orders
  list = .array~new
  do order over orders~allItems
    if order~status \= "open" then iterate
    d = .directory~new
    d["order"] = order~orderId
    d["kind"] = order~kind
    d["admits"] = .CaptchaJson~flag(order~checkable)
    d["instructions"] = order~instructions~left(min(200, order~instructions~length))
    list~append(d)
  end
  return list


/* The task family that turns the oldest open order into a CAPTCHA task. */
::class CaptchaWorkOrderFamily public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2026-12-14"
::constant OPTIMISE_FACTOR 0.8

::method init
  expose desk
  use strict arg desk

::method familyId
  return "order"

::method describe
  return "requester work order: restructure, optimise or bounds-check a posted routine"

::method generate
  expose desk
  use strict arg stream, tag, task
  order = desk~take(task~account)
  if order == .nil then return .nil
  task~orderId = order~orderId
  do name over order~routines
    task~routines~append(name)
  end
  do v over order~vectors
    task~vectors~append(v)
  end
  p = task~parameters
  p["order"] = order~orderId
  p["kind"] = order~kind
  nl = "0a"x
  s = "Work order" order~orderId "(" || order~kind || ") posted by another user's agent." || nl
  select
    when order~kind = "restructure" then s ||= "Restructure the code. The routines" order~routines~makeString("L", ", ") "must keep their names and give exactly the same result for every input." || nl
    when order~kind = "optimise" then do
      task~timeLimitSeconds = format(order~oracleSeconds * self~OPTIMISE_FACTOR, , 3)
      task~timeFactor = self~OPTIMISE_FACTOR
      task~oracleSource = order~source
      s ||= "Make it faster. Same names and exactly the same results; the hidden inputs must run in at most" task~timeLimitSeconds "s of jail CPU (the original takes" order~oracleSeconds "s)." || nl
    end
    otherwise s ||= "Add correct bounds checking. Invalid inputs must raise an error (for example raise syntax 88.900); valid inputs must give exactly the original results." || nl
  end
  s ||= "Requester's instructions:" || nl || order~instructions || nl
  s ||= "Original source:" || nl || order~source || nl
  shown = 0
  do v over order~vectors
    if shown = 2 then leave
    if v["expectError"] then iterate
    s ||= "Example:" v["routine"] || "(" || self~clip(v["input"]) || ") gives" self~clip(v["expected"]) || nl
    shown += 1
  end
  task~spec = s
  return task

::method clip private
  use strict arg data
  if data~length <= 32 then return .CaptchaTaskFamilyUtil~showHex(data)
  return .CaptchaTaskFamilyUtil~showHex(data~left(32)) "... (" || data~length "bytes)"

/* SlamDecision.cls -- the SLAM decision engine: a state and typed questions
 * in; one answer per question with a probability for every option, a
 * HANG_ON flag with its reason, and the evidence, out.
 *
 *  Architecture: Tom Dyer (SLAM as a typed decision engine; answers from
 *                concepts bound to their definitions, never from option
 *                labels; HANG_ON is separate from the answer and never
 *                replaces it)
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-21
 *
 *  SlamDecider       decide(state, questions): picks the skill whose
 *                    world the state describes, reads the state once, then
 *                    answers every question against that one reading.
 *  HomeQuestions     reads each question's instruction into a form
 *                    (resolution, membership, outcome, state read, post
 *                    state) and each option into concepts, then picks.
 *  The options' keys are opaque and never read; only the descriptions are.
 *  A question SLAM cannot read gets an even spread and HANG_ON OUTSIDE.
 *
 *  Answer (a Directory): type "choice", choice (option key), probabilities
 *  (key -> number), plus hang_on (reason code or "") and evidence.
 *  HANG_ON codes: AMBIGUOUS, NO_REFERENT, CONFLICT, OUTSIDE,
 *  BELOW_THRESHOLD.
 */

::requires "HomeSkill.cls"
::requires "ToolSkill.cls"
::requires "HomeClaims.cls"
::requires "CausalAnswer.cls"
::requires "ChessSkill.cls"
::requires "PyInterp.cls"
::requires "rxmath" library
::requires "SlamDecisionLog.cls"

::class SlamDecider public
::constant module_version "0.3"
::constant module_lastChanged "2026-12-21"
::constant SURE 0.97        -- probability on a computed answer
::constant UNSURE 0.80      -- probability when the reading left words unread
::attribute vocab get
::attribute logging get

::method init
  expose vocab logging
  use strict arg vocabFile, logging = .nil
  vocab = .HomeVocabulary~new(vocabFile)

::method decide
  expose vocab logging
  use strict arg state, questions
  log = .nil
  if logging \== .nil then log = logging~loggerFor(self, "DECIDE")
  answers = .directory~new
  out = .directory~new
  out["answers"] = answers
  out["hang_on"] = ""
  out["evidence"] = .array~new
  if .ToolWorld~applies(state) then return self~decideTool(state, questions, log)
  if .ChessSearch~applies(state) then return self~decideChess(state, questions, log)
  if self~isPython(state) then return self~decidePython(state, questions, log)
  if \self~isHome(state) then do
    if self~causalText(questions) then return self~decideCausal(questions, log)
    do q over questions~allIndexes
      answers[q] = .SlamDecider~spread(questions[q], "OUTSIDE", "no skill reads this state")
    end
    out["hang_on"] = "OUTSIDE"
    if log \== .nil then log~log(.Log~INFO, "OUTSIDE: no skill reads this state;" questions~items "question(s) spread evenly")
    return out
  end
  reader = .HomeReader~new(vocab)
  plan = reader~read(state)
  world = .HomeWorld~new(state, plan)
  sure = self~SURE
  if plan["unread"]~items > 0 then sure = self~UNSURE
  out["evidence"] = reader~notes
  if plan["unread"]~items > 0 then out["evidence"]~append("unread:" plan["unread"]~makeString("L", " "))
  if world~status = "clarify" then out["hang_on"] = plan["reason"]
  else if plan["unread"]~items > 0 then out["hang_on"] = "BELOW_THRESHOLD"
  hq = .HomeQuestions~new(state, plan, world, sure)
  do q over questions~allIndexes
    a = hq~answer(questions[q])
    /* a question kind HomeQuestions has no form for: read each option as a
       claim about the outcome; the one true claim is the answer */
    if a["hang_on"] = "OUTSIDE" then do
      claims = .HomeClaims~new(state, plan, world, questions[q]["instructions"]~string)
      k = claims~choose(questions[q]["criteria"])
      if k \== "" then a = self~pickKey(questions[q]["criteria"], k, sure, "claim judged true: " || questions[q]["criteria"][k])
    end
    answers[q] = a
    if a["hang_on"] \= "" & out["hang_on"] = "" then out["hang_on"] = a["hang_on"]
  end
  if log \== .nil then log~log(.Log~INFO, "home:" world~status "targets" world~targets~makeString("L", " ") "changed" world~changed~items "hang_on" out["hang_on"] "|" state["request"])
  return out

/* the Tool skill: one decision for the state; each question's options
   read into forms; the option that says the decision is chosen */
::method decideTool
  use strict arg state, questions, log
  out = .directory~new
  answers = .directory~new
  out["answers"] = answers
  world = .ToolWorld~new(state)
  d = .ToolDecision~new(world)
  out["evidence"] = .array~of("tool decision:" d~form["kind"] d~why)
  out["hang_on"] = ""
  do q over questions~allIndexes
    crit = questions[q]["criteria"]
    hits = .array~new
    do k over crit~allIndexes~sort
      if d~matches(crit[k]) then hits~append(k)
    end
    if hits~items = 0 then do
      answers[q] = .SlamDecider~spread(questions[q], "OUTSIDE", "no option says the decision:" d~form["kind"] d~why)
      out["hang_on"] = "OUTSIDE"
      iterate
    end
    a = self~pickKey(crit, hits[1], self~SURE, d~why)
    if hits~items > 1 then do
      a["hang_on"] = "AMBIGUOUS"; out["hang_on"] = "AMBIGUOUS"
    end
    answers[q] = a
  end
  if log \== .nil then log~log(.Log~INFO, "tool:" d~form["kind"] d~why "| hang_on" out["hang_on"])
  return out

/* the Chess skill: SLAM's own search picks the move; the probabilities
   are a softmax over the root scores (100 centipawns per unit) */
::method decideChess
  use strict arg state, questions, log
  out = .directory~new
  answers = .directory~new
  out["answers"] = answers
  out["hang_on"] = ""
  out["evidence"] = .array~new
  do q over questions~allIndexes
    crit = questions[q]["criteria"]
    c = .ChessSearch~new
    m = c~choose(state["fen"], crit~allIndexes, 600, 3)
    if m = "" then do
      answers[q] = .SlamDecider~spread(questions[q], "OUTSIDE", "no move searched")
      out["hang_on"] = "OUTSIDE"
      iterate
    end
    sc = c~scores
    top = sc[m]
    low = top
    do k over sc~allIndexes; low = min(low, sc[k]); end
    probs = .directory~new; total = 0
    do k over crit~allIndexes
      v = low
      if sc~hasIndex(k) then v = sc[k]
      e = rxCalcExp((max(v, top - 2000) - top) / 100)
      probs[k] = e; total = total + e
    end
    do k over probs~allIndexes; probs[k] = probs[k] / total; end
    a = .directory~new
    a["type"] = "choice"; a["choice"] = m; a["probabilities"] = probs
    a["hang_on"] = ""
    a["evidence"] = "search depth" c~depthDone || "," c~nodes "nodes, score" top
    answers[q] = a
    out["evidence"]~append("chess:" m "depth" c~depthDone "score" top)
  end
  if log \== .nil then log~log(.Log~INFO, "chess:" out["evidence"][1])
  return out

::method isPython
  use strict arg state
  if \state~isA(.Directory) then return .false
  return state~hasIndex("code") & state~hasIndex("input")

/* the Python skill: SLAM's own evaluator runs f(input); the option whose
   literal is the value is chosen (its repr first, else Python equality).
   Code the evaluator cannot run, or a value no option holds: OUTSIDE. */
::method decidePython
  use strict arg state, questions, log
  out = .directory~new
  answers = .directory~new
  out["answers"] = answers
  out["hang_on"] = ""
  out["evidence"] = .array~new
  value = .nil; why = ""
  signal on syntax name cannot
  interp = .PyInterp~new
  value = interp~run(state["code"], state["input"])
  signal off syntax
  rep = .PyOps~repr(value)
  why = "evaluated f(" || state["input"]~left(min(40, state["input"]~length)) || ") =" rep~left(min(60, rep~length)) "in" interp~steps "steps"
  signal ready
cannot:
  co = condition("O")
  why = "not evaluated:"
  if co~hasIndex("ADDITIONAL") then if co["ADDITIONAL"]~isA(.Array) then if co["ADDITIONAL"]~items > 0 then why = why co["ADDITIONAL"][1]~string
  value = .nil
ready:
  out["evidence"]~append("python:" why)
  do q over questions~allIndexes
    crit = questions[q]["criteria"]
    if value == .nil then do
      answers[q] = .SlamDecider~spread(questions[q], "OUTSIDE", why)
      out["hang_on"] = "OUTSIDE"
      iterate
    end
    hits = .array~new
    do k over crit~allIndexes~sort
      if crit[k] == rep then hits~append(k)
    end
    if hits~items = 0 then do k over crit~allIndexes~sort
      if self~pyEquals(value, crit[k]) then hits~append(k)
    end
    if hits~items \= 1 then do
      code = "OUTSIDE"
      if hits~items > 1 then code = "AMBIGUOUS"
      answers[q] = .SlamDecider~spread(questions[q], code, why "| options holding it:" hits~items)
      out["hang_on"] = code
      iterate
    end
    a = self~pickKey(crit, hits[1], self~SURE, why)
    answers[q] = a
  end
  if log \== .nil then log~log(.Log~INFO, out["evidence"][1] "| hang_on" out["hang_on"])
  return out

::method pyEquals
  use strict arg value, literal
  signal on syntax name no
  v = .PyInterp~new~eval(.PyParser~parseExpression(literal), .PyEnv~new)
  return .PyOps~eq(value, v)
no:
  return .false

::method causalText
  use strict arg questions
  do q over questions~allIndexes
    t = questions[q]["instructions"]
    if t~isA(.String) then if .CausalAnswer~applies(t) then return .true
  end
  return .false

/* the Causal skill: yes / no options, computed */
::method decideCausal
  use strict arg questions, log
  out = .directory~new
  answers = .directory~new
  out["answers"] = answers
  out["hang_on"] = ""
  out["evidence"] = .array~new
  do q over questions~allIndexes
    crit = questions[q]["criteria"]
    c = .CausalAnswer~new(questions[q]["instructions"])
    out["evidence"]~append("causal:" c~reader~question["kind"] c~why)
    yesKey = .nil; noKey = .nil
    do k over crit~allIndexes
      w = crit[k]~lower~strip
      if w = "yes" then yesKey = k
      if w = "no" then noKey = k
    end
    if c~yes == .nil | yesKey == .nil | noKey == .nil then do
      answers[q] = .SlamDecider~spread(questions[q], "OUTSIDE", c~why)
      out["hang_on"] = "OUTSIDE"
      iterate
    end
    key = noKey
    if c~yes then key = yesKey
    p = self~SURE
    if c~hangOn <> "" then p = self~UNSURE
    a = self~pickKey(crit, key, p, c~why)
    a["hang_on"] = c~hangOn
    if c~hangOn <> "" & out["hang_on"] = "" then out["hang_on"] = c~hangOn
    answers[q] = a
  end
  if log \== .nil then log~log(.Log~INFO, "causal:" out["evidence"][1] "| hang_on" out["hang_on"])
  return out

::method pickKey
  use strict arg crit, key, p, why
  keys = crit~allIndexes
  probs = .directory~new
  rest = (1 - p) / max(1, keys~items - 1)
  do k over keys
    if k = key then probs[k] = p
    else probs[k] = rest
  end
  a = .directory~new
  a["type"] = "choice"; a["choice"] = key; a["probabilities"] = probs
  a["hang_on"] = ""; a["evidence"] = why
  return a

::method isHome
  use strict arg state
  if \state~isA(.Directory) then return .false
  return state~hasIndex("devices") & state~hasIndex("request") & state~hasIndex("policy")

/* an even spread over the options: SLAM cannot read this */
::method spread class
  use strict arg question, code, why
  crit = question["criteria"]
  keys = crit~allIndexes~sort
  p = .directory~new
  do k over keys
    p[k] = 1 / keys~items
  end
  a = .directory~new
  a["type"] = "choice"
  a["choice"] = keys[1]
  a["probabilities"] = p
  a["hang_on"] = code
  a["evidence"] = why
  return a


::class HomeQuestions public
::constant module_version "0.3"
::constant module_lastChanged "2026-12-21"
::attribute state get
::attribute plan get
::attribute world get

::method init
  expose state plan world sure
  use strict arg state, plan, world, sure

::method answer
  expose world
  use strict arg question
  text = question["instructions"]
  if \text~isA(.String) then text = text~string
  low = text~lower
  crit = question["criteria"]
  select
    when low~pos("target set") > 0 | low~pos("justified") > 0 then return self~membership(low, crit)
    when low~pos("how should") > 0 | low~pos("handle the request") > 0 then return self~resolution(crit)
    when low~pos("immediately after") > 0 then return self~post(low, crit)
    when low~pos("outcome") > 0 then return self~outcome(crit)
    when low~pos("before handling") > 0 | low~pos("listed") > 0 then return self~stateRead(crit)
    otherwise return .SlamDecider~spread(question, "OUTSIDE", "question not read:" text)
  end

/* pick one key: the chosen one gets p, the rest share what is left */
::method pick
  expose sure
  use strict arg crit, key, why, p = (sure)
  keys = crit~allIndexes
  probs = .directory~new
  if key == .nil then do
    do k over keys
      probs[k] = 1 / keys~items
    end
    a = .directory~new
    a["type"] = "choice"; a["choice"] = keys~sort[1]; a["probabilities"] = probs
    a["hang_on"] = "OUTSIDE"; a["evidence"] = "no option matched:" why
    return a
  end
  rest = (1 - p) / max(1, keys~items - 1)
  do k over keys
    if k = key then probs[k] = p
    else probs[k] = rest
  end
  a = .directory~new
  a["type"] = "choice"; a["choice"] = key; a["probabilities"] = probs
  a["hang_on"] = ""; a["evidence"] = why
  return a

/* the device id a sentence names */
::method idIn
  expose state
  use strict arg low
  best = ""
  do d over state["devices"]
    id = d["id"]~lower
    if low~pos(id) > 0 & id~length > best~length then best = d["id"]
  end
  return best

::method membership
  expose world
  use strict arg low, crit
  id = self~idIn(low)
  inSet = world~targets~hasItem(id)
  yesKey = .nil; noKey = .nil
  do k over crit~allIndexes
    w = crit[k]~lower~strip~word(1)~strip(, ",")
    if w = "yes" | w = "true" then yesKey = k
    if w = "no" | w = "false" then noKey = k
  end
  if inSet then return self~pick(crit, yesKey, id "is in the target set")
  return self~pick(crit, noKey, id "is not in the target set")

/* each status is a set of concepts the option text must carry */
::method resolution
  expose world
  use strict arg crit
  want = world~status
  best = .nil; bestScore = 0
  do k over crit~allIndexes
    s = self~statusOf(crit[k]~lower)
    if s = want then do; best = k; leave; end
  end
  return self~pick(crit, best, "status" want)

::method statusOf
  use strict arg t
  select
    when t~pos("clarif") > 0 | t~pos("ask") > 0 then return "clarify"
    when t~pos("already") > 0 | (t~pos("no change") > 0 & t~pos("satisf") > 0) then return "no_change"
    when t~pos("unsupported") > 0 | t~pos("reject") > 0 then return "unsupported"
    when t~pos("block") > 0 | t~pos("policy") > 0 then return "blocked"
    when t~pos("rule") > 0 | t~pos("automation") > 0 then return "rule"
    when t~pos("schedule") > 0 | t~pos("later") > 0 then return "schedule"
    when t~pos("query") > 0 | t~pos("answer") > 0 then return "query"
    when t~pos("available part") > 0 | t~pos("partial") > 0 | t~pos("parts") > 0 then return "execute_partial"
    when t~pos("execute") > 0 | t~pos("carry out") > 0 | t~pos("do it") > 0 then return "execute"
    otherwise return ""
  end

::method outcome
  expose world
  use strict arg crit
  st = world~status
  forms = world~outcomeForms
  best = .nil
  do k over crit~allIndexes
    t = crit[k]~lower
    select
      when st = "schedule" then if t~pos("schedule") > 0 then best = k
      when st = "rule" then if t~pos("rule") > 0 | t~pos("automation") > 0 then best = k
      when forms~items = 0 then if t~pos("no device") > 0 | t~pos("no change") > 0 | t~pos("nothing") > 0 then best = k
      otherwise do
        parts = t~makeArray(";")
        if parts~items <> forms~items then iterate
        ok = .true
        do i = 1 to parts~items
          if parts[i]~space <> forms[i]~lower~space then ok = .false
        end
        if ok then best = k
      end
    end
    if best \== .nil then leave
  end
  if forms~items = 0 then why = "outcome:" st "with no property change"
  else why = "outcome:" forms~makeString("L", "; ")
  return self~pick(crit, best, why)

/* "id.prop is value": true in the state as listed before handling */
::method stateRead
  expose world
  use strict arg crit
  best = .nil; notListed = .nil
  do k over crit~allIndexes
    t = crit[k]~strip
    if t~lower~pos("not listed") > 0 then do; notListed = k; iterate; end
    parse var t id "." prop " is " val
    val = val~strip~strip(, '"')
    d = world~original[id~strip]
    if d == .nil then iterate
    if \d~hasIndex(prop~strip) then iterate
    if d[prop~strip] = val then best = k
  end
  if best == .nil then best = notListed
  return self~pick(crit, best, "state as listed")

/* "Immediately after correct handling, what is P for D?" */
::method post
  expose world
  use strict arg low, crit
  id = self~idIn(low)
  parse var low . "what is " prop " for " .
  prop = prop~strip
  d = world~final[id]
  best = .nil; na = .nil
  if d \== .nil then do
    if d~hasIndex(prop) then v = d[prop]
    else v = .nil
  end
  else v = .nil
  do k over crit~allIndexes
    t = crit[k]~strip~strip(, '"')~lower
    if t~pos("not applicable") > 0 | t~pos("not listed") > 0 then do; na = k; iterate; end
    if v \== .nil then if t = v~lower then best = k
  end
  if best == .nil then best = na
  if v == .nil then v = "not applicable"
  return self~pick(crit, best, id || "." || prop "is" v "after handling")

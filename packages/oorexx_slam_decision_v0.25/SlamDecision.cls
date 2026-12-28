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
 *  HANG_ON codes: AMBIGUOUS, NO_REFERENT, CONFLICT, OUTSIDE, CLARIFY (the
 *  measures sector: clarify lists the questions to answer first),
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
::requires "SlamSectors.cls"
::requires "EngSkill.cls"
::requires "ShellSkill.cls"
::requires "RouteWorkSpec.cls"
::requires "RepairSectors.cls"
::requires "PsSkill.cls"
::requires "GsmTyped.cls"
::requires "DateReader.cls"

::class SlamDecider public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"
::constant SURE 0.97        -- probability on a computed answer
::constant UNSURE 0.80      -- probability when the reading left words unread
::attribute vocab get
::attribute logging get

::method init
  expose vocab logging
  use strict arg vocabFile, logging = .nil
  vocab = .HomeVocabulary~new(vocabFile)

/* model: a name from SlamSectors (default slam-decision, which routes by
   the shape of the state). A sector answers only what it reads; a state
   another sector reads gets hang_on OUTSIDE, naming that sector. */
/* the answer has sector: which skill read the state, "none" when no skill did */
::method decide
  expose vocab logging
  use strict arg state, questions, model = "slam-decision"
  log = .nil
  if logging \== .nil then log = logging~loggerFor(self, "DECIDE")
  sec = .SlamSectors~lookup(model)
  if sec == .nil then raise syntax 93.900 array("unknown model:" model)
  if sec["status"] \== "served" then raise syntax 93.900 array("sector not served yet:" model)
  if sec["skill"] == "auto" then return self~decideAuto(state, questions, log)
  reads = self~reads(state, questions)
  key = reads~word(1)
  fits = (key == sec["skill"])
  /* a plain question sent to the dates sector by name is read there */
  if key == "word" & sec["skill"] == "date" then do; key = "date"; fits = .true; end
  if fits, key == "eng", sec["sectors"] \== "" then fits = (wordpos(sec["sectors"], reads) > 1)
  if fits, key == "shell", sec["sectors"] \== "" then fits = (wordpos(sec["sectors"], reads) > 1)
  /* PowerShell is not a Linux shell: only the Windows sector reads it */
  if fits, key == "shell", wordpos("windows", reads) > 0 then fits = (sec["sectors"] == "windows")
  if fits then do
    if key == "eng" then return self~decideEng(state, questions, sec["sectors"], log)
    if key == "shell" then return self~decideShell(state, questions, log)
    if key == "route" then return self~decideRoute(state, questions, log)
    if key == "repair" then return self~decideRepair(state, questions, log)
    if key == "word" then return self~decideWord(state, questions, log)
    if key == "date" then return self~decideDate(state, questions, log)
    return self~decideAuto(state, questions, log)
  end
  why = "Outside this sector: no sector reads this question"
  if key \== "" then do
    name = .SlamSectors~title(key)
    if key == "eng" then name = reads~subword(2)~word(1)
    if key == "shell" then do
      name = "Linux shell"
      if wordpos("suse", reads) > 0 then name = "SUSE"
      if wordpos("debian", reads) > 0 then name = "Debian"
      if wordpos("windows", reads) > 0 then name = "Windows PowerShell"
    end
    art = "a"
    if pos(name~left(1)~lower, "aeiou") > 0 then art = "an"
    why = "Outside this sector: this is" art name "question"
  end
  out = .directory~new; out["sector"] = "none"; answers = .directory~new
  out["answers"] = answers; out["hang_on"] = "OUTSIDE"; out["evidence"] = .array~of(model || ":" why)
  do q over questions~allIndexes
    answers[q] = .SlamDecider~spread(questions[q], "OUTSIDE", why)
  end
  if log \== .nil then log~log(.Log~INFO, model why)
  return out

/* which skill reads this state: "home", "tool", "chess", "python", "causal",
   "eng <sectors of the laws that answer it>", or "" */
::method reads
  use strict arg state, questions
  if self~isRepair(state) then return "repair"
  if self~isShell(state) then do
    if .PsSkill~isPowerShell(state["context"]~string) then return "shell windows"
    w = .ShellWorld~fromContext(state["context"]~string)
    return ("shell" w~distro)~strip
  end
  if .ToolWorld~applies(state) then return "tool"
  if .ChessSearch~applies(state) then return "chess"
  if self~isPython(state) then return "python"
  if self~isHome(state) then return "home"
  if self~isRoute(state, questions) then return "route"
  if self~causalText(questions) then return "causal"
  if self~isEng(state) then do
    if .DateReader~new~applies(state["question"]) then return "date"
    eng = self~engineering
    o = eng~solve(state["question"])
    if o["construct"] == .nil then return "word"
    return ("eng" o["construct"]~law~sectors)~strip
  end
  return ""

/* a request about a shell: the context describes a shell session */
::method powershellSector
  expose psk
  if var("psk") then if psk \== .nil then return psk
  psk = .PsSkill~new(filespec("location", .context~package~name) || "ps_intents.src")
  return psk

::method isShell
  use strict arg state
  if \state~isA(.Directory) then return .false
  if \(state~hasIndex("request") & state~hasIndex("context")) then return .false
  c = state["context"]~string~lower
  if c~pos("available tools") > 0 then return .false
  words = c~translate("  ", ",.")
  if c~pos("shell is bash") > 0 | c~pos("working directory is") > 0 | wordpos("bash", words) > 0 then return .true
  if c~pos("powershell") > 0 | wordpos("windows", words) > 0 then return .true
  /* a Mac or zsh session */
  return wordpos("zsh", words) > 0 | wordpos("macos", words) > 0 | c~pos("current directory") > 0

::method shellSector
  expose shell
  if var("shell") then if shell \== .nil then return shell
  here = filespec("location", .context~package~name)
  shell = .ShellSkill~new(here || "shell_intents.src")
  return shell

/* the shell sectors: SLAM's virtual bash on a virtual computer */
::method decideShell
  use strict arg state, questions, log
  out = .directory~new; out["sector"] = "shell"; answers = .directory~new
  out["answers"] = answers; out["hang_on"] = ""; out["evidence"] = .array~new
  sk = self~shellSector
  /* a Windows PowerShell context goes to the virtual Windows PC */
  if .PsSkill~isPowerShell(state["context"]~string) then sk = self~powershellSector
  do q over questions~allIndexes
    crit = questions[q]["criteria"]
    keys = crit~allIndexes~sort
    row = .directory~new
    row["question"] = questions[q]~at("instructions")~string
    if state~hasIndex("question") then row["question"] = state["question"]
    row["request"] = state["request"]; row["context"] = state["context"]
    opts = .array~new
    do k over keys; opts~append(crit[k]); end
    row["options"] = opts
    d = sk~decide(row)
    out["evidence"]~append("shell:" d["why"])
    if d["pick"] = 0 then do
      answers[q] = .SlamDecider~spread(questions[q], d["code"], d["why"])
      out["hang_on"] = d["code"]
      iterate
    end
    answers[q] = self~pickKey(crit, keys[d["pick"]], self~SURE, d["why"])
  end
  if log \== .nil then log~log(.Log~INFO, "shell: hang_on" out["hang_on"] "|" out["evidence"]~at(1)~string~left(120))
  return out

/* a routing question: the state is a request (text or chat messages) and
   nothing else SLAM reads, and the question asks which route or model
   answers it (NVIDIA's routing cookbook shape) */
::method isRoute
  use strict arg state, questions
  if \state~isA(.Directory) then return .false
  if \(state~hasIndex("request") | state~hasIndex("messages")) then return .false
  do k over .array~of("context", "devices", "question", "policy")
    if state~hasIndex(k) then return .false
  end
  do q over questions~allIndexes
    i = .RouteKinds~norm(questions[q]~at("instructions")~string)
    if i~pos(" route ") = 0 & i~pos(" which model ") = 0 & i~pos(" answer this request ") = 0 then return .false
  end
  return .true

::method routing
  expose route
  if var("route") then if route \== .nil then return route
  here = filespec("location", .context~package~name)
  route = .RouteSkill~new(here || "route_kinds.src", here || "gate_manifest.src")
  return route

/* the routing sector: read the request and the route descriptions into
   kinds, pick, then gate the pick against the server behind it */
::method decideRoute
  use strict arg state, questions, log
  out = .directory~new; out["sector"] = "route"; answers = .directory~new
  out["answers"] = answers; out["hang_on"] = ""; out["evidence"] = .array~new
  rs = self~routing
  do q over questions~allIndexes
    d = rs~decide(state, questions[q])
    p = self~SURE
    if d["code"] \== "" then do
      p = self~UNSURE
      out["hang_on"] = d["code"]
    end
    a = self~pickKey(questions[q]["criteria"], d["pick"], p, d["why"])
    a["hang_on"] = d["code"]
    /* the same reading as Cornerman's work specification (CmProviderRouter's names) */
    a["work_spec"] = .RouteWorkSpec~from(d["needs"], rs~kinds)
    if d["gate"] \== .nil then do
      g = .directory~new
      do k over d["gate"]~allIndexes
        o = d["gate"][k]
        gd = .directory~new
        gd["state"] = o["state"]; gd["server"] = o["deploy"]; gd["reasons"] = o["reasons"]
        g[k] = gd
      end
      a["gate"] = g
    end
    answers[q] = a
    out["evidence"]~append("route:" d["why"])
  end
  if log \== .nil then log~log(.Log~INFO, "route: hang_on" out["hang_on"] "|" out["evidence"]~at(1)~string~left(120))
  return out

/* a repair question: the state is a format and a text */
::method isRepair
  use strict arg state
  if \state~isA(.Directory) then return .false
  if \(state~hasIndex("format") & state~hasIndex("text")) then return .false
  f = state["format"]~string~lower
  return wordpos(f, .RepairSectors~formats) > 0 | wordpos(.CodeRepair~family(f), "python brace") > 0

/* the repair sector: SLAM repairs the text, then answers. A question about
   validity is answered yes or no; otherwise the option that means the same
   as SLAM's repair is the answer (compared by meaning, not spelling). */
::method decideRepair
  use strict arg state, questions, log
  out = .directory~new; out["sector"] = "repair"; answers = .directory~new
  out["answers"] = answers; out["hang_on"] = ""; out["evidence"] = .array~new
  fmt = state["format"]~string~lower
  r = .RepairSectors~repair(fmt, state["text"]~string)
  codes = .array~new
  do e over r["edits"]
    codes~append(e["code"])
  end
  why = "repair" fmt || ":" r["edits"]~items "edit(s)" codes~makeString("L", " ") "| hang_on" r["hang_on"]
  out["evidence"]~append(why)
  do q over questions~allIndexes
    crit = questions[q]["criteria"]
    keys = crit~allIndexes~sort
    ins = questions[q]~at("instructions")~string~lower
    pick = ""
    if ins~pos("valid") > 0 | ins~pos("well-formed") > 0 | ins~pos("correct as") > 0 then do
      want = "no"
      if r["valid"] = 1 then want = "yes"
      do k over keys
        if crit[k]~string~strip~lower~left(want~length) == want then pick = k
      end
    end
    else do
      do k over keys
        if .RepairSame~same(fmt, crit[k]~string, r["text"]) then do
          pick = k
          leave
        end
      end
    end
    if pick == "" then do
      answers[q] = .SlamDecider~spread(questions[q], "NO_REFERENT", "no option is the repair:" why)
      out["hang_on"] = "NO_REFERENT"
      iterate
    end
    p = self~SURE
    if r["hang_on"] \== "" then do
      p = self~UNSURE
      out["hang_on"] = r["hang_on"]
    end
    a = self~pickKey(crit, pick, p, why)
    a["hang_on"] = r["hang_on"]
    answers[q] = a
  end
  if log \== .nil then log~log(.Log~INFO, why)
  return out

::method isEng
  use strict arg state
  if \state~isA(.Directory) then return .false
  if \state~hasIndex("question") then return .false
  return state["question"]~isA(.String)

::method engineering
  expose eng
  if var("eng") then if eng \== .nil then return eng
  here = filespec("location", .context~package~name)
  eng = .EngSkill~new(here || "eng_laws.src")
  return eng

/* the engineering sector: build the construction from the question, run it,
   then pick the option the result agrees with */
::method decideEng
  use strict arg state, questions, sectors, log
  out = .directory~new; out["sector"] = "engineering"; answers = .directory~new
  out["answers"] = answers; out["hang_on"] = ""; out["evidence"] = .array~new
  eng = self~engineering
  text = state["question"]
  o = eng~solve(text, sectors)
  out["evidence"]~append("engineering:" o["status"] "|" o["why"])
  sig = eng~reader~read(text)["sigfigs"]
  do q over questions~allIndexes
    crit = questions[q]["criteria"]
    keys = crit~allIndexes~sort
    opts = .array~new
    do k over keys; opts~append(crit[k]); end
    c = eng~choose(o, opts, sig)
    if c["pick"] = 0 then do
      answers[q] = .SlamDecider~spread(questions[q], c["code"], c["why"])
      out["hang_on"] = c["code"]
      iterate
    end
    answers[q] = self~pickKey(crit, keys[c["pick"]], self~SURE, c["why"])
  end
  if log \== .nil then log~log(.Log~INFO, "engineering:" o["status"] "| hang_on" out["hang_on"] "|" o["why"])
  return out

/* the dates and times sector: the same four steps. state: question and, on
   a later call, responses. CONFLICT: a date that does not exist, a weekday
   that is not that date's, or a computed answer that is not offered. */
::method decideDate
  use strict arg state, questions, log
  out = .directory~new; out["sector"] = "dates"; answers = .directory~new
  out["answers"] = answers; out["hang_on"] = ""; out["evidence"] = .array~new
  resp = .directory~new
  if state~hasIndex("responses") then if state["responses"]~isA(.Directory) then do t over state["responses"]~allIndexes
    resp[t~string~lower] = state["responses"][t]~string
  end
  reader = .DateReader~new
  do q over questions~allIndexes
    crit = questions[q]["criteria"]
    keys = crit~allIndexes~sort
    opts = .array~new
    do k over keys; opts~append(crit[k]); end
    d = reader~choose(state["question"], opts, resp)
    if d["clarified"] \== "" then out["evidence"]~append("settled:" d["clarified"])
    do cv over d["caveats"]; out["evidence"]~append("caveat:" cv); end
    code = d["hang_on"]; why = d["why"]
    select
      when code == "CLARIFY" then out["clarify"] = d["clarify"]
      when code \== "" then nop
      when d["pick"] > 0 then why = d["computed"] "(" || d["computed_by"] || ")"
      when d["computed"] \== "" then do
        code = "CONFLICT"; why = "computed" d["computed"] "(" || d["computed_by"] || "); it is not one and only one of the options"
      end
      otherwise code = "OUTSIDE"
    end
    if code == "" then answers[q] = self~pickKey(crit, keys[d["pick"]], self~SURE, why)
    else do
      answers[q] = .SlamDecider~spread(questions[q], code, why)
      out["hang_on"] = code
    end
    out["evidence"]~append("dates:" why)
  end
  if log \== .nil then log~log(.Log~INFO, "dates: hang_on" out["hang_on"] "|" out["evidence"]~at(out["evidence"]~items)~string~left(120))
  return out

/* the measures and word-problem sector (Tom Dyer, 22 December 2026:
   Question, Clarify, Response, Answer). state: question (text) and, on a
   second call, responses (term -> choice). A unit that is not settled comes
   back as hang_on CLARIFY with clarify: each term, its question and its
   choices; nothing is calculated until they are answered. An answer read
   from the relations, the balance or the units alone is given as computed;
   one found by search is given with BELOW_THRESHOLD, as a guess. */
::method decideWord
  use strict arg state, questions, log
  out = .directory~new; out["sector"] = "measures"; answers = .directory~new
  out["answers"] = answers; out["hang_on"] = ""; out["evidence"] = .array~new
  text = state["question"]
  given = .directory~new
  if state~hasIndex("responses") then if state["responses"]~isA(.Directory) then given = state["responses"]
  reader = .GsmTyped~new
  do q over questions~allIndexes
    crit = questions[q]["criteria"]
    keys = crit~allIndexes~sort
    opts = .array~new
    do k over keys; opts~append(crit[k]); end
    resp = .directory~new
    do t over given~allIndexes; resp[t~string~lower] = given[t]~string; end
    d = reader~decide(text, opts, resp)
    if d["clarified"] \== .nil then if d["clarified"] \== "" then out["evidence"]~append("settled:" d["clarified"])
    do cv over d["caveats"]; out["evidence"]~append("caveat:" cv); end
    select
      when d["hang_on"] == "CLARIFY" then do
        out["hang_on"] = "CLARIFY"
        out["clarify"] = d["clarify"]
        answers[q] = .SlamDecider~spread(questions[q], "CLARIFY", d["why"])
      end
      when d["pick"] > 0 & wordpos(d["tier"], "A R L") > 0 then answers[q] = self~pickKey(crit, keys[d["pick"]], self~SURE, d["why"])
      when d["pick"] > 0 then do
        a = self~pickKey(crit, keys[d["pick"]], 0.6, "found by search, not computed:" d["why"])
        a["hang_on"] = "BELOW_THRESHOLD"
        answers[q] = a
        if out["hang_on"] == "" then out["hang_on"] = "BELOW_THRESHOLD"
      end
      when d["computed"] \== "" then do
        why = "computed" d["computed"] "(" || d["computed_by"] || "); it is not among the options"
        answers[q] = .SlamDecider~spread(questions[q], "CONFLICT", why)
        out["hang_on"] = "CONFLICT"
      end
      otherwise do
        answers[q] = .SlamDecider~spread(questions[q], "OUTSIDE", d["why"])
        if out["hang_on"] == "" then out["hang_on"] = "OUTSIDE"
      end
    end
    out["evidence"]~append("measures:" answers[q]["evidence"])
  end
  if log \== .nil then log~log(.Log~INFO, "measures: hang_on" out["hang_on"] "|" out["evidence"]~at(out["evidence"]~items)~string~left(120))
  return out

/* routes by the shape of the state: the board's own path */
::method decideAuto
  expose vocab logging
  use strict arg state, questions, log
  answers = .directory~new
  out = .directory~new; out["sector"] = "home"
  out["answers"] = answers
  out["hang_on"] = ""
  out["evidence"] = .array~new
  if self~isRepair(state) then return self~decideRepair(state, questions, log)
  if self~isShell(state) then return self~decideShell(state, questions, log)
  if .ToolWorld~applies(state) then return self~decideTool(state, questions, log)
  if .ChessSearch~applies(state) then return self~decideChess(state, questions, log)
  if self~isPython(state) then return self~decidePython(state, questions, log)
  if \self~isHome(state) then do
    if self~isRoute(state, questions) then return self~decideRoute(state, questions, log)
    if self~causalText(questions) then return self~decideCausal(questions, log)
    if self~isEng(state) then do
      kind = self~reads(state, questions)
      if kind == "word" then return self~decideWord(state, questions, log)
      if kind == "date" then return self~decideDate(state, questions, log)
      return self~decideEng(state, questions, "", log)
    end
    do q over questions~allIndexes
      answers[q] = .SlamDecider~spread(questions[q], "OUTSIDE", "no skill reads this state")
    end
    out["sector"] = "none"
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
  out = .directory~new; out["sector"] = "tools"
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
  out = .directory~new; out["sector"] = "chess"
  answers = .directory~new
  out["answers"] = answers
  out["hang_on"] = ""
  out["evidence"] = .array~new
  do q over questions~allIndexes
    crit = questions[q]["criteria"]
    c = .ChessSearch~new
    m = c~choose(state["fen"], crit~allIndexes)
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
  out = .directory~new; out["sector"] = "python"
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
  out = .directory~new; out["sector"] = "causal"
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
::constant module_version "0.25"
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

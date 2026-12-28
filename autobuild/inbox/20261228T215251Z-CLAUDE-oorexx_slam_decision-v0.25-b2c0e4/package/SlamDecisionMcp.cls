/* SlamDecisionMcp.cls -- the SLAM decision engine's broker, so any MCP
 * client reaches it through the estate's standard door.
 *
 *  Architecture: Tom Dyer (SLAM members reached through a standard: the
 *                front door's slam.api; a /v1/systemone door and an
 *                LLM-style API door sit on this same broker)
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-21
 *
 *  SlamDecisionBroker follows the broker contract of the estate's ooRexx MCP
 *  Project Service (oorexx_mcp_service_v0.2-dev9), as Boston Crab's
 *  BostonMcpBroker and Sleeper Hold's ShMcpBroker do: dispatch(operation,
 *  args, actorId) answers a WireUIResult (wire_ui_server_v0.17).
 *
 *  Tool (canonical name; operation in capitals):
 *    decision.decide   SLAMDECISION.DECIDE   state; questions; model (optional)
 *    repair.fix        SLAMREPAIR.FIX        format (json, xml, edi, jcl, java, csharp, code or a
 *                                            language); text
 *      state: an object, or JSON text. questions: an object mapping a key
 *      to {type: "choice", instructions, criteria: {option key: text}}, or
 *      JSON text. Answers {answers: {key: {type, choice, probabilities,
 *      hang_on, evidence}}, hang_on, evidence}: the /v1/systemone answer
 *      shape plus HANG_ON and the evidence trail.
 *
 *  Work facts (rule: Tom Dyer, 23 December 2026; code Claude, Opus 5.6):
 *    every answer has work, a flat object of counts and names: operation, bytes,
 *    outcome (DONE, or the hang_on code) and what the operation worked through.
 *    The same call gives the same work. No WLU number, price or time is in it:
 *    a rate card in Cornerman's core turns facts into WLU. A call that is not
 *    carried out (failure result) has none.
 *
 *  Authority and limits:
 *    - The caller is actorId, the authenticated principal the MCP service
 *      passes in. An empty or unusable principal gets UNAUTHENTICATED.
 *    - Nothing is kept between calls and nothing is executed: the engine
 *      reads the state and answers; it never acts on a home.
 *    - At most 64 questions a call, 255 options a question, and 262,144
 *      characters of JSON (TOO_LARGE otherwise).
 */

::requires "SlamDecision.cls"
::requires "Clarifier.cls"
::requires "RepairSectors.cls"
::requires "WireUIProtocol.cls"
::requires "json.cls"

::class SlamDecisionBroker public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"
::attribute decider get
::attribute logging get

::method init
  expose decider logging
  use strict arg vocabFile, logging = .nil
  decider = .SlamDecider~new(vocabFile, logging)

::method tools class
  out = .array~new
  out~append(.array~of("decision.decide", "Decide typed questions about a state", -
    "The SLAM decision engine reads a state (JSON: for now a home with devices, rooms, groups, household policy and an English request) once, then answers each typed question: one option per question with a probability for every option, never generated text. Each answer carries hang_on (AMBIGUOUS, NO_REFERENT, CONFLICT, OUTSIDE or BELOW_THRESHOLD when the answer should not be acted on yet) and the evidence it rests on. A question it cannot read gets an even spread and hang_on OUTSIDE.", -
    .array~of("state", "questions", "model"), .array~of("state", "questions")))
  out~append(.array~of("repair.fix", "Fix JSON, XML, EDI, JCL, Java, C# or a code block", -
    "SLAM repairs what LLMs write badly, without an LLM: JSON (trailing commas, quotes, comments, Python literals, missing commas, cut-off output), XML (unclosed or mismatched tags, bare &, unquoted attributes), EDI (X12 and EDIFACT envelopes: counts, control numbers, terminators, ISA widths), JCL (z/OS job control: lower case, blanks inside operands, continuation commas and columns, text past column 71, indentation, double quotes, C comments, IF/THEN/ELSE/ENDIF form, DISP, SPACE, COND and keyword slips; names, data set names, DCB values and backward references are checked; in-stream data is never changed; warnings list what JES accepts and will probably fail at run time), and code blocks (fences, curly quotes and dashes in code, tabs, trailing space, Python indentation, C-family brace indentation). Every fix is listed (code, line, what). The result is checked before it is returned; hang_on says AMBIGUOUS when a fix could change meaning, INCOMPLETE when cut-off input was closed, REFUSED when no fix is found (the text comes back unchanged), UNCHECKED for Java and C# when what is left depends on names the compiler check cannot see, or when the node has no JDK or no .NET SDK (then only the layout was repaired, and the warning JAVA_NOT_CHECKED or CSHARP_NOT_CHECKED says so). Format java is judged by the JDK's own compiler and format csharp by Roslyn, the C# compiler; submitted code is never run.", -
    .array~of("format", "text"), .array~of("format", "text")))
  out~append(.array~of("clarify", "Ask what a sentence means before anyone acts on it: units, dates, words, numbers, names and computing quantities, in one call", -
    "Send any instruction, question or message that somebody is about to act on. SLAM returns hang_on CLARIFY with clarify: every term that means more than one thing, each with its kind (measure, date, word, number, name or compute), its question and its choices (key and text), all together. Examples: which pint, ounce or ton; 6/7/2026 or 28/12/27; next Friday; bimonthly; 3pm CST; table the proposal (put it forward, or put it aside); moved the meeting forward; the first floor; 1.234 where a comma may be the decimal sign; unemployment up by 2% (points, or in proportion); three times more than; a number between 1 and 10; 100 mb; Jackson when the text has two Jacksons; cron 0 9 13 * 5 (either day, or both); Kubernetes memory: 512m; ~1.2 with no package manager named; timeout: 30 with no unit. Put the questions to whoever wrote the text, then call again with the same text and responses (term to choice key); only what is still open is asked. What the wording settles is not asked and is listed in clarified. hang_on CONFLICT means the text is wrong (30 February, or a weekday that is not that date's) and note says how. hang_on empty means nothing SLAM knows of is open; it does not mean the text is clear in every other way. caveats must be passed on with any answer. dates gives each date read as ISO, and a military date-time group in UTC. numbers gives the plain value of each number written in another form (12,50,000; 3.5bn; 2 crore). quantities says what each cron line, version range, subnet, size and timeout in the text means (send the response after, YYYY-MM-DD HH:MM, for a cron line's next run). computed is filled only when every statement was read and the value follows from them. measure.clarify and date.clarify do one kind each.", -
    .array~of("text", "responses"), .array~of("text")))
  out~append(.array~of("measure.clarify", "Ask what a quantity in a sentence means before anyone calculates with it", -
    "Give SLAM a sentence or a word problem. It does not guess units. It returns hang_on CLARIFY with clarify: one entry for each term that has more than one meaning, with its question and its choices (key and text): which pint (US liquid, US dry, imperial, Australian 570 ml, South Australian 425 ml), which ounce (weight, US or imperial fluid, troy when a metal is named), pound as weight or money, quarter (a fourth, a coin, a quarter-hundredweight or quarter-ton US or imperial), mile where flight or sea is named, m beside miles or mph, cup, gallon, ton, tablespoon, dram, grain, a concept it does not know (it asks how many), and an exchange rate where two currencies must be combined (SLAM never supplies a rate; send it with its source and date and the answer carries that as a caveat). Call again with the same text and responses (term to choice key) to settle them; only what is still open is asked. What the wording itself settles (imperial pints, a pint in London, weighs 3 pounds) is not asked, and is listed in clarified. Defined units (metre, kilogram, litre, foot, inch, yard, chain, stone, acre, nautical mile) are never asked about. When every term is settled and the value follows from the relations stated or a running balance, computed holds it and computed_by says how; otherwise computed is empty and nothing is guessed.", -
    .array~of("text", "responses"), .array~of("text")))
  out~append(.array~of("date.clarify", "Ask what a date or time in a sentence means before anyone acts on it", -
    "Give SLAM a sentence or a question. It does not guess dates. It returns hang_on CLARIFY with clarify, one entry for each open term with its question and choices (key and text): 6/7/2026 (day or month first; one answer settles every date in the text), next, this or last Friday when two dates fit (both are shown), biweekly, bimonthly, biannual, midnight on a named day, 12 am and 12 pm, half seven, end of day, end of the week, Q1 to Q4 (calendar or financial year), a season's hemisphere, and CST, IST, BST, PST, EST, AST, SST or GST beside a clock time. Call again with the same text and responses (term to choice key). What the text settles itself (25/7/2026 in the same text, MM/DD written, a city named for a season) is not asked. A two-digit year is taken as 20xx and caveats says so (send century 19 to change it). SLAM never supplies today's date: send it as the response today (YYYY-MM-DD) when asked. hang_on CONFLICT means the text is wrong: a date that does not exist (30 February) or a weekday that is not that date's. dates lists each date read, as ISO. computed is filled only when the whole question was read: a date so many days, weeks, months, years or business days away, a weekday, days between two dates, or a clock time in another zone; public holidays count only if sent as the response holidays, and caveats says so.", -
    .array~of("text", "responses"), .array~of("text")))
  return out

::method operation class
  use strict arg toolName
  if toolName~changeStr("_", ".")~lower = "decision.decide" then return "SLAMDECISION.DECIDE"
  if toolName~changeStr("_", ".")~lower = "repair.fix" then return "SLAMREPAIR.FIX"
  if toolName~lower = "clarify" then return "SLAMCLARIFY.ALL"
  if toolName~changeStr("_", ".")~lower = "date.clarify" then return "SLAMDATE.CLARIFY"
  if toolName~changeStr("_", ".")~lower = "measure.clarify" then return "SLAMMEASURE.CLARIFY"
  return ""

::method safeId class
  use strict arg id
  if id = "" | id~length > 64 then return .false
  return id~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-") = 0

::method dispatch
  expose logging
  use strict arg operation, args = .nil, actorId = ""
  if args == .nil then args = .directory~new
  who = actorId~strip
  if \.SlamDecisionBroker~safeId(who) then return .WireUIResult~failure("UNAUTHENTICATED", "no authenticated principal, or an unusable one")
  signal on syntax name failed
  if operation~upper == "SLAMREPAIR.FIX" then return self~repair(args, who)
  if operation~upper == "SLAMMEASURE.CLARIFY" then return self~measure(args, who, "measure")
  if operation~upper == "SLAMDATE.CLARIFY" then return self~measure(args, who, "date")
  if operation~upper == "SLAMCLARIFY.ALL" then return self~measure(args, who, "clarify")
  if operation~upper <> "SLAMDECISION.DECIDE" then return .WireUIResult~failure("UNKNOWN_OPERATION", "Unknown SLAM decision operation:" operation)
  model = "slam-decision"
  if args~hasIndex("model") then model = args["model"]~string~strip~lower
  sec = .SlamSectors~lookup(model)
  if sec == .nil then return .WireUIResult~failure("INVALID_ARGUMENT", "unknown model:" model "(models:" .SlamSectors~names~makeString("L", " ") || ")")
  if sec["status"] \== "served" then return .WireUIResult~failure("UNAVAILABLE", "sector not served yet:" model)
  state = self~object(args, "state")
  if state~isA(.WireUIResult) then return state
  questions = self~object(args, "questions")
  if questions~isA(.WireUIResult) then return questions
  if questions~items = 0 then return .WireUIResult~failure("INVALID_ARGUMENT", "questions is empty")
  if questions~items > 64 then return .WireUIResult~failure("TOO_LARGE", "over 64 questions in one call")
  work = .SlamWork~begin("decision.decide", .array~of(state, questions))
  questions = questions~copy; options = 0      /* the caller's object stays as it was */
  do q over questions~allIndexes
    qd = questions[q]
    if \qd~isA(.Directory) then return .WireUIResult~failure("INVALID_ARGUMENT", "question" q "is not an object")
    if \qd~hasIndex("criteria") then return .WireUIResult~failure("INVALID_ARGUMENT", "question" q "has no criteria")
    if \qd["criteria"]~isA(.Directory) then return .WireUIResult~failure("INVALID_ARGUMENT", "question" q "criteria is not an object")
    n = qd["criteria"]~items
    if n < 2 | n > 255 then return .WireUIResult~failure("INVALID_ARGUMENT", "question" q "needs 2 to 255 options, has" n)
    options = options + n
    if \qd~hasIndex("instructions") then do; qd = qd~copy; qd["instructions"] = ""; questions[q] = qd; end
  end
  out = self~decider~decide(state, questions, model)
  work["model"] = model; work["sector"] = out~remove("sector")
  work["questions"] = questions~items; work["options"] = options; work["answered"] = 0
  do q over out["answers"]~allIndexes
    if out["answers"][q]["hang_on"] == "" then work["answered"] = work["answered"] + 1
  end
  .SlamWork~close(work, out)
  if logging \== .nil then logging~loggerFor(self, "DISPATCH")~log(.Log~INFO, who model "decided" questions~items "question(s); hang_on" out["hang_on"])
  return .WireUIResult~success(out, "DECIDED")
failed:
  c = condition("O")
  return .WireUIResult~failure("INTERNAL", c~message)

/* repair.fix: format and text in; the fixed text, every edit, hang_on out */
::method repair
  expose logging
  use strict arg args, who
  signal on syntax name failed
  if \args~hasIndex("format") then return .WireUIResult~failure("INVALID_ARGUMENT", "format is required (" || .RepairSectors~formats || ", or a language name)")
  if \args~hasIndex("text") then return .WireUIResult~failure("INVALID_ARGUMENT", "text is required")
  text = args["text"]
  if \text~isA(.String) then return .WireUIResult~failure("INVALID_ARGUMENT", "text must be a string")
  if text~length > 1048576 then return .WireUIResult~failure("TOO_LARGE", "text is over 1 MiB")
  fmt = args["format"]~string~strip~lower
  known = wordpos(fmt, .RepairSectors~formats) > 0
  if \known then known = wordpos(.CodeRepair~family(fmt), "python brace") > 0
  if \known then return .WireUIResult~failure("INVALID_ARGUMENT", "unknown format:" fmt "(" || .RepairSectors~formats || ", or a language name)")
  r = .RepairSectors~repair(fmt, text)
  r["format"] = fmt
  work = .SlamWork~begin("repair.fix", text)
  work["format"] = fmt; work["edits"] = r["edits"]~items
  /* a checker that asks a compiler counts how often it did */
  if r~hasIndex("work") then if r["work"]~hasIndex("checks") then work["checks"] = r["work"]["checks"]
  .SlamWork~close(work, r)
  if logging \== .nil then logging~loggerFor(self, "DISPATCH")~log(.Log~INFO, who "repair" fmt r["edits"]~items "edit(s); hang_on" r["hang_on"])
  return .WireUIResult~success(r, "REPAIRED")
failed:
  c = condition("O")
  return .WireUIResult~failure("INTERNAL", c~message)

/* measure.clarify: text and, on a later call, responses in; what must be
   clarified, what was settled, and the computed value (if any) out */
::method measure
  expose logging
  use strict arg args, who, kind
  signal on syntax name failed
  if \args~hasIndex("text") then return .WireUIResult~failure("INVALID_ARGUMENT", "text is required")
  text = args["text"]
  if \text~isA(.String) then return .WireUIResult~failure("INVALID_ARGUMENT", "text must be a string")
  if text~length > 8192 then return .WireUIResult~failure("TOO_LARGE", "text is over 8,192 characters")
  resp = .directory~new
  if args~hasIndex("responses") then do
    given = self~object(args, "responses")
    if given~isA(.WireUIResult) then return given
    if given~items > 64 then return .WireUIResult~failure("TOO_LARGE", "over 64 responses")
    do t over given~allIndexes; resp[t~string~lower] = given[t]~string; end
  end
  select
    when kind == "clarify" then d = .Clarifier~new~clarify(text, resp)
    when kind == "date" then d = .DateReader~new~clarify(text, resp)
    otherwise d = .GsmTyped~new~clarify(text, resp)
  end
  r = .directory~new
  r["hang_on"] = d["hang_on"]
  r["clarify"] = .array~new
  if d["clarify"] \== .nil then r["clarify"] = d["clarify"]
  r["clarified"] = ""
  if d["clarified"] \== .nil then r["clarified"] = d["clarified"]
  r["caveats"] = d["caveats"]
  r["computed"] = d["computed"]; r["computed_by"] = d["computed_by"]
  r["note"] = ""
  name = kind; if kind \== "clarify" then name = kind || ".clarify"
  work = .SlamWork~begin(name, .array~of(text, resp))
  work["asked"] = r["clarify"]~items; work["settled"] = resp~items
  work["computed"] = (r["computed"]~string \== "") + 0
  if kind == "clarify" then do; r["numbers"] = d["numbers"]; r["quantities"] = d["quantities"]; end
  if kind \== "measure" then r["dates"] = d["dates"]
  if d["hang_on"] == "CONFLICT" then r["note"] = d["why"]
  if d["hang_on"] == "" & d["computed"] == "" then r["note"] = "every term is settled; the value is not computed here (" || d["why"] || ")"
  .SlamWork~close(work, r)
  if logging \== .nil then logging~loggerFor(self, "DISPATCH")~log(.Log~INFO, who kind || ": hang_on" r["hang_on"] || "," r["clarify"]~items "question(s), computed" r["computed"])
  return .WireUIResult~success(r, "MEASURED")
failed:
  c = condition("O")
  return .WireUIResult~failure("INTERNAL", c~message)

/* an argument that is an object, or JSON text holding one */
::method object
  use strict arg args, name
  if \args~hasIndex(name) then return .WireUIResult~failure("INVALID_ARGUMENT", name "is required")
  v = args[name]
  if v~isA(.Directory) then return v
  if \v~isA(.String) then return .WireUIResult~failure("INVALID_ARGUMENT", name "must be an object or JSON text")
  if v~length > 262144 then return .WireUIResult~failure("TOO_LARGE", name "is over 262,144 characters")
  signal on syntax name bad
  d = .json~new~fromJson(.JsonText~utf8(v))
  if \d~isA(.Directory) then return .WireUIResult~failure("INVALID_ARGUMENT", name "is not a JSON object")
  return d
bad:
  return .WireUIResult~failure("INVALID_ARGUMENT", name "is not valid JSON")

/* the facts about the work of one answer: counts that come out the same every time */
::class SlamWork public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-28"

/* bytes: the text of what came in, names and values, without JSON's own signs */
::method begin class
  use strict arg operation, input
  w = .directory~new
  w["operation"] = operation; w["bytes"] = self~bytes(input)
  return w

::method close class
  use strict arg work, answer
  work["outcome"] = "DONE"
  if answer["hang_on"] \== "" then work["outcome"] = answer["hang_on"]
  answer["work"] = work
  return

::method bytes class
  use strict arg v
  if v == .nil then return 0
  if v~isA(.Array) then do
    n = 0
    do x over v; n = n + self~bytes(x); end
    return n
  end
  if v~isA(.MapCollection) then do
    n = 0
    do k over v~allIndexes; n = n + k~string~length + self~bytes(v[k]); end
    return n
  end
  return v~string~length

::requires "SlamDecisionRun.cls"

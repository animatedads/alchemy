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
 *    decision.decide   SLAMDECISION.DECIDE   state; questions
 *      state: an object, or JSON text. questions: an object mapping a key
 *      to {type: "choice", instructions, criteria: {option key: text}}, or
 *      JSON text. Answers {answers: {key: {type, choice, probabilities,
 *      hang_on, evidence}}, hang_on, evidence}: the /v1/systemone answer
 *      shape plus HANG_ON and the evidence trail.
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
::requires "WireUIProtocol.cls"
::requires "json.cls"

::class SlamDecisionBroker public
::constant module_version "0.3"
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
    .array~of("state", "questions"), .array~of("state", "questions")))
  return out

::method operation class
  use strict arg toolName
  if toolName~changeStr("_", ".")~lower = "decision.decide" then return "SLAMDECISION.DECIDE"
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
  if operation~upper <> "SLAMDECISION.DECIDE" then return .WireUIResult~failure("UNKNOWN_OPERATION", "Unknown SLAM decision operation:" operation)
  state = self~object(args, "state")
  if state~isA(.WireUIResult) then return state
  questions = self~object(args, "questions")
  if questions~isA(.WireUIResult) then return questions
  if questions~items = 0 then return .WireUIResult~failure("INVALID_ARGUMENT", "questions is empty")
  if questions~items > 64 then return .WireUIResult~failure("TOO_LARGE", "over 64 questions in one call")
  do q over questions~allIndexes
    qd = questions[q]
    if \qd~isA(.Directory) then return .WireUIResult~failure("INVALID_ARGUMENT", "question" q "is not an object")
    if \qd~hasIndex("criteria") then return .WireUIResult~failure("INVALID_ARGUMENT", "question" q "has no criteria")
    if \qd["criteria"]~isA(.Directory) then return .WireUIResult~failure("INVALID_ARGUMENT", "question" q "criteria is not an object")
    n = qd["criteria"]~items
    if n < 2 | n > 255 then return .WireUIResult~failure("INVALID_ARGUMENT", "question" q "needs 2 to 255 options, has" n)
    if \qd~hasIndex("instructions") then qd["instructions"] = ""
  end
  out = self~decider~decide(state, questions)
  if logging \== .nil then logging~loggerFor(self, "DISPATCH")~log(.Log~INFO, who "decided" questions~items "question(s); hang_on" out["hang_on"])
  return .WireUIResult~success(out, "DECIDED")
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

::requires "SlamDecisionRun.cls"

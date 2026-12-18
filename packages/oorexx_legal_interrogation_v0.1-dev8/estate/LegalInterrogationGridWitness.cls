/* Synthetic resident-service witness. Architecture: Tom Dyer; coding: ChatGPT.
 * No external effects, credentials, source authority or production approval.
 * The grid owns the durable journal; this bounded projection replays accepted
 * inputs into the genuine interrogation Intention Port, not a simulated port. */
::class LegalInterrogationGridWitness public
::method init
  expose journal
  journal = ""
::attribute state get
  expose journal
  return journal
::attribute state set
  expose journal
  use strict arg candidate
  /* Validate the complete journal before replacing the previous state. */
  model = self~restore(candidate)
  journal = candidate
::method effects
  use strict arg request
  return "NONE"
::method handle
  expose journal
  use strict arg request, world
  if request~length > 4096 then return "ERR REQUEST_LIMIT"
  if request~pos("0a"x) > 0 then return "ERR SINGLE_LINE_REQUIRED"
  if request~pos("0d"x) > 0 then return "ERR SINGLE_LINE_REQUIRED"
  model = self~restore(journal)
  if request == "NEXT" then return model~next
  if request == "STATUS" then return model~status
  if journal~length + request~length * 2 + 1 > 65536 then return "ERR STATE_LIMIT"
  outcome = model~apply(request)
  if \outcome~ok then return "ERR" outcome~code
  journal ||= request~c2x || "0a"x
  return "OK" model~status
::method restore
  use strict arg candidate
  if candidate~length > 65536 then raise syntax 93.900 array("Witness state limit")
  model = .LegalInterrogationWitnessModel~new
  if candidate == "" then return model
  if candidate~right(1) \== "0a"x then raise syntax 93.900 array("Incomplete journal")
  do record over candidate~makeArray("0a"x)
    if record == "" then iterate
    if \datatype(record, "X") then raise syntax 93.900 array("Invalid journal")
    if record~length // 2 \= 0 then raise syntax 93.900 array("Invalid journal width")
    request = record~x2c
    if request~length > 4096 then raise syntax 93.900 array("Witness request limit")
    if request~pos("0a"x) > 0 then raise syntax 93.900 array("Invalid journal request")
    if request~pos("0d"x) > 0 then raise syntax 93.900 array("Invalid journal request")
    outcome = model~apply(request)
    if \outcome~ok then raise syntax 93.900 array("Invalid journal operation" outcome~code)
  end
  return model

::class LegalInterrogationWitnessModel public
::method init
  expose port session source
  source = .directory~new
  session = .LegalInterrogationSession~new("GRID-WITNESS", "SYNTHETIC", source, "CONTRACT", "fixture:only")
  port = .LegalInterrogationIntentionPort~new
::method next
  expose port session
  surface = port~discover(session)~value
  if surface~intentions~items == 0 then return "NONE"
  intention = surface~intentions[1]
  return intention~name intention~subjectRef
::method status
  expose session
  return "REV=" || session~revision || " STATE=" || session~closureState || " NEXT=" || self~next
::method apply
  expose port session source
  use strict arg request
  parse var request verb target payload
  payload = payload~strip
  if target == "" then return .LegalInterrogationResult~failure("TARGET_REQUIRED")
  if payload == "" then return .LegalInterrogationResult~failure("PAYLOAD_REQUIRED")
  select
    when verb == "INGEST" then do
      if session~clauses~items > 0 then return .LegalInterrogationResult~failure("SINGLE_CLAUSE_WITNESS")
      clause = .LegalInterrogationClause~new(target, source, "fixture:" || target, payload)
      return port~execute(session, "INGEST_CLAUSE", clause, "FIXTURE-INTAKE")
    end
    when verb == "REOPEN" then return port~execute(session, "REOPEN_QUESTION", payload, "FIXTURE-REVIEWER", target)
    when verb == "ANSWER" then do
      q = port~questionById(session, target)
      if q == .nil then return .LegalInterrogationResult~failure("QUESTION_NOT_FOUND")
      if self~next \== "ANSWER_" || q~kind || " " || target then return .LegalInterrogationResult~failure("NOT_CURRENT_QUESTION")
      answer = .LegalInterrogationAnswer~new(payload, "fixture", "ANSWERED", .array~new, "FIXTURE-PROPOSER")
      return port~execute(session, "ANSWER_" || q~kind, answer, "FIXTURE-PROPOSER", target)
    end
    when verb == "REVIEW" then do
      q = port~questionById(session, target)
      if q == .nil then return .LegalInterrogationResult~failure("QUESTION_NOT_FOUND")
      if self~next \== "REVIEW_" || q~kind || " " || target then return .LegalInterrogationResult~failure("NOT_CURRENT_REVIEW")
      review = .LegalInterrogationAnswerReview~new(payload, "fixture", "FIXTURE-REVIEWER")
      return port~execute(session, "REVIEW_" || q~kind, review, "FIXTURE-REVIEWER", target)
    end
    otherwise return .LegalInterrogationResult~failure("UNKNOWN_REQUEST")
  end
::requires "LegalInterrogationIntentionPort.cls"
::requires "LegalInterrogation.cls"

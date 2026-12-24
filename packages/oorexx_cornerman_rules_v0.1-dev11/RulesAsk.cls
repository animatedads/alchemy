/* RulesAsk.cls -- puts the questions of an endpoint to the core's door for an LLM
 *  (context~ask, REQ-00014779), and holds writes back while a question is out.
 *  The core answers WAIT, throws the pass away, waits outside, and calls the same
 *  method again; then the answer is there at once. So: the same prompt in every
 *  pass, and no write before the last pass.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
::options digits 34
::requires "RulesBook.cls"

::class RulesAsker public
::constant module_version "0.1-dev11"
::constant module_lastChanged "2026-12-24"
::attribute waiting get         /* a question is out: this pass counts for nothing */
::attribute hurry            /* more steps that ask are to come: one question at a time would use up the passes */
::attribute had get             /* how many questions have an answer, or none, in this pass */
::method init
  expose context waiting had hurry
  use strict arg context
  waiting = .false; had = 0; hurry = .false
/* is it time to ask all that matter together? The core gives four passes */
::method together
  expose had hurry
  return hurry | had >= 2
/* text and by; or none with the reason; or .nil while it is out */
::method answer
  expose context waiting had
  use strict arg p
  if p["from"]["kind"]~string \== "LLM" then return self~none("this node cannot ask" p["from"]["kind"]~string "yet")
  if \context~hasMethod("ask") then return self~none("this node cannot ask an LLM yet")
  q = .directory~new; n = p["endpoint"] || "." || p["question"]; if n~length > 64 then n = n~left(47) || "." || .RulesBook~digest(n)~left(16)
  q["question"] = n; q["prompt"] = p["prompt"]; do k over .array~of("provider", "model"); if p["from"][k] \== .nil then q[k] = p["from"][k]~string; end
  if p["from"]["maxOutputTokens"] \== .nil then q["maxOutputTokens"] = p["from"]["maxOutputTokens"]~string
  a = context~ask(q); if \a~isA(.Directory) then return self~none("the question could not be put")
  if a["state"] == "WAIT" then do; waiting = .true; return .nil; end
  had = had + 1
  if a["state"] == "ANSWERED" then do; r = .directory~new; r["text"] = a["text"]~string; r["by"] = a["by"]~string; return r; end
  return self~none(self~words(a["why"], a["detail"]))
::method none private
  use strict arg why
  r = .directory~new; r["none"] = why; return r
/* the core's word in words for the customer; one that is not known gives the core's sentence */
::method words private
  use strict arg why, detail
  if why == .nil then why = ""
  select case why~string
    when "CAP_NOT_SET" then t = "no spending limit is set for questions of the rules: set one on the page /questions, then they are asked"
    when "CAP" then t = "the spending limit for questions is reached: see the page /questions"
    when "NO_KEY" then t = "there is no key of an LLM provider: put one in on the page /keys"
    when "ALLOWANCE" then t = "the allowance of this month is used up: see the page /usage"
    when "TIMEOUT" then t = "the LLM did not answer in time"
    when "UNCERTAIN" then t = "the question went out and no answer came back; it is not sent again"
    when "CUT_SHORT" then t = "the reply of the LLM was cut short"
    when "REFUSED" then t = "the LLM declined to answer"
    when "TOO_MANY" then t = "this call needs more questions than one call may ask"
    when "BUSY" then t = "too many questions are out just now: try again"
    when "READ_ONLY" then t = "this account may only read, and such an account asks no LLM: use a key of an account that may use the service"
    when "OFF" then t = "this node asks no LLM"
    when "ZONE" then t = "your data may not go to the country of this provider: choose another provider"
    when "PROVIDER_ERROR" then t = "the provider of the LLM answered with an error; it costs nothing"
    when "BAD_QUESTION" then do; t = "the question cannot be put as it is defined"; if detail \== .nil then t = t || ":" detail~string~left(300)~strip; end
    when "NOT_DECLARED" then t = "this way of calling may not ask an LLM: use rules.call or a decision address"
    otherwise do; t = "the question was not answered"; if detail \== .nil then t = t || ":" detail~string~left(300)~strip; end
  end
  return t

/* what is written stays here until commit; what is read comes from here first */
::class RulesHeldStore public
::constant module_version "0.1-dev11"
::constant module_lastChanged "2026-12-24"
::method init
  expose store mine order
  use strict arg store
  mine = .directory~new; order = .array~new
::method get
  expose store mine
  use strict arg key
  if mine~hasIndex(key) then return mine[key]
  return store~get(key)
::method put
  expose mine order
  use strict arg key, value
  if \mine~hasIndex(key) then order~append(key)
  mine[key] = value; return .true
::method entries
  expose store mine order
  a = .array~new; seen = .set~new
  do e over store~entries; f = .directory~new; f["key"] = e["key"]; f["value"] = e["value"]; if mine~hasIndex(e["key"]) then f["value"] = mine[e["key"]]; a~append(f); seen~put(e["key"]); end
  do k over order; if \seen~hasIndex(k) then do; f = .directory~new; f["key"] = k; f["value"] = mine[k]; a~append(f); end; end
  return a
/* all of it to the store, in the order of writing. .false when one failed */
::method commit
  expose store mine order
  do while order~items > 0; k = order[1]; if \store~put(k, mine[k]) then return .false; order~delete(1); mine~remove(k); end
  return .true

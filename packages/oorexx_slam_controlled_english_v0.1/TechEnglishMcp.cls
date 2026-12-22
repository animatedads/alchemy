/* TechEnglishMcp.cls -- the service door, in the estate's broker contract.
 *  Architecture: Tom Dyer (Question, Clarify, Response, Answer).
 *  Code: Claude (Opus 5.6), 2026-12-22.
 *  dispatch("TECHENGLISH.WORK", args, actorId): text, and on a later call
 *  responses (term to answer). Nothing is kept, sent on or looked up. */
::class TechEnglishBroker public
::constant module_version "0.1"
::constant module_lastChanged "2026-12-22"

::method init
  expose engine logging
  use strict arg wordFile = "", logging = .nil
  dict = .nil; if wordFile \== "" then dict = .WordList~new(wordFile)
  engine = .TechEnglish~new(dict)

::method tools class
  return .array~of(.array~of("english.simplify", "Rewrite technical English by controlled rules, and ask what only the writer knows", -
    "Send technical text: a procedure, a description, a warning. The answer holds text (rewritten where the meaning cannot change), edits (rule, before, after, why; applied is false for warnings and cautions, which are never rewritten), findings (what is still against a rule, with how sure it is: exact, good or hint), clarify (questions such as: is 'should' an instruction or advice; 'check': do a check, examine, measure or make sure) and not_checked. hang_on is CLARIFY while a question is open. Put the questions to the author, then send the same text again with responses (term to choice key, or the author's own words where no choices are given). Rule numbers are those of ASD-STE100 Issue 9, for reference. This tool is not approved by, or connected with, ASD or the STEMG, and its output is not a statement of compliance: show notice to the author, who is responsible for the text.", -
    .array~of("text", "responses"), .array~of("text")))

::method operation class
  use strict arg tool
  if tool~changeStr("_", ".")~lower == "english.simplify" then return "TECHENGLISH.WORK"
  return ""

::method dispatch
  expose engine logging
  use strict arg operation, args = .nil, actorId = ""
  who = actorId~strip
  if who == "" | who~length > 64 | who~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-") > 0 then return .WireUIResult~failure("UNAUTHENTICATED", "no authenticated principal, or an unusable one")
  if operation~upper \== "TECHENGLISH.WORK" then return .WireUIResult~failure("UNKNOWN_OPERATION", "Unknown operation:" operation)
  if args == .nil then args = .directory~new
  if \args~hasIndex("text") then return .WireUIResult~failure("INVALID_ARGUMENT", "text is required")
  text = args["text"]
  if \text~isA(.String) then return .WireUIResult~failure("INVALID_ARGUMENT", "text must be a string")
  if text~length > 262144 then return .WireUIResult~failure("TOO_LARGE", "text is over 262,144 characters")
  resp = .directory~new
  signal on syntax name failed
  if args~hasIndex("responses") then do
    given = args["responses"]
    if given~isA(.String) then given = .json~new~fromJson(given)
    if \given~isA(.Directory) then return .WireUIResult~failure("INVALID_ARGUMENT", "responses is not an object")
    if given~items > 256 then return .WireUIResult~failure("TOO_LARGE", "over 256 responses")
    do t over given~allIndexes; resp[t~string~lower] = given[t]~string; end
  end
  r = engine~work(text, resp)
  if logging \== .nil then logging~loggerFor(self, "DISPATCH")~log(.Log~INFO, who text~length "characters," r["edits"]~items "edits," r["findings"]~items "findings," r["clarify"]~items "questions")
  return .WireUIResult~success(r, "WORKED")
failed:
  return .WireUIResult~failure("INTERNAL", condition("O")~message~string)

::requires "TechEnglish.cls"
::requires "WordList.cls"
::requires "WireUIProtocol.cls"
::requires "json.cls"

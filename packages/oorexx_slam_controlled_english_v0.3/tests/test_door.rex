/* test_door.rex -- the service door and the word list.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-22. */
here = filespec("location", .context~package~name); fails = 0
b = .TechEnglishBroker~new; a = .directory~new; a["text"] = "The seal should be cleaned."
r = b~dispatch("TECHENGLISH.WORK", a, "p")
ask = r~ok; if ask then ask = r~value["hang_on"] == "CLARIFY" & r~value["clarify"][1]["choices"]~items = 2
call check ask, "asks"
a["responses"] = '{"should":"must"}'; r = b~dispatch("TECHENGLISH.WORK", a, "p")
call check r~value["text"] == "Clean the seal.", "takes the answer"
call check r~value["notice"]~pos("Not approved by ASD") > 0, "every answer carries the notice"
call check b~dispatch("TECHENGLISH.WORK", a, "")~code == "UNAUTHENTICATED", "no principal"
call check b~dispatch("X", a, "p")~code == "UNKNOWN_OPERATION", "unknown operation"
call check b~dispatch("TECHENGLISH.WORK", .directory~new, "p")~code == "INVALID_ARGUMENT", "no text"
a["responses"] = "{no"; call check \b~dispatch("TECHENGLISH.WORK", a, "p")~ok, "bad responses"
call check .TechEnglishBroker~operation("english.simplify") == "TECHENGLISH.WORK", "tool name"
g = .TechEnglish~new(.WordList~new(here || "fixtures/words_example.txt"))
s = ""; do f over g~work("Swab the hatch. The hatches is opened. Paint the hatch.")["findings"]; if f["rule"] == "1.1" then s = s || ";" || f["said"]; end
call check s == ";Swab: use clean;Paint: not in the word list", "word list:" s
call check g~work("Open the hatch.")["not_checked"]~items = 0, "with a word list nothing is said to be unchecked"
/* a fault inside the program: the sentence stays, the rest is still done */
r = .Faulty~new~work("The valve must be closed. Do not go boom. Don't open it.")
f = r["findings"]; got = ""; do x over f; if x["rule"] == "FAULT" then got = x["sentence"]; end
call check r["text"] == "Close the valve. Do not go boom. Do not open it." & got == "Do not go boom.", "fault guard:" r["text"]
if fails = 0 then say "PASS test_door"; else say "FAIL test_door:" fails
exit (fails > 0)
check: procedure expose fails
  use arg ok, what
  if \ok then do; fails = fails + 1; say "FAIL" what; end
  return
::requires "TechEnglishMcp.cls"
::class Faulty subclass TechEnglish
::constant module_version "0.3"
::constant module_lastChanged "2026-12-23"
::method sentence
  use strict arg toks, isFirst
  do t over toks; if t["l"] == "boom" then raise syntax 93.900 array ("made to fail"); end
  return self~sentence:super(toks, isFirst)

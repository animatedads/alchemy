/* grounds.rex -- at a shell. Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29.
 *   rexx bin/grounds.rex weigh FILE.json      also revise, compare
 *   rexx bin/grounds.rex example weigh        an example that can be sent as it is
 *   rexx bin/grounds.rex words                every allowed word with its meaning */
parse arg what file .
if what == "words" then do; say .GroundsDoor~words["body"]; exit 0; end
if what == "example" & wordpos(file, .GroundsDoor~questions) > 0 then do; say .GroundsWords~examples[file]; exit 0; end
if wordpos(what, .GroundsDoor~questions) = 0 | what == "" then do; say "weigh, revise or compare and a FILE; or example NAME; or words"; exit 2; end
s = .stream~new(file); if s~query("exists") == "" then do; say "no file" file; exit 2; end; t = s~charIn(1, s~chars); s~close
o = .GroundsDoor~ask(.dateTime~new~utcIsoDate~left(19) || "Z", what, t); say o["body"]; exit o["status"] \= 200
::requires "RulesCrypto.cls"
::requires "GroundsDoor.cls"

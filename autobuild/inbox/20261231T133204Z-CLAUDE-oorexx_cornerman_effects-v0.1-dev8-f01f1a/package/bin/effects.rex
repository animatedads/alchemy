/* effects.rex -- at a shell. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28.
 *   rexx bin/effects.rex customer FILE.json      also reputation, legal, intervention, security
 *   rexx bin/effects.rex example legal           an example that can be sent as it is
 *   rexx bin/effects.rex words                   every allowed word with its meaning */
parse arg what file .
if what == "words" then do; say .EffectsDoor~words["body"]; exit 0; end
if what == "example" & wordpos(file, .EffectsDoor~kinds) > 0 then do; say .EffectsWords~examples[file]; exit 0; end
if wordpos(what, .EffectsDoor~kinds) = 0 | what == "" then do; say "customer, reputation, legal, intervention or security and a FILE; or example NAME; or words"; exit 2; end
s = .stream~new(file); if s~query("exists") == "" then do; say "no file" file; exit 2; end; t = s~charIn(1, s~chars); s~close
o = .EffectsDoor~ask(.dateTime~new~utcIsoDate~left(19) || "Z", what, t); say o["body"]; exit o["status"] \= 200
::requires "RulesCrypto.cls"
::requires "EffectsDoor.cls"

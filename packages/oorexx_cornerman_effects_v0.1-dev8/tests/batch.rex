/* batch.rex FILE -- answers questions, one on a line: MOMENT|KIND|JSON. For the judges. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28. */
parse arg file; s = .stream~new(file); s~open("read")
do while s~lines > 0; t = s~lineIn; parse var t now "|" kind "|" body; say x2c("") || o(now, kind, body); end; exit 0
o: procedure; use arg now, kind, body; a = .EffectsDoor~ask(now, kind, body); return a["status"] a["body"]
::requires "RulesCrypto.cls"
::requires "EffectsDoor.cls"

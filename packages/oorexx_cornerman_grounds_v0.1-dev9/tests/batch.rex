/* batch.rex FILE -- answers questions, one on a line: KIND|JSON. For the judge. Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29. */
parse arg file; s = .stream~new(file); s~open("read")
do while s~lines > 0; t = s~lineIn; parse var t kind "|" body; a = .GroundsDoor~ask("2026-12-29T22:00:00Z", kind, body); say a["status"] a["body"]; end; exit 0
::requires "RulesCrypto.cls"
::requires "GroundsDoor.cls"

/* batch.rex FILE -- a new store for each block of lines; a line is MOMENT|OPERATION|JSON, and a line NEW begins a block. For the judge.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
parse arg file; f = .stream~new(file); f~open("read"); s = .nil
do while f~lines > 0; t = f~lineIn; if t == "NEW" then do; s = .MemoryStore~new; iterate; end; parse var t now "|" op "|" body; o = .CasesDoor~ask(s, now, op, body); if o~hasIndex("fault") then say "FAULT" o["fault"]; say o["status"] o["decided"] o["body"]; end
exit 0
::requires "RulesCrypto.cls"
::requires "MemoryStore.cls"
::requires "CasesDoor.cls"

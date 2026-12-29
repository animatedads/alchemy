/* batch.rex FILE -- a new store for each block of lines; a line is MOMENT|OPERATION|JSON, and a line NEW begins a block. For the judge.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
parse arg file; f = .stream~new(file); f~open("read"); s = .nil
do while f~lines > 0; t = f~lineIn; if t == "NEW" then do; s = .MemoryStore~new; iterate; end; parse var t now "|" op "|" body; if op == "after" then do; parse var body m n u "/" w "/" h; hs = .directory~new; do x over h~makeArray(" "); hs[x] = 1; end; say 200 0 '{"at":"'.CasesTime~after(m, n, u, w~strip, hs)'"}'; iterate; end; if op == "pages" then do; say pages(s, now, body); iterate; end; o = .CasesDoor~ask(s, now, op, body); if o~hasIndex("fault") then say "FAULT" o["fault"]; say o["status"] o["decided"] o["body"]; end
exit 0
/* the list page by page, each from what the last one gave as next */
pages: procedure
  use arg s, now, body; from = ""; ids = ""; n = 0
  do forever; b = body; if from \== "" then b = b~left(b~length - 1)',"from":"'from'"}'; o = .CasesDoor~ask(s, now, "due", b); n = n + 1; if o["status"] \= 200 | n > 500 then return o["status"] 0 o["body"]
    do e over o["said"]["due"]; ids = ids',"'e["due"] e["case"]~upper e["sort"] e["id"]~upper e["overdue"]~string'"'; end; if \o["said"]~hasIndex("next") then leave; from = o["said"]["next"]; end
  return 200 0 '{"status":"DONE","all":['ids~substr(2)']}'
::requires "RulesCrypto.cls"
::requires "MemoryStore.cls"
::requires "CasesDoor.cls"

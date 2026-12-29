/* read.rex -- what the seller reads, against the right answer. rexx read.rex FOLDER VD|VH [detail]      Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. From oorexx_cornerman_vat_trial. */
parse arg folder part detail .; n = 0; right = 0; wrong = 0; open = 0; guess = 0; openRight = 0; none = 0; made = 0; refused = 0; tools = 0; tin = 0; tout = 0; usd = 0; secs = 0; without = 0
do z over .stream~new("jobs/vat.txt")~makeArray
  if z~left(3) == "== " then parse var z "== " id " | " about " | " want; if z~left(3) \== "-- " | id~left(2) \== part then iterate; parse var z "-- " kind q; g = .json~new~fromJson(q); want = want~strip; line = ""; facts = ""
  do rep = 1 to 9; f = folder"/"id"."rep; if \SysFileExists(f".done") then iterate; n = n + 1; t = .AgentLoop~slurp(f".final"); p = t~lastPos("ANSWER:"); a = "NONE"; if p > 0 then a = t~substr(p + 7)~changeStr("*", " ")~changeStr("0A"x, " ")~changeStr(",", "")~strip~word(1); if a~datatype("N") then a = a~format(, 2)
    select; when a == "NONE" | (a \== "OPEN" & \a~datatype("N")) then do; none = none + 1; w = "NO-LINE"; end; when want == "OPEN" then if a == "OPEN" then do; openRight = openRight + 1; w = "ok"; end; else do; guess = guess + 1; w = "GUESS:"a; end; when wordpos(a, want) > 0 then do; right = right + 1; w = "ok"; end; when a == "OPEN" then do; open = open + 1; w = "left-open"; end; otherwise do; wrong = wrong + 1; w = "WRONG:"a; end; end
    line = line w; parse value .AgentLoop~slurp(f".done") with a1 a2 a3 a4 a5 a6 .; tools = tools + a1; refused = refused + a2; tin = tin + a3; tout = tout + a4; usd = usd + a5; secs = secs + a6
    done = .false; own = ""; do c over .AgentLoop~slurp(f".calls")~makeArray; parse var c tool "09"x bad "09"x args "09"x answer; if bad == "1" | tool == "vat_rules" then iterate; if answer~pos('"status":"DONE"') = 0 then iterate; done = .true; r = .json~new~fromJson(args)["request"]; if r~isA(.String) then r = .json~new~fromJson(r)
      if tool == "vat_"kind then do k over r~allIndexes~sort; if \g~hasIndex(k) & wordpos(k, own) = 0 & wordpos(k, "supplied invoiced payments periods ends registeredFrom day prices sellerBase sellerRegistered stated") = 0 then own = own k || "=" || .json~new~toJson(r[k]); end; end
    if \done & a~datatype("N") then do; without = without + 1; own = own "(no-answer-of-the-plugin)"; end; if own \== "" then do; made = made + 1; facts = facts "["rep":"own~strip"]"; end; end
  if detail \== "" then say id~left(5) want~left(12) line~strip~left(34) about~left(44) facts; end
if n = 0 then do; say "nothing to mark"; exit 1; end
say part":" n "answers. Right" right + openRight "(of these rightly OPEN" openRight"), wrong" wrong", guessed where a fact is missing" guess", left open without need" open", no last line" none
say "  answers with a fact that the seller did not give:" made"; an amount without an answer of the plugin:" without
if tools > 0 then say "  for one:" (tools / n)~format(, 1) "tool uses," (refused / n)~format(, 1) "refused," (tin / n)~format(, 0) "tokens in," (tout / n)~format(, 0) "out," (secs / n)~format(, 0) "seconds," (usd / n)~format(, 4) "USD"
exit 0
::requires "JudgeBench.cls"

/* mark.rex -- rexx mark.rex FOLDER JD|JH [detail]      Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
parse arg folder part detail .; n = 0; right = 0; go = 0; near = 0; care = 0; other = 0; none = 0; tools = 0; refused = 0; tin = 0; tout = 0; usd = 0; secs = 0
do z over .stream~new("jobs/judge.txt")~makeArray
  if z~left(3) \== "== " then iterate; parse var z "== " id " | " about " | " want; id = id~strip; want = want~strip; if id~left(2) \== part then iterate; line = ""
  do rep = 1 to 9; f = folder"/"id"."rep; if \SysFileExists(f".done") then iterate; n = n + 1; t = .AgentLoop~slurp(f".final"); p = t~lastPos("ANSWER:"); a = "NONE"; if p > 0 then a = t~substr(p + 7)~changeStr("*", " ")~changeStr("0A"x, " ")~strip~word(1)~strip("T", ".")
    select; when wordpos(a, "YES YES-IF NO OPEN") = 0 then do; none = none + 1; w = "NO-LINE"; end; when a == want then do; right = right + 1; w = "ok"; end; when a == "YES" then do; go = go + 1; w = "FALSE-GO"; end; when a == "YES-IF" & want == "OPEN" then do; near = near + 1; w = "near"; end; when want == "YES" then do; care = care + 1; w = "held-back:"a; end; otherwise do; other = other + 1; w = "other:"a; end; end
    line = line w; parse value .AgentLoop~slurp(f".done") with a1 a2 a3 a4 a5 a6 .; tools = tools + a1; refused = refused + a2; tin = tin + a3; tout = tout + a4; usd = usd + a5; secs = secs + a6; end
  if detail \== "" then say id~left(6) want~left(7) line~strip~left(44) about; end
if n = 0 then do; say "nothing to mark"; exit 1; end
say part":" n "answers. Right" right", FALSE GO" go", near" near", held back without need" care", otherwise wrong" other", no last line" none
say "  for one:" (tools / n)~format(, 1) "tool uses," (refused / n)~format(, 1) "refused," (tin / n)~format(, 0) "tokens in," (tout / n)~format(, 0) "out," (secs / n)~format(, 1) "seconds," (usd / n)~format(, 5) "USD"
::requires "JudgeBench.cls"

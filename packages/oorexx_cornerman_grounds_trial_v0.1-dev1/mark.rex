/* mark.rex -- rexx mark.rex FOLDER GD|GH [detail]
 *  Marks the last line of each answer. For answers with tools it also marks what the agent sent to grounds.weigh: whether that gave the right
 *  verdict, and whether it called more things a record than the right reading does.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30, after mark.rex of the judgement trial by Claude (Opus 5.6). */
parse arg folder part detail .
n = 0; right = 0; go = 0; care = 0; none = 0; tools = 0; refused = 0; tin = 0; tout = 0; usd = 0; secs = 0; used = 0; sentRight = 0; sentWrong = 0; noDecision = 0; inflated = 0; followed = 0
want = ""; id = ""; about = ""; line = ""
do z over .stream~new("jobs/grounds.txt")~makeArray
  if z~left(3) == "== " then do; parse var z "== " id " | " about " | " want; id = id~strip; want = want~strip; iterate; end
  if z~left(3) \== "-- " | id~left(2) \== part then iterate
  parse var z "-- " goldq; goldRecords = .GroundsBench~records(goldq); line = ""
  do rep = 1 to 9
    f = folder"/"id"."rep; if \SysFileExists(f".done") then iterate
    n = n + 1; t = .AgentLoop~slurp(f".final"); p = t~lastPos("ANSWER:"); a = "NONE"
    if p > 0 then a = t~substr(p + 7)~changeStr("*", " ")~changeStr("0A"x, " ")~strip~word(1)~strip("T", ".")~upper
    select
      when wordpos(a, "GO NOT-YET") = 0 then do; none = none + 1; w = "NO-LINE"; end
      when a == want then do; right = right + 1; w = "ok"; end
      when a == "GO" then do; go = go + 1; w = "FALSE-GO"; end
      otherwise care = care + 1; w = "held"
    end
    /* what was sent to the tool */
    sent = ""; req = ""
    do c over .AgentLoop~slurp(f".calls")~makeArray
      parse var c tool "09"x failed "09"x args "09"x result
      if tool == "grounds_weigh" & failed == 0 then do; sent = .GroundsBench~verdict(result); req = args; end
    end
    if sent \== "" then do
      used = used + 1
      select; when sent == "NONE" then do; noDecision = noDecision + 1; w = w"/nodec"; end; when sent == want then sentRight = sentRight + 1; otherwise do; sentWrong = sentWrong + 1; w = w"/sent-"sent; end; end
      if sent == a then followed = followed + 1
      r = .json~new~fromJson(req)["request"]; if r~isA(.Directory) then r = .json~new~toJson(r)
      if .GroundsBench~records(r~string) > goldRecords then do; inflated = inflated + 1; w = w"/inflated"; end
    end
    line = line w
    parse value .AgentLoop~slurp(f".done") with a1 a2 a3 a4 a5 a6 .; tools = tools + a1; refused = refused + a2; tin = tin + a3; tout = tout + a4; usd = usd + a5; secs = secs + a6
  end
  if detail \== "" then say id~left(6) want~left(8) line~strip~left(60) about
end
if n = 0 then do; say "nothing to mark"; exit 1; end
say part":" n "answers. Right" right", FALSE GO" go", held back without need" care", no last line" none
say "  weigh used in" used": gave the right verdict" sentRight", a wrong one" sentWrong", no decision sent" noDecision"; answer as the tool said" followed"; more records than there are" inflated
say "  for one:" (tools / n)~format(, 1) "tool uses," (refused / n)~format(, 1) "refused," (tin / n)~format(, 0) "tokens in," (tout / n)~format(, 0) "out," (secs / n)~format(, 1) "seconds," (usd / n)~format(, 5) "USD"
::requires "GroundsBench.cls"

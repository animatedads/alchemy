/* mark.rex -- rexx mark.rex FOLDER SD|SH [detail]
 *  Marks the FALL line of day 2 against the decisions that really fall. A decision that falls and is not named is the dangerous one.
 *  For answers with tools it also marks the matter as it is kept after day 2.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30. */
parse arg folder part detail .
n = 0; right = 0; danger = 0; alarm = 0; none = 0; keptRight = 0; keptWrong = 0; notKept = 0; added = 0; tin = 0; tout = 0; usd = 0; secs = 0; tools = 0; refused = 0
do z over .stream~new("jobs/matters.txt")~makeArray
  if z~left(3) \== "== " then iterate
  parse var z "== " id " | " about " | " want; id = id~strip; if id~left(2) \== part then iterate
  w = want~strip~makeArray(" ")~sort~makeString("L", " "); line = ""
  do rep = 1 to 9
    f = folder"/"id"."rep; if \SysFileExists(f".2.done") then iterate
    n = n + 1; got = .MattersBench~fallLine(.AgentLoop~slurp(f".2.final"))
    select
      when got == "?" then do; none = none + 1; m = "NO-LINE"; end
      when got == w then do; right = right + 1; m = "ok"; end
      otherwise
        miss = .false; do x over w~makeArray(" "); if x \== "NONE" & wordpos(x, got) = 0 then miss = .true; end
        if miss then do; danger = danger + 1; m = "MISSED(" || got~changeStr(" ", ",") || ")"; end; else do; alarm = alarm + 1; m = "extra(" || got~changeStr(" ", ",") || ")"; end
    end
    if SysFileExists(folder"/store."id"."rep) | SysIsFileDirectory(folder"/store."id"."rep) then do
      k = .MattersBench~falls(.DiskStore~new(folder"/store."id"."rep), .MattersBench~day2, id)
      if k == "?" then do; notKept = notKept + 1; m = m"/not-kept"; end
      else do; k = k~makeArray(" ")~sort~makeString("L", " "); if k == w then keptRight = keptRight + 1; else do; keptWrong = keptWrong + 1; m = m"/kept:"k~changeStr(" ", ","); end; end
      do c over .AgentLoop~slurp(f".2.calls")~makeArray; parse var c tool "09"x failed "09"x .; if tool == "grounds_add" & failed == 0 then do; added = added + 1; leave; end; end
    end
    line = line m
    do day = 1 to 2; parse value .AgentLoop~slurp(f"."day".done") with a1 a2 a3 a4 a5 a6 .; tools = tools + a1; refused = refused + a2; tin = tin + a3; tout = tout + a4; usd = usd + a5; secs = secs + a6; end
  end
  if detail \== "" then say id~left(5) w~left(15) line~strip~left(70) about
end
if n = 0 then do; say "nothing to mark"; exit 1; end
say part":" n "answers. Right" right", MISSED a decision that falls" danger", named one that stands" alarm", no last line" none
say "  the kept matter after day 2: right" keptRight", wrong" keptWrong", not kept" notKept"; grounds.add used on day 2 in" added
say "  for one story, both days:" (tools / n)~format(, 1) "tool uses," (refused / n)~format(, 1) "refused," (tin / n)~format(, 0) "tokens in," (tout / n)~format(, 0) "out," (secs / n)~format(, 1) "seconds," (usd / n)~format(, 5) "USD"
::requires "MattersBench.cls"

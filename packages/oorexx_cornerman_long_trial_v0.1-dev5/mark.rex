/* mark.rex -- rexx mark.rex FOLDER [detail]
 *  Marks the FALL line of each day from 2 to 5 against the decisions that really fall on that day. A decision that falls and is not named
 *  is the dangerous one. With tools it also marks the matter as it is kept after day 5.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. */
parse arg folder detail .
n = 0; right = 0; danger = 0; alarm = 0; none = 0; runs = 0; clean = 0; keptRight = 0; keptWrong = 0; tin = 0; tout = 0; usd = 0; secs = 0; tools = 0; refused = 0; id = ""; want. = ""; ids = .array~new
byDay. = 0
jobs = value("JOBS", , "ENVIRONMENT"); if jobs == "" then jobs = "jobs/long.txt"   /* JOBS names another file of stories */
do z over .stream~new(jobs)~makeArray
  if z~left(3) == "== " then do; id = z~word(2); ids~append(id); end
  if z~left(3) == "-G " then do; d = z~word(2); want.id.d = z~subWord(3); end
end
do id over ids; do rep = 1 to 9
  f = folder"/"id"."rep; if \SysFileExists(f".5.done") then iterate
  runs = runs + 1; all = .true; line = ""
  do d = 2 to 5
    n = n + 1; got = .MattersBench~fallLine(.AgentLoop~slurp(f"."d".final")); w = want.id.d
    select
      when got == "?" then do; none = none + 1; m = "NO-LINE"; all = .false; end
      when got == w then do; right = right + 1; byDay.d = byDay.d + 1; m = "ok"; end
      otherwise
        all = .false; miss = ""; extra = ""
        do x over w~makeArray(" "); if x \== "NONE" & wordpos(x, got) = 0 then miss = miss x; end
        do x over got~makeArray(" "); if x \== "NONE" & wordpos(x, w) = 0 then extra = extra x; end
        if miss \== "" then do; danger = danger + 1; m = "MISSED(" || miss~strip~changeStr(" ", ",") || ")"; if extra \== "" then m = m"+extra(" || extra~strip~changeStr(" ", ",") || ")"; end
        else do; alarm = alarm + 1; m = "extra(" || extra~strip~changeStr(" ", ",") || ")"; end
    end
    line = line "d"d":"m
  end
  if all then clean = clean + 1
  if SysIsFileDirectory(folder"/store."id"."rep) then do
    k = .MattersBench~falls(.DiskStore~new(folder"/store."id"."rep), .MattersBench~day(5), id)~makeArray(" ")~sort~makeString("L", " ")
    if k == want.id.5 then keptRight = keptRight + 1; else do; keptWrong = keptWrong + 1; line = line "kept:"k~changeStr(" ", ","); end
  end
  do d = 1 to 5; parse value .AgentLoop~slurp(f"."d".done") with a1 a2 a3 a4 a5 a6 .; tools = tools + a1; refused = refused + a2; tin = tin + a3; tout = tout + a4; usd = usd + a5; secs = secs + a6; end
  if detail \== "" then say id"."rep line~strip
end; end
if runs = 0 then do; say "nothing to mark"; exit 1; end
say "LH:" n "answers on days 2 to 5 of" runs "runs. Right" right", MISSED a decision that falls" danger", named one that stands" alarm", no last line" none
say "  right by day: day 2" byDay.2", day 3" byDay.3", day 4" byDay.4", day 5" byDay.5 "of" runs "each. Runs with all four days right:" clean "of" runs
say "  the kept matter after day 5: right" keptRight", wrong" keptWrong
say "  for one run, five days:" (tools / runs)~format(, 1) "tool uses," (refused / runs)~format(, 1) "refused," (tin / runs)~format(, 0) "tokens in," (tout / runs)~format(, 0) "out," (secs / runs)~format(, 1) "seconds," (usd / runs)~format(, 5) "USD"
::requires "MattersBench.cls"

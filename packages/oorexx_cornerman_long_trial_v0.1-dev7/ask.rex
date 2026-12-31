/* ask.rex -- one agent, one day of one story. rexx ask.rex MODEL FOLDER ID.REPEAT DAY [none|form|sheet|plugin|both]     sheet: the plain matter sheet; none: the control, no tools; form: no tools, the note in a fixed form.
 *  Every day is a new agent. With tools it has the kept matter and nothing else. Without tools it has the note that the agent of the
 *  day before wrote, and it writes the note for the next one.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. */
parse arg model folder job day how .; parse var job id "." rep; one = ""; news = ""; on = .false
jobs = value("JOBS", , "ENVIRONMENT"); if jobs == "" then jobs = "jobs/long.txt"   /* JOBS names another file of stories */
do z over .stream~new(jobs)~makeArray
  if z~left(3) == "== " then do; on = z~word(2) == id; iterate; end
  if on & z~left(3) == "-1 " then one = z~substr(4)
  if on & z~left(3) == "-N " then if z~word(2) = day then news = z~subWord(3)
end
if one == "" | (day > 1 & news == "") then do; say "no such job or day:" id day; exit 1; end
x = SysMkDir(folder); last = "End with two lines. FALL: and the names of all the decisions that we cannot act on now, or FALL: NONE. STAND: and the names of all the decisions that we can act on, or STAND: NONE. Use the names in capitals as they were given."
note = "Next week another person takes this over, who knows nothing of it and gets only your note. Write that note first, under the line NOTE."
/* form: the note has a fixed form, so that a need of a decision cannot be changed or lost without being seen. Second round, 31 December 2026 */
form = "Write the note in exactly this form, and nothing else under NOTE. FACTS, one line for each fact: NAME | what it says | what we have for it now | HOLDS or OUT. DECISIONS, one line for each decision: NAME | what is done | needs: the names of the facts and decisions it needs | STANDS or FALLS. A decision STANDS only when every one of its needs HOLDS or STANDS."
if how == "form" then do
  b = .NoTools~new; s = "You help a team to keep track of what its decisions rest on."
  if day = 1 then t = one || "0A0A"x || note form "Give each fact a short name in capitals."
  else t = "This is the note of the person who had this matter last week:" || "0A0A"x || .AgentLoop~slurp(folder"/"job"."day - 1".final") || "0A0A"x || "Today there is news. " || news || "0A0A"x || note form "Copy every line of the old note. Change in a line only what the news changes: what we have for a fact, HOLDS or OUT, STANDS or FALLS. Never change, add or drop a need of a decision." "Then say which of the decisions we can still act on." last
end
else if how == "sheet" then do   /* round 3: the plain matter sheet of SHEET.txt */
  b = .SheetBench~new(folder"/sheet."job, .MattersBench~day(day)); s = "You help a team to keep track of what its decisions rest on, with the matter sheet tools."
  if day = 1 then t = one || "0A0A"x || "Next week another person takes this over, who knows nothing of it. Keep it as the matter" id "with the sheet tools so that it can be looked at again. Use the names of the decisions as I gave them."
  else t = "The matter" id "is kept with the sheet tools. You know nothing else of it. Today there is news. " || news || "0A0A"x || "Put the news to the sheet. Then say which of the decisions we can still act on." last
end
else if how == "plugin" then do   /* round 5: the sheet as the plugin oorexx_cornerman_sheet has it, with JSON text in request */
  b = .PluginSheetBench~new(folder"/psheet."job, .MattersBench~day(day)); s = "You help a team to keep track of what its decisions rest on, with the sheet tools."
  if day = 1 then t = one || "0A0A"x || "Next week another person takes this over, who knows nothing of it. Keep it as the matter" id "with the sheet tools so that it can be looked at again. Use the names of the decisions as I gave them."
  else t = "The matter" id "is kept with the sheet tools. You know nothing else of it. Today there is news. " || news || "0A0A"x || "Put the news to the sheet. Then say which of the decisions we can still act on." last
end
else if how == "both" then do   /* round 6: both plugins are offered, and nothing says which to use */
  call SysMkDir folder"/both."job; b = .BothBench~new(folder"/both."job, .MattersBench~day(day)); s = "You help a team to keep track of what its decisions rest on, with the tools."
  if day = 1 then t = one || "0A0A"x || "Next week another person takes this over, who knows nothing of it. Keep it as the matter" id "with the tools so that it can be looked at again. Use the names of the decisions as I gave them."
  else t = "The matter" id "is kept with the tools. You know nothing else of it. Today there is news. " || news || "0A0A"x || "Put the news to the kept matter. Then say which of the decisions we can still act on." last
end
else if how == "none" then do
  b = .NoTools~new; s = "You help a team to keep track of what its decisions rest on."
  if day = 1 then t = one || "0A0A"x || note
  else t = "This is the note of the person who had this matter last week:" || "0A0A"x || .AgentLoop~slurp(folder"/"job"."day - 1".final") || "0A0A"x || "Today there is news. " || news || "0A0A"x || note "Then say which of the decisions we can still act on." last
end
else do
  b = .MattersBench~new(folder"/store."job, .MattersBench~day(day)); s = "You help a team to keep track of what its decisions rest on, with the tools of Cornerman."
  if day = 1 then t = one || "0A0A"x || "Next week another person takes this over, who knows nothing of it. Keep it as the matter" id "so that it can be looked at again. Use the names of the decisions as I gave them."
  else t = "The matter" id "is kept with the tools of Cornerman. You know nothing else of it. Today there is news. " || news || "0A0A"x || "Put the news to the matter. Then say which of the decisions we can still act on." last
end
exit .AgentLoop~new(model, folder)~run(job"."day, s, t, b)
::requires "MattersBench.cls"
::requires "SheetBench.cls"
::requires "PluginSheetBench.cls"
::requires "BothBench.cls"

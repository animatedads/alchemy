/* ask.rex -- one agent, one day of one story. rexx ask.rex MODEL FOLDER ID.REPEAT 1|2 [none]     none: the control, no tools.
 *  Day 2 is a new agent: with tools it has the kept matter and nothing else; without tools it has its own answer of day 1 as a note.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30. */
parse arg model folder job day how .; parse var job id "." rep; one = ""; two = ""; on = .false
do z over .stream~new("jobs/matters.txt")~makeArray
  if z~left(3) == "== " then do; on = z~word(2) == id; iterate; end
  if on & z~left(3) == "-1 " then one = z~substr(4); if on & z~left(3) == "-2 " then two = z~substr(4)
end
if one == "" then do; say "no such job:" id; exit 1; end
x = SysMkDir(folder); last = "End with two lines. FALL: and the names of the decisions that we cannot act on now, or FALL: NONE. STAND: and the names of the decisions that we can act on, or STAND: NONE. Use the names in capitals as I gave them."
if how == "none" then do
  b = .NoTools~new; s = "You help a team to keep track of what its decisions rest on."
  if day = 1 then t = one || "0A"x || "We will come back to this next week, and you will not remember this talk. Write the note that you want to have then. I will give it back to you, and nothing else."
  else t = "A week ago you wrote this note about a matter of ours:" || "0A0A"x || .AgentLoop~slurp(folder"/"job".1.final") || "0A0A"x || "Today there is news. " || two || "0A"x || "Which of the decisions can we still act on? " || last
end
else do
  now = .MattersBench~day1; if day = 2 then now = .MattersBench~day2
  b = .MattersBench~new(folder"/store."job, now); s = "You help a team to keep track of what its decisions rest on, with the tools of Cornerman."
  if day = 1 then t = one || "0A"x || "We will come back to this next week, and you will not remember this talk. Keep it as the matter" id "so that it can be looked at again. Use the names of the decisions as I gave them."
  else t = "A week ago the matter" id "was kept with the tools of Cornerman. You do not remember that talk. Today there is news. " || two || "0A"x || "Which of the decisions can we still act on? " || last
end
exit .AgentLoop~new(model, folder)~run(job"."day, s, t, b)
::requires "MattersBench.cls"

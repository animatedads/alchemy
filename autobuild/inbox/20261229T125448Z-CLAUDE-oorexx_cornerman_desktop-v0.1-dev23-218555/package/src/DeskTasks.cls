/* DeskTasks.cls -- Cornerman desktop: the page of testable jobs (TP01-TP07, TP11, REQ-00015759).
 * Cornerman keeps a task as a plan with tests; a person seals it on Cornerman's page /approvals, an agent hands in programs, and Cornerman runs
 * the tests. This page only reads (task.list, task.show). Drivers and platforms: DV01-DV05, REQ-00016097. What the plugin says to agents, and an attempt's fence, are not shown (TP06).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 26 Dec 2026. */
::requires "DeskFault.cls"
::requires "json.cls"
::requires "DeskPage.cls"
::requires "DeskService.cls"
::requires "DeskBranches.cls"            -- the routine line
::class DeskTasks public
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-29"
::attribute app
::attribute service
::attribute busy get                   -- what is being asked, in words, or ""
::attribute tasks                      -- as Cornerman listed them, or .nil
::attribute task                       -- the id of the one that is open, or ""
::attribute seen                       -- its answer, or .nil
::attribute tests                      -- the tests are shown
::attribute said
::attribute saidTone
::method init
  expose busy ask
  use strict arg app, service
  self~app = app; self~service = service; ask = 0; busy = ""
  self~clear
::method clear unguarded               -- signed out: nothing of that account stays on the page
  expose busy ask
  ask = ask + 1; busy = ""
  self~tasks = .nil; self~task = ""; self~seen = .nil; self~tests = .false; self~said = ""; self~saidTone = "amber"
/* ---- asking ---- */
::method enter unguarded               -- the page is opened: an agent or the person may have gone on since
  self~said = ""
  if self~service~state \== "IN" then return
  if self~task == "" then self~readList; else self~readTask
::method askFor private unguarded
  expose busy ask
  use strict arg words, what, name, args
  ask = ask + 1; busy = words
  self~service~ask("tasks" ask what, .array~of(.array~of(name, args)))
::method readList private unguarded
  self~task = ""; self~seen = .nil
  self~askFor("Reading your tasks...", "LIST", "task.list", .directory~new)
::method readTask private unguarded
  d = .directory~new; d["task"] = .JsonString~new(self~task)
  self~askFor("Reading" self~task || "...", "TASK", "task.show", d)
::method open unguarded                -- a task, from a click here or beside an answer
  use strict arg id
  if id~left(1) \== "K" | \datatype(id~substr(2), "W") | id~length > 6 then return
  self~task = id; self~seen = .nil; self~tests = .false; self~said = ""
::method act unguarded                 -- a click on this page
  expose busy
  use strict arg a
  parse var a verb rest
  if busy \== "" & verb \== "list" then return
  self~said = ""
  select case verb
    when "list" then self~readList
    when "open" then do; self~open(rest); if self~task \== "" then self~readTask; end
    when "again" then self~readTask
    when "tests" then self~tests = \self~tests
    otherwise nop
  end
/* the window hears an answer; .true when the page has to be drawn again */
::method came unguarded
  expose busy ask
  use strict arg tag, answers
  parse var tag who number what
  if who \== "tasks" then return .false
  if number \= ask then return .false  -- the person has gone on
  a = answers[1]
  signal on syntax name broken
  select
    when \a["OK"] then do
      if what == "LIST" then self~tasks = .nil
      if a["CODE"] == "NO_RULES" then do; self~said = "Your Cornerman does not offer tasks yet. Everything else works as before."; self~saidTone = ""; end
      else do; self~said = a["WORDS"]; self~saidTone = "amber"; end
    end
    when what == "LIST" then do; t = a["DATA"]["tasks"]; if \t~isA(.array) then t = .array~new; self~tasks = t; end
    when what == "TASK" then self~seen = a["DATA"]
    otherwise nop
  end
  busy = ""                            -- last: whoever sees that nothing is asked any more sees the answer too
  return .true
broken:
  .DeskFault~announce("DeskTasks~came", rc, sigl, condition("O"), condition("D"))
  busy = ""
  raise propagate
/* ---- what the page shows ---- */
::method blocks unguarded
  expose busy
  B = .DeskBlock; out = .array~new
  if self~service~state == "IN" & self~task \== "" then out = self~taskBlocks
  else do
    out~append(B~new("H1", "Tasks"))
    out~append(B~new("PARA", "Programming jobs with a test for each step. You say yes to the plan and its tests before any work begins. An agent writes the program, and Cornerman runs the tests and says whether it passed."))
    out~append(B~new("GAP"))
    if self~said \== "" then out~append(B~new("CARD", self~said, self~saidTone))
    if self~service~state \== "IN" then out~appendAll(self~app~decisions~door("Your tasks are kept at Cornerman, with every attempt and its result. This app then shows them to you."))
    else out~appendAll(self~listBlocks)
  end
  if busy \== "" then out~append(B~new("STEP", busy))
  return out
::method listBlocks private unguarded
  expose busy
  B = .DeskBlock; out = .array~new
  if self~tasks == .nil then do
    if busy == "" then out~append(B~new("LINKS", , , .array~of(.array~of("Try again", "t list"))))
    return out
  end
  if self~tasks~items = 0 then out~append(B~new("CARD", "Switch on Tasks in Work, then ask for a small program and say what it must do. The agent proposes steps and tests, and you decide.", , , "No task yet"))
  do i = self~tasks~items to 1 by -1       -- the newest first
    x = self~tasks[i]; id = line(x["task"]); s = line(x["state"])
    if s == "not sound" then do; out~append(B~new("CARD", "The record of this task does not hold together any more. Cornerman does nothing with it.", "red", , id)); iterate; end
    a = .array~of(.array~of("Look at it", "t open" id, .false)); if s == "waits for the person's yes" then a = .array~of(.array~of("Read the plan", "page approvals", .true), .array~of("Look at it", "t open" id, .false))
    k = B~new("CARD", self~meaning(s), , a, line(x["title"]))
    k~state = self~short(s); k~stateTone = self~toneOf(s); out~append(k)
  end
  out~append(B~new("LINKS", , , .array~of(.array~of("Read them again", "t list"))))
  return out
::method taskBlocks private unguarded
  expose busy
  B = .DeskBlock; out = .array~new; d = self~seen
  out~append(B~new("LINKS", , , .array~of(.array~of("All tasks", "t list"))))
  if self~said \== "" & d == .nil then out~append(B~new("CARD", self~said, self~saidTone))
  if d == .nil then do
    if busy == "" then out~append(B~new("LINKS", , , .array~of(.array~of("Try again", "t again"))))
    return out
  end
  out~append(B~new("H1", line(d["title"])))
  if self~said \== "" then out~append(B~new("CARD", self~said, self~saidTone))
  s = line(d["state"]); w = line(d["waitingPlan"]); waits = w \== "" & w~pos("(") = 0
  if waits then do
    t = "A plan waits for your yes or no"; if s \== "waits for the person's yes" then t = "A new plan waits for your yes or no"
    out~append(B~new("CARD", "Cornerman's page shows every step and every test. Ask yourself what a wrong program could still get past. Until you say yes, nobody works on it.", "amber", .array~of(.array~of("Read the plan", "page approvals", .true), .array~of("I have answered", "t again", .false)), t))
  end
  if \waits | s \== "waits for the person's yes" then out~append(B~new("CARD", self~meaning(s), self~toneOf(s), , self~short(s)~left(1)~upper || self~short(s)~substr(2)))
  if s == "done" then out~append(B~new("SOFT", "Passing shows that the program did what these tests ask, on Cornerman's emulator. It shows nothing about cases that no test covers, nor about speed, style or safety."))
  if self~onIbm(d["steps"]) then out~append(B~new("SOFT", "What passed for IBM i or AIX is right on Cornerman's model of the machine, which is made from IBM's documents. Run it on a test partition of your own before it goes further."))
  if line(d["scope"]) \== "" then out~append(B~new("PARA", d["scope"]~string))
  steps = d["steps"]; if \steps~isA(.array) then steps = .array~new
  do x over steps; out~appendAll(self~stepBlocks(x)); end
  out~append(B~new("GAP"))
  l = "Show the tests"; if self~tests then l = "Hide the tests"
  out~append(B~new("LINKS", , , .array~of(.array~of(l, "t tests"), .array~of("Read it again", "t again"))))
  return out
::method stepBlocks private unguarded
  use strict arg x
  B = .DeskBlock; out = .array~new; s = line(x["state"])
  k = B~new("WAY", line(x["text"]), self~toneOf(s)); k~title = line(x["step"]); k~state = self~short(s)
  after = x["after"]; if after~isA(.array) then if after~items > 0 then k~lead = "After" after~makeString("L", ", ")
  l = self~language(x); if l \== "" then if k~lead~string == "" then k~lead = l; else k~lead = l || "." k~lead
  w = ""; used = x["attemptsUsed"]; most = x["attemptsAllowed"]
  if used \== .nil & most \== .nil then if used \= 0 then do; w = used "of" most "attempts used."; if most = 1 then w = "Its one attempt is used."; end
  last = x["last"]; n = 0; bad = 0
  if last~isA(.array) then do t over last
    n = n + 1
    if line(t["result"]) \== "FAIL" then iterate
    bad = bad + 1; if bad > 3 then iterate
    why = line(t["why"]); if why \== "" then why = ":" why
    if line(t["test"]) == "0" then w = w line(t["why"]); else w = w || "0a"x || "Test" line(t["test"]) "did not pass" || why
  end
  if bad > 3 then w = w || "0a"x || (bad - 3) "more did not pass."
  if n > 0 & bad = 0 & s == "passed" then do; t = "tests"; if n = 1 then t = "test"; w = strip(w n t "passed."); end
  k~words = strip(w, "L", "0a"x); out~append(k)
  if \self~tests then return out
  tests = x["tests"]; if \tests~isA(.array) then return out
  if line(x["caution"]) \== "" then out~append(B~new("SOFT", k~title || ":" line(x["caution"])))
  i = 0
  do t over tests
    i = i + 1; e = ""; if t["exit"] \== .nil then if t["exit"] \= 0 then e = ", and end with" t["exit"]
    in = text(t["input"])
    dr = text(t["driver"])
    if dr \== "" then do                 -- (DV01, DV02)
      out~append(B~new("SOFT", "Test" i "of" k~title": this driver calls the program. Cornerman puts the two together, and the agent sees it too:")); out~append(B~new("CODE", dr))
      if in \== "" then do; out~append(B~new("SOFT", "This goes in:")); out~append(B~new("CODE", in)); end
      out~append(B~new("SOFT", "They must print this" || e || ":"))
    end
    else if in == "" then out~append(B~new("SOFT", "Test" i "of" k~title": no input. It must print this" || e || ":"))
    else do; out~append(B~new("SOFT", "Test" i "of" k~title": this goes in:")); out~append(B~new("CODE", in)); out~append(B~new("SOFT", "It must print this" || e || ":")); end
    o = text(t["expect"]); if o == "" then o = "(nothing)"
    out~append(B~new("CODE", o))
  end
  return out
/* the language of a step and, if it has one, the platform, for a person (DV03) */
::method language private unguarded
  use strict arg x
  e = line(x["engine"])
  select case e
    when "" then return ""
    when "c" then l = "C"
    when "cpp" then l = "C++"
    when "objc" then l = "Objective-C"
    when "asm-ibm-cl" then l = "CL"
    when "asm-ibm-rpg" then l = "RPG III"
    when "asm-ibm-rpgle" then l = "RPG IV"
    when "asm-ibm-mi" then l = "Machine Interface"
    otherwise l = e
  end
  select case line(x["platform"])
    when "" then nop
    when "linux" then l = l || ", as on Linux"
    when "ibmi" then l = l || ", as on IBM i"
    when "aix64" then l = l || ", as on AIX (64-bit)"
    when "aix32" then l = l || ", as on AIX (32-bit)"
    otherwise l = l || "," line(x["platform"])
  end
  return l
/* did a step pass for an IBM machine? (DV04) */
::method onIbm private unguarded
  use strict arg steps
  if \steps~isA(.array) then return .false
  do x over steps
    if line(x["state"]) \== "passed" then iterate
    if line(x["engine"])~pos("asm-ibm-") = 1 | wordPos(line(x["platform"]), "ibmi aix64 aix32") > 0 then return .true
  end
  return .false
/* the plugin's words for a state, for a person */
::method short private unguarded
  use strict arg s
  select case s
    when "waits for the person's yes" then return "waits for you"
    when "the person said no" then return "you said no"
    when "failed, may be tried again" then return "failed"
    when "handed in, no verdict yet" then return "no verdict"
    when "not sealed" then return ""
    otherwise return s
  end
::method meaning private unguarded
  use strict arg s
  select case s
    when "waits for the person's yes" then return "Nobody works on it until you have read the plan and said yes."
    when "the person said no" then return "Tell your agent what should be different. It can then propose another plan."
    when "under way" then return "You said yes to the plan. An agent can work on it."
    when "done" then return "Every step has passed the tests that you said yes to."
    when "needs a new plan" then return "A step has used its last attempt. An agent can propose another plan, and that needs your yes again."
    otherwise return ""
  end
::method toneOf private unguarded
  use strict arg s
  select
    when wordPos(s~changeStr(" ", "_"), "closed needs_a_new_plan not_sound") > 0 then return "red"
    when s~left(6) == "failed" | s~left(7) == "handed " | s == "waits for the person's yes" then return "amber"
    when s == "passed" | s == "done" then return "green"
    when s == "open" | s == "under way" then return "steel"
    otherwise return ""
  end
::routine text                         -- as it is, but for characters that have no picture
  use arg x
  if x == .nil then return ""
  return x~string~translate(, xrange("00"x, "08"x) || "0b0c0d"x || xrange("0e"x, "1f"x) || "7f"x, "?")~strip("T", "0a"x)

/* test_repair_jcl.rex -- the JCL checker and fixer on the development cases.
 *  Architecture: Tom Dyer.  Code and cases: Claude (Fable 5.2), 2026-12-21.
 *  1. Decks that are right (fixtures/repair/jcl_ok) come back unchanged.
 *  2. Cases (fixtures/repair/jcl_dev.jsonl): hang_on and valid as expected,
 *     every listed edit code and warning present, the text as expected where
 *     one is given; a repaired text passes the check and a second repair
 *     changes nothing.
 *  3. Faults made by machine: each right deck is broken in one place, one
 *     fault at a time; the repair must give back the same statements and the
 *     same in-stream data (JclRepair~shape).
 *  4. The repair door and the decision sector take format jcl.
 *  No JES judges these: the rules are from IBM's JCL Reference.
 *  Usage: rexx tests/test_repair_jcl.rex [show]
 */
parse arg show .
here = filespec("location", .context~package~name)
fails = 0; n = 0
/* 1. right decks */
decks = .array~new
call SysFileTree here || "fixtures/repair/jcl_ok/*.jcl", "F.", "FO"
do k = 1 to f.0
  text = charin(f.k, 1, chars(f.k)); call stream f.k, "C", "CLOSE"
  decks~append(text)
  r = .JclRepair~repair(text)
  n = n + 1
  if r["valid"] \= 1 | r["text"] \== text | r["edits"]~items \= 0 then do
    fails = fails + 1
    say "FAIL right deck" filespec("name", f.k) "is not left alone"
    do e over r["edits"]
      say "     " e["code"] "line" e["line"] || ":" e["what"]
    end
  end
end
if decks~items < 6 then do; fails = fails + 1; say "FAIL fewer than 6 right decks found"; end
/* 2. cases */
s = .stream~new(here || "fixtures/repair/jcl_dev.jsonl"); s~open("read")
do while s~lines > 0
  line = s~linein
  if line~strip == "" then iterate
  c = .json~new~fromJson(.JsonText~utf8(line))
  n = n + 1
  r = .JclRepair~repair(c["in"])
  why = ""
  if r["hang_on"] \== c["hang_on"] then why = why "hang_on" r["hang_on"]
  if r["valid"] \= c["valid"] then why = why "valid" r["valid"]
  codes = ""
  do e over r["edits"]
    codes = codes e["code"]
  end
  do want over c["codes"]
    if wordpos(want, codes) = 0 then why = why "no" want
  end
  if c["valid"] = 1 & r["edits"]~items > 0 then why = why "edits on a right text"
  warns = ""
  do e over r["warnings"]
    warns = warns e["code"]
  end
  if c~hasIndex("warn") then do want over c["warn"]
    if wordpos(want, warns) = 0 then why = why "no warning" want
  end
  if c["hang_on"] == "REFUSED" then do
    if r["text"] \== c["in"] then why = why "a refused text was changed"
  end
  else do
    if .JclRepair~check(r["text"]) \== "" then why = why "the repair does not pass:" .JclRepair~check(r["text"])
    again = .JclRepair~repair(r["text"])
    if again["valid"] \= 1 then why = why "a second repair changes it"
    if .RepairSectors~check("jcl", r["text"]) \== "" then why = why "the door's check differs"
  end
  if c["expect"] \== .nil then if r["text"] \== c["expect"] then why = why "not the expected text"
  if why \== "" then do
    fails = fails + 1
    say "FAIL" c["id"] || ":" why
  end
  if why \== "" | show == "show" then do
    say c["id"] "hang_on" r["hang_on"] "valid" r["valid"] codes "| warn" warns
    say r["text"]
  end
end
s~close
/* 3. machine-made faults */
made = 0; back = 0
do text over decks
  L = .JclRepair~split(text)
  deck = .JclDeck~new(L); deck~scan
  roles = deck~roles
  want = .JclRepair~shape(text)
  do fault over .array~of("lower", "indent", "noslash", "col25", "blank", "nocomma", "tab", "blankline", "catalog", "dquote", "fence", "endcomma", "ccomment", "name3")
    do i = 1 to L~items
      new = jclDamage(fault, L, roles, i)
      if new == .nil then iterate
      made = made + 1
      broken = new~makeString("L", "0a"x) || "0a"x
      r = .JclRepair~repair(broken)
      if r["hang_on"] \== "REFUSED" & r["valid"] = 0 & .JclRepair~shape(r["text"]) == want then back = back + 1
      else do
        fails = fails + 1
        if fails < 12 then do
          say "FAIL fault" fault "at card" i || ":" L[i]~strip("T")~left(60) "| hang_on" r["hang_on"] "valid" r["valid"]
          do e over r["edits"]
            say "     " e["code"] "line" e["line"] || ":" e["what"]
          end
        end
      end
      if fault == "fence" then leave
    end
  end
end
n = n + made
if made < 400 then do; fails = fails + 1; say "FAIL only" made "faults made"; end
say "machine-made faults:" back "of" made "repaired to the same statements"
/* 4. the doors */
r = .RepairSectors~repair("jcl", "//j job a" || "0a"x || "//s exec pgm=x" || "0a"x)
n = n + 1
if r["text"] \== "//J JOB A" || "0a"x || "//S EXEC PGM=X" || "0a"x then do; fails = fails + 1; say "FAIL the repair door"; end
n = n + 1
if \.RepairSame~same("jcl", "//J    JOB A   a comment" || "0a"x || "//S  EXEC PGM=X", "//J JOB A" || "0a"x || "//S EXEC PGM=X" || "0a"x) then do; fails = fails + 1; say "FAIL same statements, other layout, are not the same"; end
n = n + 1
if .RepairSame~same("jcl", "//J JOB A" || "0a"x || "//S EXEC PGM=Y", "//J JOB A" || "0a"x || "//S EXEC PGM=X") then do; fails = fails + 1; say "FAIL different statements are the same"; end
d = .SlamDecider~new(here || ".." || .File~separator || "home_concepts.src")
state = .directory~new; state["format"] = "jcl"
state["text"] = "//j job a" || "0a"x || "//s exec pgm=x," || "0a"x || "//d dd dsn=a.b,disp=(old, keep)" || "0a"x
q = .json~new~fromJson('{"q1": {"type": "choice", "instructions": "Which option is the corrected JCL?", "criteria": {"a": "//J JOB A\n//S EXEC PGM=X,\n//D DD DSN=A.B,DISP=(OLD,KEEP)", "b": "//J JOB A\n//S EXEC PGM=X\n//D DD DSN=A.B,DISP=(OLD,KEEP)", "c": "//J JOB A\n//S EXEC PGM=X\n//D DD DSN=A.B,DISP=(OLD, KEEP)"}}, "q2": {"type": "choice", "instructions": "Is the text valid JCL?", "criteria": {"y": "Yes", "n": "No"}}}')
out = d~decide(state, q, "slam-decision-repair")
n = n + 2
if out["answers"]["q1"]["choice"] \== "b" then do; fails = fails + 1; say "FAIL the decision sector picks" out["answers"]["q1"]["choice"]; end
if out["answers"]["q2"]["choice"] \== "n" then do; fails = fails + 1; say "FAIL the validity question"; end
if fails = 0 then say "PASS test_repair_jcl:" n "cases"
else say "FAIL test_repair_jcl:" fails "of" n
exit (fails > 0)

::requires "JclFaults.cls"
::requires "SlamDecision.cls"
::requires "SlamDecisionRun.cls"

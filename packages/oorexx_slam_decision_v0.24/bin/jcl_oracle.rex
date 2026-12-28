/* jcl_oracle.rex -- check the JCL checker and fixer against a real JES2.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-21.
 *
 *  Usage:  rexx bin/jcl_oracle.rex MVSDIR KEYFILE [CASES.jsonl]
 *  With CASES, only those cases go to JES2 (bin/jcl_fuzz.rex makes some).
 *  MVSDIR: see JesOracle.cls. Three kinds of deck go to JES2:
 *    R  the right decks of tests/fixtures/repair/jes_ok
 *    V  the cases of tests/fixtures/repair/jes_cases.jsonl
 *    F  every one-place fault JclFaults makes in the R decks
 *    and, for each V and F deck SLAM repairs, SLAM's repair of it.
 *  KEYFILE gets one JSON line a deck: id, kind, in, verdict, messages, and
 *  the verdict on the repair. The JES keys are JES's; SLAM's own answers are
 *  compared here and printed, and not written to the file.
 */
parse arg mvs keyFile only .
if keyFile = "" then do; say "usage: rexx bin/jcl_oracle.rex MVSDIR KEYFILE"; exit 2; end
here = filespec("location", .context~package~name) || "../"
logging = .SlamDecisionLogging~new("", .true)
log = logging~loggerFor(.JesOracle~new(mvs, .nil), "RUN")
rows = .array~new
fix = here || "tests/fixtures/repair/"
call SysFileTree fix || "jes_ok/*.jcl", "F.", "FO"
if only \== "" then f.0 = 0
do k = 1 to f.0
  s = .stream~new(f.k); s~open("read"); t = s~charin(1, s~chars); s~close
  id = filespec("name", f.k)~changeStr(".jcl", "")
  rows~append(row("R", id, id, t))
  L = .JclRepair~split(t)
  deck = .JclDeck~new(L); deck~scan
  roles = deck~roles
  do fault over .JclFaults~kinds~makeArray(" ")
    do i = 1 to L~items
      new = jclDamage(fault, L, roles, i)
      if new == .nil then iterate
      rows~append(row("F", id || "." || fault || "." || i, fault "at card" i || ":" L[i]~strip("T")~left(50)~strip, new~makeString("L", "0a"x) || "0a"x))
      if fault == "fence" then leave
    end
  end
end
cases = fix || "jes_cases.jsonl"
if only \== "" then cases = only
s = .stream~new(cases); s~open("read")
do while s~lines > 0
  line = s~linein
  if line~strip == "" then iterate
  c = .json~new~fromJson(.JsonText~utf8(line))
  rows~append(row("V", c["id"], c["what"], c["in"]))
end
s~close
/* job names: J00001A the deck, J00001B its repair */
jobs = .array~new
n = 0
do r over rows
  n = n + 1
  r["a"] = "J" || right(n, 5, "0") || "A"; r["b"] = "J" || right(n, 5, "0") || "B"
  jobs~append(job(r["a"], r["in"]))
  p = .JclRepair~repair(r["in"])
  r["slam"] = p
  if r["kind"] \== "R" & p["valid"] = 0 & p["hang_on"] \== "REFUSED" then jobs~append(job(r["b"], p["text"]))
end
log~log(.Log~INFO, rows~items "decks," jobs~items "jobs for JES2")
jes = .JesOracle~new(mvs, log)
jes~start
got = jes~judge(jobs)
jes~stop
s = .stream~new(keyFile); s~open("write replace")
do r over rows
  g = got[r["a"]]
  d = .directory~new
  d["id"] = r["id"]; d["kind"] = r["kind"]; d["what"] = r["what"]; d["in"] = r["in"]
  d["verdict"] = g["verdict"]; d["messages"] = g["messages"]
  d["listing"] = g["listing"]
  if got~hasIndex(r["b"]) then do
    d["repair_verdict"] = got[r["b"]]["verdict"]
    d["repair_messages"] = got[r["b"]]["messages"]
    d["repaired"] = r["slam"]["text"]
  end
  if g["verdict"] == "ACCEPT" then if .JesOracle~misread(r["in"], g["listing"]) then d["verdict"] = "MISREAD"
  s~lineout(.json~new~toJson(d)~changeStr("0a"x, " "))
end
s~close
log~log(.Log~INFO, "keys written to" keyFile)
logging~close
exit 0

::routine row
  use strict arg kind, id, what, text
  d = .directory~new; d["kind"] = kind; d["id"] = id; d["what"] = what; d["in"] = text
  return d

/* the deck under a job name of its own: the name field of its first JOB
   card is replaced; its case and column are left alone */
::routine job
  use strict arg name, text
  d = .directory~new; d["name"] = name
  do 1
    L = text~makeArray("0a"x)
    t = text
    do k = 1 to L~items
      w = L[k]~strip~translate(" ", "09"x)
      if w~left(2) == "//" & w~word(2)~upper == "JOB" then do
        old = w~word(1)~substr(3)
        nm = name
        if old == old~lower then nm = name~lower
        at = L[k]~pos(old)
        rest = L[k]~substr(at + old~length)
        /* the columns after the name stay where they are */
        pad = old~length - nm~length
        if pad > 0 then rest = copies(" ", pad) || rest
        if pad < 0 then if rest~left(-pad + 1)~strip == "" then rest = rest~substr(-pad + 1)
        L[k] = L[k]~left(at - 1) || nm || rest
        t = L~makeString("L", "0a"x) || "0a"x
        leave
      end
    end
  end
  d["text"] = t
  return d

::requires "JesOracle.cls"
::requires "JclFaults.cls"
::requires "RepairJcl.cls"
::requires "SlamDecisionRun.cls"

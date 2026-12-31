/* replay.rex -- the check that Cornerman Bench asks of every engine
 *  (REQ-00014889): from the last step to the first, stop before each twice;
 *  line, variables, objects and the writes so far must be the same. The one
 *  run that writes everything down must say the same as the stops. Then all
 *  of it with one value changed by hand.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
parse source . . me
here = me~left(me~lastPos("/")); n = 0; bad = 0; stops = 0
call SysFileTree here"replay/*.m", "f.", "FO"
do i = 1 to f.0
  src = slurp(f.i); name = filespec("name", f.i)
  call whole name, .OcSession~new(src), ""
  if name == "bench.m" then do
    s = .OcSession~new(src); r = s~toLine(20); at = s~position
    r = s~change("main", "rate", "2.5"); call check "the changed value shows", var(r, "main", "rate"), 2.5
    call check "it is marked", r["ledger"]~lastItem[7] r["ledger"]~lastItem[4], "OUTSIDE rate"
    call whole name "changed", s, "sum 60 150.0 -60 5 cents" || "0a"x
    call one src, at, "main", "label", '@"all"', "all 60 30.0 -60 5 cents"
    call one src, at, "main", "c", '"pence"', "sum 60 30.0 -60 5 pence"
    call one src, at, "main", "all", "nil", "sum 0 0.0 60 5 cents"
    call no src, at, "main", "rate", "much", "CHANGE_DOES_NOT_FIT"
    call no src, at, "main", "nothing", "1", "CHANGE_NOT_LIVE"
    call no src, at, "total", "sum", "1", "CHANGE_NOT_LIVE"
    call no src, at, "main", "changes", "3000000000", "CHANGE_DOES_NOT_FIT"
    call no src, at, "main", "all", "7", "CHANGE_DOES_NOT_FIT"
    s = .OcSession~new(src); r = s~toLine(9); r = s~step; r = s~step; r = s~step
    r = s~change("total", "sum", "1000"); call check "in a function further up", var(r, "total", "sum") r["state"][1][1] r["state"][2][3], "1000 total 22"
    s = .OcSession~new(src); r = s~toLine(7); r = s~change("put:", "_balance", 7); call check "an ivar of self", var(r, "main", "a")~word(1) s~finish["output"]~word(2), "Account 67"
    r = .OcSession~new(src)~record; k = .set~new; do e over r["recording"]~events; k~put(e[4]); end
    call check "kinds of events", k~allItems~sort~toString("L", " "), "ALLOC FOREVER FREE READ RELEASE RETAIN WRITE"
    a = 0; do e over r["recording"]~events; if e[4] == "ALLOC" then a = a + 1; if e[4] == "FREE" | e[4] == "FOREVER" then a = a - 1; end
    call check "all that was made is freed or for ever", a, 0
  end
end
say (n - bad) "of" n "replay checks right," stops "stops"
exit bad > 0
/* every step, backwards, twice, against the one recorded run */
whole:
  parse arg , , output; label = arg(1); s = arg(2)
  r = s~record; rec = r["recording"]; led = r["ledger"]
  if output \== "" then call check label "output", r["output"], output
  call check label "ends", r["outcome"], "RETURN"
  call check label "a record of every step", rec~steps, r["steps"]
  do p = rec~steps to 1 by -1
    a = stopped(p); b = stopped(p); c = s~goTo(p); stops = stops + 2
    if text(a) \== text(b) then call check label "step" p "twice", "differs", "the same"
    if a["steps"] \= p | text(a) \== text(c) then call check label "step" p "and the record", "differ", "agree"
    do q = 1 to a["ledger"]~items; if words2(a["ledger"][q]) \== words2(led[q]) then do; call check label "step" p "write" q, "differs", "the same"; leave; end; end
  end
  call check label "went back to the start", p, 0
  return
stopped:                         /* a run of its own, with the changes by hand */
  eng = .OcEngine~new; eng~keepLedger = .true; eng~stopAt = arg(1)
  do ch over rec~madeFrom["changes"]; eng~change(ch[1], ch[2], ch[3], ch[4]); end
  return eng~run(rec~madeFrom["source"])
one:
  s = .OcSession~new(arg(1)); r = s~change(arg(3), arg(4), arg(5), arg(2)); r = s~finish
  call check arg(4) "=" arg(5), r["output"]~strip("T", "0a"x), arg(6)
  return
no:
  s = .OcSession~new(arg(1)); r = s~change(arg(3), arg(4), arg(5), arg(2))
  call check arg(4) "=" arg(5) "refused", r["outcome"] r["code"], "REFUSE" arg(6)
  return
text: return words2(.array~of(arg(1)["steps"], arg(1)["line"], arg(1)["state"], arg(1)["objects"], arg(1)["ledger"], arg(1)["output"]))
check:
  n = n + 1
  if arg(2) \== arg(3) then do; bad = bad + 1; say "WRONG" arg(1) || ": wanted" arg(3) "and got" arg(2); end
  return
var: procedure
  use arg r, func, name
  do f over r["state"]; if f[1] == func then do v over f[2]; if v[1] == name then return v[2]; end; end
  return "not there"
::requires "OcDebug.cls"
::routine words2                 /* any nesting of arrays as text */
  use strict arg x
  if \x~isA(.array) then return "<" || x || ">"
  b = .mutableBuffer~new("["); do y over x; b~append(words2(y)); end
  return b~append("]")~string
::routine slurp                                  /* a file read whole and closed: autobuild allows 1,024 open files */
  parse arg f; t = charin(f, 1, chars(f)); call stream f, "c", "close"; return t

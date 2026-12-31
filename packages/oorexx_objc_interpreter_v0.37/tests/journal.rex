/* journal.rex [FILE ..] -- the journal against two witnesses that know nothing
 *  of it. Every step of each program (every fifth, if it has more than 5,000): its state must be that of keepTrace; at
 *  up to 12 steps all of the answer must be that of a run stopped there. Then
 *  the frozen text: the same after going about, the same when loaded, the
 *  same when run again, and refused when anything in it is changed.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
parse source . . me
here = me~left(me~lastPos("/")); files = .sysCArgs; n = 0; bad = 0; steps = 0; stopped = 0
all = files~items = 0; if all then do d over .array~of("replay", "same", "random_kept", "every", "apple")
  call SysFileTree here || d"/*.m", "f.", "FO"; do i = 1 to f.0; files~append(f.i); end
end
if all then do; call SysFileTree here"projects/*", "f.", "DO"; do i = 1 to f.0; files~append(f.i); end; end
do file over files
  if SysIsFileDirectory(file) then src = gather(.array~of(file)); else src = slurp(file); name = filespec("name", file); input = ""; if SysFileExists(file".input") then input = slurp(file".input")
  e = .OcEngine~new; e~input = input; e~keepJournal = .true; r = e~run(src); rec = r["recording"]
  e = .OcEngine~new; e~input = input; e~keepTrace = .true; t = e~run(src)["trace"]
  if name == "bench.m" then do; bench = src; long = rec~freeze; end
  call check name "ends as without a journal", (r["code"] == "INTERNAL"), 0
  call check name "steps", rec~steps, t~items
  z = rec~freeze; wrong = 0
  every = 1; if rec~steps > 5000 then every = 5              /* a long one: every fifth step, or this takes longer than all the rest */
  do p = rec~steps to 1 by -every
    steps = steps + 1
    if text(rec~at(p)["state"]) \== text(t[p][3]) then do; wrong = p; leave; end
  end
  call check name "first step that differs from the trace", wrong, 0
  do p = 1 to rec~steps by max(1, rec~steps % 12)
    v = rec~at(p); stopped = stopped + 1
    e = .OcEngine~new; e~input = input; e~keepLedger = .true; e~stopAt = p; x = e~run(src)
    do k over .array~of("outcome", "line", "what", "steps", "mode", "output", "state", "objects", "ledger", "log", "notes")
      if text(x[k]) \== text(v[k]) then call check name "step" p k, text(v[k]), text(x[k])
    end
  end
  call check name "frozen the same after going about", rec~freeze == z, 1
  l = .OcRecording~load(z); p = max(1, rec~steps % 2)
  call check name "loaded, frozen again", l~freeze == z, 1
  call check name "loaded, looked at", text(l~at(p)["state"]) text(l~at(p)["objects"]) text(l~at(p)["ledger"]), text(rec~at(p)["state"]) text(rec~at(p)["objects"]) text(rec~at(p)["ledger"])
  w = .OcWriter~new(60000000); e = .OcEngine~new; e~input = input; e~writer = w; x = e~run(src); y = w~text
  call check name "written while it runs", y == rec~text, 1
  call check name "and read", .OcRecording~read(y)~freeze == z, 1
  if name~left(6) \== "random" & n // 5 = 0 then call check name "run again", l~confirm(.OcEngine~new), 1
end
if bench~isA(.string) then if bench \== "BENCH" then do
  /* the journal of the KL10 emulator, given the same changes */
  parse value long with "0a"x "STEP" .; j = .OcRecorder~new~journal; k10 = .JournalPointedState~new; pts = .array~new; now = .array~new
  do x over long~makeArray("0a"x)
    if x~word(1) == "STEP" | x~word(1) == "LAST" | x~word(1) == "SHA256" then do; if x~word(1) == "STEP" & x~word(2) > 1 | (x~word(1) \== "STEP" & pts~items = j~items & now~items > 0) then call both; now = .array~new; end
    if x~left(2) == "P " then do; parse var x 3 a "00"x b; now~append(.array~of(a, b)); end
    if x~left(2) == "D " then now~append(.array~of(x~substr(3), .nil))
  end
  call check "KL10 journal, steps", pts~items, .OcRecording~load(long)~steps; wrong = 0
  do i = 1 to 200
    p = random(1, pts~items); j~moveTo(p); k10~journalMoveTo(pts[p]); same = k10~items = j~allIndexes~items
    do a over j~allIndexes; if k10~at(a) \== j~at(a) then same = 0; end
    if \same then wrong = p
  end
  call check "KL10 journal, 200 jumps", wrong, 0
  l = .OcRecording~load(long); call check "confirmed", l~confirm(.OcEngine~new), 1
  call check "one letter changed", refused(long~changeStr("sum 60", "sum 61")), "its SHA-256 is not that of its text"
  call check "cut off", refused(long~left(5000)), "it has no SHA-256"
  call check "another schema", refused(again(long, "OBJC_RECORDING/2", "OBJC_RECORDING/3")), "the schema is OBJC_RECORDING/3"
  call check "a step gone", refused(again(long, "0a"x || "STEP 7 ", "0a"x || "STEP 8 "))~word(1), "step"
  call check "a line unknown", refused(again(long, "0a"x || "MODE ", "0a"x || "MOOD "))~word(1), "line"
  call check "no source", refused(again(long, "0a"x || "SOURCE ", "0a"x || "META x "))~word(2), "source"
  s = .OcSession~new(bench); s~horizon = 10; r = s~toLine(20); r = s~change("main", "rate", "2.5"); at = s~position
  call check "a change, seen", text(r["state"])~pos("<rate><2.5>") > 0, 1
  r = s~finish; r = s~back; r = s~goTo(at); call check "still there from behind", text(r["state"])~pos("<rate><2.5>") > 0, 1
  m = .directory~new; m["case"] = "two" || "0a"x || "lines \ and more"; z = s~record["recording"]~freeze(m); l = .OcRecording~load(z)
  call check "remarks kept", l~meta["case"], m["case"]; call check "a changed run, confirmed", l~confirm(.OcEngine~new) l~madeFrom["changes"]~items, "1 1"
  h = s~history(s~goTo(at)["objects"][1][1]); call check "a history begins", h[1][3], "ALLOC"
  o = s~result["objects"][1]; last = ""; do x over h; if x[4] \== "" then last = x[4]; end; call check "and ends at the count", last, o[4]
  s = .OcSession~new("int main() { int i = 0; while (1) { i++; } return 0; }"); r = s~goTo(50); r = s~back
  call check "a loop without an end", r["steps"] s~recording~steps, "49 2000"
  r = s~goTo(2001); call check "past the horizon", r["steps"] s~recording~steps, "2001 4000"
  s = .OcSession~new("int main() { char *c = " || '"a\001b";' || " int x = 1; return x; }"); r = s~goTo(3); call check "a byte like our own mark", r["state"][1][2][1][2]~c2x, '"a'~c2x || "01" || 'b"'~c2x
  e = .OcEngine~new; e~keepJournal = .true; e~failAlloc = 1; l = e~run(bench)["recording"]; call check "faults are kept", l~madeFrom["setUp"] l~confirm(.OcEngine~new), "faults 1"
  e = .OcEngine~new; e~keepJournal = .true; e~hook = .Quiet~new; l = e~run(bench)["recording"]; call check "a hook cannot be", l~madeFrom["setUp"] refusedConfirm(l), "hook it"
end
say (n - bad) "of" n "journal checks right:" steps "steps against the trace," stopped "stopped runs"
exit bad > 0
both:
  j~append(now); e = k10~beginEdit; do c over now; if c[2] == .nil then e~remove(c[1]); else e~put(c[1], c[2]); end
  pts~append(e~commit); return
again: procedure                 /* changed, and given a right SHA-256 */
  use arg t, a, b
  t = t~left(t~lastPos("SHA256 ") - 1); p = t~pos(a); t = t~left(p - 1) || b || t~substr(p + a~length)
  return t || "SHA256" .OcRecording~digest(t) || "0a"x
refused: procedure
  use arg t
  signal on syntax
  l = .OcRecording~load(t); return "taken"
syntax: return condition("O")~additional[1]~changeStr("not a whole recording: ", "")
refusedConfirm: procedure
  use arg l
  signal on syntax
  signal on syntax name notRun
  return l~confirm(.OcEngine~new)
notRun: return condition("O")~additional[1]~word(1)
check:
  n = n + 1
  if arg(2) \== arg(3) then do; bad = bad + 1; say "WRONG" arg(1) || ": wanted" arg(3)~left(700)~strip "and got" arg(2)~left(700)~strip; end
  return
::requires "OcDebug.cls"
::requires "tests/lib/JournalPointedState.cls"
::class Quiet
::method before
  return .true
::routine text
  use strict arg x
  if \x~isA(.array) then return "<" || x || ">"
  b = .mutableBuffer~new("["); do y over x; b~append(text(y)); end
  return b~append("]")~string
::requires "../bin/files.cls"
::routine slurp                                  /* a file read whole and closed: autobuild allows 1,024 open files */
  parse arg f; t = charin(f, 1, chars(f)); call stream f, "c", "close"; return t

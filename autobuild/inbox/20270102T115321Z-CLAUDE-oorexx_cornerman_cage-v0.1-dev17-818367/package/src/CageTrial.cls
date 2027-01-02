/* CageTrial.cls - setup, tests and matches inside a network that runs.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 1 January 2027, after Match.cls of Steel Cage.
 * It lives in the sealed process beside the cage.  The steps of the cage are:  setup | what was done | (match) faults | what was done. */
::requires "CageSheet.cls"
::options digits 20
::class CageTrial public
::constant SLICE 20                        /* seconds after which a test answers with what it has */
::attribute base get                       /* rewind goes back to this many steps */
::attribute playing get
::attribute troubles get
::method init; expose cage sheet base first playing troubles marks kept began; use strict arg cage, text; sheet = .CageSheet~fromText(text); playing = .false; troubles = .array~new; marks = .directory~new; kept = .directory~new; base = 0; first = 0; began = sheet~setup
::method fresh                             /* the sheet as the design has it now. In a match it stays as it was when the match began */
  expose sheet playing; use strict arg text; if \playing then sheet = .CageSheet~fromText(text)
::method settle                            /* the setup, when the network stands */
  expose cage sheet base first troubles
  do s over sheet~setup; w = self~sure(s); if w \== "" & troubles~items < 20 then troubles~append(s~left(120)~strip "|" w~left(200)~strip); end; first = cage~steps~items; base = first
::method sure private                      /* -> "" or why the step was not taken */
  expose cage; use strict arg s; signal on syntax name no; o = cage~do(s); do l over o~makeArray("0A"x); if l~abbrev("%") | l~pos("Invalid input") > 0 then return l; end; return ""
no: w = condition("O")~message; if w == .nil then w = condition("O")~errortext; return w
::method mark; expose cage marks; use strict arg what; marks[cage~steps~items + 1] = what      /* of the next step: key, test */
::method markOf; expose marks; use strict arg i; return marks[i]
::method wound; expose cage marks; do k over marks~allIndexes; if k > cage~steps~items then marks~remove(k); end
::method back; expose cage base; use strict arg n; o = cage~rematch(min(max(0, n), cage~steps~items - base)); self~wound; return o
::method seen                              /* in a match: what a person there would see, not what the cage knows */
  expose playing; use strict arg t; if \playing then return t; o = .array~new
  do l over t~makeArray("0A"x)
    if l~abbrev("NO CONNECTION") then l = "Connection failed: the host does not answer."; else if l~abbrev("THE LINE IS GONE") then l = "Connection lost."
    else if l~abbrev("PING FAIL") | l~abbrev("PING OK") | l~abbrev("TCP CONNECTED") | l~abbrev("% TCP connect") then iterate; o~append(l)
  end; return o~toString("L", "0A"x)
::method built                             /* what was typed at machines since the switching on -> .array of steps, how many others there were, and why: by tests, at a screen, power and cables */
  expose cage first marks; o = .array~new; n = 0; tests = 0; screens = 0; all = cage~steps
  do i = first + 1 to all~items; s = all[i]; m = s~left(max(0, s~pos(":") - 1)); w = s~word(1)~lower; ok = \marks~hasIndex(i) & m \== "" & m~pos(" ") = 0 & s~substr(m~length + 2)~strip \== ""
    screen = marks[i] == "key"; if ok then if \cage~has(m) then ok = .false; else if cage~thing(m)~hasMethod("SCREEN") | cage~thing(m)~hasMethod("WEBPAGE") then do; ok = .false; screen = .true; end
    if ok then o~append(s); else do; n += 1; if marks~hasIndex(i) & \screen then tests += 1; else if screen then screens += 1; end; end; return .array~of(o, n, self~whys(tests, screens, n - tests - screens))
::method whys private                      /* numbers only: what was typed at a terminal can be a password */
  o = .array~new; do i = 1 to 3; if arg(i) > 0 then o~append(arg(i) .array~of("typed by tests", "at a terminal or in a browser", "power and cables")[i]); end; return o~toString("L", ", ")
::method setup; expose began; return began      /* that it was switched on with */
/* ---- tests ---- */
::method plain private; use strict arg t; r = .array~new; do l over t~makeArray("0A"x); if l~strip \== "" & \l~strip~abbrev("vtp revision") then r~append(l~strip("T")); end; return r~toString("L", "0A"x)
::method ask private                       /* what a check types -> what comes */
  expose cage; use strict arg c; self~mark("[test]" c~name); signal on syntax name no; return self~plain(self~seen(cage~do(c~step)))
no: w = condition("O")~message; if w == .nil then w = condition("O")~errortext; return w
::method one private                       /* one check -> passed, failed or skipped, and what came */
  expose cage playing kept; use strict arg c; d = .directory~new; d["name"] = c~name; d["machine"] = c~machine; d["line"] = c~line; d["expect"] = c~expect; d["kind"] = c~kind; d["came"] = ""; d["why"] = ""
  if \playing then if c~late | c~kind == "same" then do; d["result"] = "skipped"; d["why"] = "it counts in a match only"; return d; end
  if \cage~has(c~machine) then do; d["result"] = "failed"; d["why"] = c~machine "is not in this network"; return d; end
  t = self~ask(c); d["came"] = self~some(t, c~expect)
  select case c~kind
    when "has" then ok = t~pos(c~expect) > 0
    when "not" then do; ok = t~pos(c~expect) = 0; if cage~isOff(c~machine) then do; ok = .false; d["why"] = c~machine "has no power, and its silence proves nothing"; end; end
    otherwise do; ok = t == kept[c~name]; if \ok then d["why"] = "it is not as it was before the faults"; end
  end
  d["result"] = word("failed passed", 1 + ok); return d
::method some private                      /* at most 1500 characters; the place that matters is in them */
  use strict arg t, x; if t~length <= 1500 then return t; p = 0; if x \== "" then p = t~pos(x); if p > 1200 then return "..." t~substr(p - 600, 1400) "..."; return t~left(1450) "..."
::method test                              /* from check number n on, for about SLICE seconds */
  expose sheet; use strict arg n; o = .array~new; all = sheet~checks; t0 = .DateTime~new~fullDate; i = n; do while i <= all~items; o~append(self~one(all[i])); i += 1; if .DateTime~new~fullDate - t0 > self~SLICE * 1000000 then leave; end
  d = .directory~new; d["results"] = o; d["next"] = .CageNumber~new(0); if i <= all~items then d["next"] = .CageNumber~new(i); return d
/* ---- a match ---- */
::method play                              /* back to the start, all well?, then the faults */
  expose cage sheet base first playing kept; if playing then raise syntax 93.900 array("the match runs already. Rewind takes you back to where it began; over ends it"); if sheet~faults~items = 0 then raise syntax 93.900 array("this test sheet has no fault, so there is nothing to play. Its checks run with test")
  if sheet~checks~items = 0 then raise syntax 93.900 array("this test sheet has no check, so nobody could tell who wins"); if cage~steps~items > first then do; x = cage~rematch(cage~steps~items - first); self~wound; end
  playing = .true; kept~empty; do c over sheet~checks; if c~kind == "same" then if cage~has(c~machine) then kept[c~name] = self~ask(c); end; bad = ""
  do c over sheet~checks; if c~late then iterate; d = self~one(c); if d["result"] \== "passed" then bad = bad"; "c~name; end
  if bad \== "" then do; self~leaveIt; raise syntax 93.900 array("the network is not well before the match begins. These checks do not pass:" bad~substr(3)); end
  do f over sheet~faults; w = self~sure(f); if w \== "" then do; self~leaveIt; raise syntax 93.900 array("a fault of this match cannot be done here:" w); end; end; base = cage~steps~items; return ""
::method over; expose playing; if \playing then raise syntax 93.900 array("no match runs"); self~leaveIt; return ""
::method leaveIt private; expose cage base first playing kept; playing = .false; kept~empty; base = first; x = cage~rematch(cage~steps~items - first); self~wound

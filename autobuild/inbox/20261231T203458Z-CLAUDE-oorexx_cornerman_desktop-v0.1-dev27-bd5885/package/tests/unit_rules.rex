/* unit_rules.rex -- the standing rules of the project, held against the source of this app (SH01-SH06, REQ-00016373): no known pitfall
 * (Boston Crab's checker), no "+ 0", every class says its version and its last change, and no "signal on" whose handler is silent.
 * Then: what an announced fault looks like. Architecture and rules: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
.local~n = 0; .local~bad = 0; parse source . . me; here = filespec("location", me); nl = "0a"x
call SysFileTree here"../src/*.cls", "f.", "FO"; files = .array~new; do i = 1 to f.0; files~append(f.i); end; files~append(here"../cornerman.rex")
traps = ""; zero = ""; silent = ""; nameless = ""; handlers = 0
do f over files
  s = .stream~new(f); s~open("read"); l = s~arrayIn; s~close; name = filespec("name", f)
  do x over .RexxPitfallChecker~new~check(l); traps = traps name || ":" || x~line x~rule; end
  waits = ""; want = .false; classes = 0; versions = 0; changes = 0
  do i = 1 to l~items
    c = plain(l[i])
    if plusZero(c) then zero = zero name":"i
    if c~word(1) == "::class" & c~caselessWordPos("public") > 0 then classes = classes + 1
    if c~pos("module_version") > 0 then versions = versions + 1
    if c~pos("module_lastChanged") > 0 then changes = changes + 1
    p = c~caselessPos("signal on "); if p > 0 then do; parse value c~substr(p) with . . . "name" waits .; waits = waits~strip("T", ";"); handlers = handlers + 1; if waits == "" then silent = silent name":"i; end
    if waits \== "" & c~strip~caselessEquals(waits":") then do
      ahead = ""; do j = i + 1 to min(i + 2, l~items); ahead = ahead l[j]; end
      if ahead~pos(".DeskFault~announce(") = 0 & ahead~pos(".error~lineout(") = 0 then silent = silent name":"i
      waits = ""
    end
    if c~left(2) == "::" & c~word(1) \== "::class" then nop
    if waits \== "" & (c~word(1) == "::method" | c~word(1) == "::routine") then do; silent = silent name":"i; waits = ""; end       -- its label was not found
  end
  if f~right(4) == ".cls" & (versions = 0 | changes = 0) then nameless = nameless name
end
call ok "SH06 no known pitfall in" files~items "files", traps == "", traps
call ok "SH06 no + 0", zero == "", zero
call ok "SH01 none of" handlers "handlers is silent", silent == "" & handlers > 35, silent
call ok "every file says its version and its last change", nameless == "", nameless
call ok "the checks themselves notice", plusZero("x = n + 0") & plusZero("return n +0;") & \plusZero("n + 0.5") & \plusZero("n + 01x") & \plusZero(plain("say 'n + 0'")) & \plusZero("x + 0c")
/* what is written */
log = .Kept~new; .DeskFault~log = log; call wrong "the secret words"; l = log~lines
call ok "SH01 place, rc, sigl, condition, number", l~items = 1 & l[1]~pos("handled in here~wrong: rc 41, sigl") = 1 & l[1]~pos("condition SYNTAX, error 41.1, raised in unit_rules.rex line") > 0, l[1]
call ok "SH02 not the text of the error", l[1]~pos("secret") = 0
.DeskFault~announce("quiet", 0, 0, .nil); call ok "nothing happened, nothing is said", l~items = 1
do 30; call wrong "x"; end; call ok "SH03 at most 20 lines of one place", l~items = 20 & l[20]~pos("No more of this place is written") > 0, l~items
o = .directory~new; o["CONDITION"] = "USER ODD"; .DeskFault~announce("other", 1, 2, o, "their words"); call ok "SH02 of D only its length", l~items = 21 & l[21]~pos("D of 11 characters") > 0 & l[21]~pos("their") = 0, l[l~items]
.DeskFault~log = .Broken~new; call wrong2; call ok "SH04 a log that fails stops nothing", .true
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
wrong: procedure; use arg x; signal on syntax name w1; y = x + 1; return
w1:
  .DeskFault~announce("here~wrong", rc, sigl, condition("O"), condition("D")); return
wrong2: procedure; signal on syntax name w2; y = "a" + 1; return
w2:
  .DeskFault~announce("there", rc, sigl, condition("O")); return
plain: procedure                        -- a line without its strings and its remark at the end
  use arg l
  o = ""; q = ""
  do i = 1 to l~length; c = l~subChar(i)
    if q \== "" then do; if c == q then q = ""; iterate; end
    if c == "'" | c == '"' then do; q = c; o = o || "~"; iterate; end
    if l~substr(i, 2) == "--" then leave
    o = o || c
  end
  return o
plusZero: procedure
  use arg l
  p = 1
  do forever
    p = l~pos("+", p); if p = 0 then return .false
    r = l~substr(p + 1)~strip("L"); p = p + 1
    if r~left(1) == "0" then if r~substr(2, 1)~verify(xrange("ALNUM") || "._") > 0 then return .true
  end
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(900)~strip; end
  return
::class Kept
::attribute lines
::method init; self~lines = .array~new
::method note; self~lines~append(arg(1))
::class Broken
::method note; raise syntax 93.900 array("no")
::requires "DeskFault.cls"
::requires "LoggingCore.cls"
::requires "PitfallChecker.cls"

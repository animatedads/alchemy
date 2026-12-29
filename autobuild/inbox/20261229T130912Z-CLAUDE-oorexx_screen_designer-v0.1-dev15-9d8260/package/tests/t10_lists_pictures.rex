/* t10_lists_pictures.rex -- RPG IV programs in the RPG view: one works a list (subfile), one draws with GDDM.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).   usage: rexx t10_lists_pictures.rex PLUGINS          */
parse arg plugins .
.local~checks = 0; .local~fails = 0
here = filespec("location", .context~package~name)
.OodUi~use("en")
host = .OodPluginHost~new(plugins); host~enable("rpg")
pr = .OodProject~new("Shop")
do n over .array~of("WRKCUST.rpgle", "CHART.rpgle", "WRKSCR.dspf"); s = .stream~new(here"../examples/"n); pr~addDoc(n~makeArray(".")[1], n, s~charIn(1, s~chars)); s~close; end
v = host~viewOpen("rpg", "rpg", pr)

a = host~viewAct(v, "run", 1, ""); d = shown(1)
call check "the list waits, with the program's records", a~pos("waits at the screen CUSTC") > 0 & d~pos("1001    Customer 1                            199.75-") > 0, a d
call check "  five of seven, and More...", d~pos("Customer 5") > 0 & d~pos("Customer 6") = 0 & d~pos("More...") > 0, d
a = host~viewAct(v, "send", 1, "OPT.2=4; PAGEDOWN"); d = shown(1)
call check "Page Down turns the page without the program", a~pos("waits") > 0 & d~pos("Customer 7") > 0 & d~pos("Customer 2") = 0 & d~pos("Bottom") > 0, a d
a = host~viewAct(v, "send", 1, "OPT.6=2"); d = shown(1)
call check "Enter: READC has the records of both pages, the last one is on the screen", d~pos("1006    Customer 6                               .00") > 0, a d
a = host~viewAct(v, "send", 1, "PAGEUP"); d = shown(1)
call check "  the other was updated too", d~pos("1002    (deleted)                                .00") > 0 & d~pos("Customer 1 ") > 0, a d
a = host~viewAct(v, "send", 1, "PAGEDOWN"); a = host~viewAct(v, "send", 1, "PAGEDOWN"); d = shown(1)
call check "Page Down at the end is the program's: it loads five more", d~pos("Customer 8") > 0 & d~pos("Customer 10") > 0 & d~pos("More...") > 0, a d
a = host~viewAct(v, "send", 1, "OPT.9=5")
call check "a choice that VALUES does not have is refused at the keys", shown(1) == d & a~pos("must be one of") > 0, a
a = host~viewAct(v, "send", 1, "F3"); d = shown(1)
call check "F3 ends it; one was deleted", a~pos("ran to its end") > 0 & d~pos("DSPLY    1") > 0, a d

a = host~viewAct(v, "run", 2, ""); d = shown(2)
call check "the chart waits at its picture", a~pos("waits at a picture") > 0, a
call check "  the sketch has the bars, the texts are listed", d~pos("████") > 0 & d~pos("  Four values") > 0 & d~pos("  500.00") > 0 & d~pos("F3=Exit") > 0, d
a = host~viewAct(v, "send", 2, "X=1; F3"); call check "  a picture has no fields", a~pos("no fields") > 0, a
a = host~viewAct(v, "send", 2, "F99"); call check "  nor a key F99", a~pos("is not a key") > 0, a
a = host~viewAct(v, "send", 2, "*PICTURE"); s = pr~docNamed("CHARTPIC1")
call check "*PICTURE keeps it as an SVG document", s \== .nil, a
if s \== .nil then call check "  with lines, letters and bars", s~text~length > 40000 & s~text~right(6)~pos("svg>") > 0, s~text~length
a = host~viewAct(v, "send", 2, "F3"); call check "F3: the program goes on to its end", a~pos("ran to its end") > 0, a
a = host~viewAct(v, "send", 2, "*PICTURE"); call check "  and no picture waits", a~pos("No program is waiting") > 0, a
a = host~viewAct(v, "test", 2, "keep chart"); a = host~viewAct(v, "test", 2, "")
call check "kept as a test and played again", a~pos("1 of 1 tests pass") > 0, a shown(2)
c = pr~docNamed("CHART"); was = c~text; c~setText(was~changeStr("125 * N", "126 * N"), .nil); a = host~viewAct(v, "test", 2, "")
call check "  another chart: the test says what the picture does not show", shown(2)~pos("does not show '125.00'") > 0, a shown(2)
c~setText(was, .nil)
host~viewClose(v); bare = .OodProject~new("Bare"); bare~addDoc("CHART", "CHART.rpgle", was); w = host~viewOpen("rpg", "rpg", bare); a = host~viewAct(w, "run", 1, "")
call check "a project without any screen can draw", a~pos("waits at a picture") > 0, a
host~viewClose(w)
t = .Dspf5250Target~new; bad = ""                                        -- keyword, typed, may it?
do x over .array~of("3 A - VALUES('A' 'IT''S')|A|1", "4 A - VALUES('A' 'IT''S')|IT'S|1", "3 A - VALUES('A' 'B')|C|0", "3 S 0 RANGE(5 20)|20|1", "3 S 0 RANGE(5 20)|21|0", "3 Y 1 RANGE(-1.5 2)|-1.5|1", -
   "3 A - RANGE('A' '9')|Z|1", "3 A - RANGE('0' 'A')|0|0", "3 S 0 COMP(GT 0)|0|0", "3 S 0 COMP(NL 0)|0|1", "3 S 0 CMP(LE 7)|8|0", "3 A - VALUES('A') CHECK(AB)||1")
  parse var x k "|" v "|" may
  parse var k n sh dec word; if dec == "-" then dec = ""
  r = t~read("T", .array~of("     A          R R", "     A            F" || right(n, 15) || sh || right(dec, 2)"B  2  2"word))~records[1]
  if (t~mayBe(r~field("F"), v) == "") \= may then bad = bad x";"
end
call check "VALUES, RANGE, COMP and CHECK(AB), text in the order of EBCDIC", bad == "", bad
say "t10:" .checks - .fails "of" .checks
exit .fails > 0
shown:                                     -- the detail text of the view
  raw = host~viewData(v, arg(1)); parse var raw ("0a"x"detail"||"09"x) raw ("0a"x) .
  return raw~changeStr("\n", "0a"x)
check: procedure
  .local~checks = .checks + 1
  if arg(2) then do; say "  ok  " arg(1); return; end
  .local~fails = .fails + 1; say "FAILED" arg(1); say "       got:" arg(3)~left(1800)~strip
  return
::requires "Dspf5250Target.cls"
::requires "OodPlugins.cls"
::requires "OodPluginViews.cls"
::requires "OodProject.cls"

/* t05_workstation.rex -- programs at drawn screens: RPG IV and RPG III on the
   Machine Interface engine, the Terminal Machine's 5250 between them and the
   person.  Numbers as they are shown, against the engine's own %EDITC.  The
   engine's reader of display files and this one, on the same source.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
   usage: rexx t05_workstation.rex PLUGINS ENGINE_SRC                        */
parse arg plugins engine .
.local~checks = 0; .local~fails = 0
here = filespec("location", .context~package~name)
nl = "0a"x; tab = "09"x
.OodUi~use("en")
host = .OodPluginHost~new(plugins)
host~enable("rpg")
pr = .OodProject~new("Shop")
do n over .array~of("MAINT.rpgle", "ASK.rpg", "CUSTMNT.dspf", "ASKSCR.dspf"); pr~addDoc(n~makeArray(".")[1], n, fileText(here"../examples/"n)); end
v = host~viewOpen("rpg", "rpg", pr)

-- the conversation
a = host~viewAct(v, "run", 1, "")
d = host~viewData(v, 1)
call check "Run stops at the screen, at the EXFMT line", a~pos("MAINT line 9 waits at the screen CUSTREC") > 0, a
call check "  the screen has the program's values, edited", d~pos("Customer number:     1042") > 0 & d~pos("1,250.50") > 0 & d~pos("Smith") > 0, screenOf(d)
call check "  the person stays in the view, where Send is; the line is chosen there", a~right(5) == tab"HERE" & d~pos("MAINT 9: C") > 0, a screenOf(d)
call check "  and says which fields can be typed", d~pos("Fields: NAME LIMIT") > 0
a = host~viewAct(v, "send", 1, "NAME=Jones; LIMIT=2X")
call check "Send: letters in a number are refused at the keys, the program knows nothing", a~pos("LIMIT is a number") > 0, a
a = host~viewAct(v, "send", 1, "NAME=Jones; F9")
call check "  a key the screen does not have, too", a~pos("F9 is not a key of the record CUSTREC") > 0, a
a = host~viewAct(v, "send", 1, "NAME=Jones; LIMIT=2000")
d = host~viewData(v, 1)
call check "Enter: the program goes on and waits again", a~pos("waits at the screen CUSTREC") > 0 & d~pos("Kept: Jones") > 0 & d~pos("2000") > 0, a screenOf(d)
a = host~viewAct(v, "step", 1, "-1")
call check "Step back from the screen", a~pos("Before MAINT line") > 0, a
a = host~viewAct(v, "send", 1, "F3")
call check "  there nothing can be sent", a~pos("stepped back") > 0, a
a = host~viewAct(v, "step", 1, "+1")
a = host~viewAct(v, "send", 1, "NAME=Lost; F6")
d = host~viewData(v, 1)
call check "forward again, F6: *IN06 on, customer 1043", d~pos("Customer number:     1043") > 0 & d~pos("New customer") > 0, a screenOf(d)
a = host~viewAct(v, "send", 1, "NAME=Never; F3")
d = host~viewData(v, 1)
call check "F3: the other screen; the first is gone from the glass", a~pos("CONFIRM") > 0 & d~pos("Delete this customer?") > 0 & screenOf(d)~pos("Balance") = 0, a
a = host~viewAct(v, "send", 1, "ANSWER=y")
d = host~viewData(v, 1)
call check "ANSWER is typed small and arrives large (no CHECK(LC))", a~pos("ran to its end") > 0 & d~pos("DSPLY  Y") > 0, a
call check "  a CA key brought no name", d~pos("'Never'") = 0
a = host~viewAct(v, "send", 1, "F3")
call check "  nothing waits now", a~pos("No program is waiting") > 0, a

-- kept, and played again
a = host~viewAct(v, "test", 1, "keep maintain")
td = .nil; do x over pr~docs; if x~file~right(8) == ".rpgtest" then td = x; end
if td == .nil then td = pr~docs[1]
call check "kept with what was shown and sent", td~text~countStr(nl"send ") = 4 & td~text~pos("shows 1,250.50") > 0, td~text
a = host~viewAct(v, "test", 1, "")
call check "played again: passes", a~pos("1 of 1 tests pass") > 0, a host~viewData(v, 1)~left(1500)
md = pr~docNamed("MAINT")
was = md~text
md~setText(was~changeStr("EXFMT     CUSTREC", "EXFMX     CUSTREC"), .nil)
a = host~viewAct(v, "check", 1, "")
call check "a line that is refused is chosen in the source, in the view", a~right(5) == tab"HERE", a
md~setText(was~changeStr("CUST# + 1", "CUST# + 2"), .nil)
a = host~viewAct(v, "test", 1, "")
call check "the program changed: the test says what the screen does not show", host~viewData(v, 1)~pos("the screen does not show '1043'") > 0, a
md~setText(was, .nil)
td~setText("test gone"nl"of MAINT"nl"send *END"nl"refused RPG1255"nl"test no more"nl"of MAINT"nl"send F6"nl, .nil)
a = host~viewAct(v, "test", 1, "")
d = host~viewData(v, 1)
call check "the workstation gone: RPG1255; a test that sends too little says so", a~pos("1 of 2") > 0 & d~pos("it waits at the screen CUSTREC, and nothing more is sent") > 0, a d~left(1200)

-- RPG III on the same screens
a = host~viewAct(v, "run", 2, "")
call check "RPG III waits at CONFRM", a~pos("ASK line 4 waits at the screen CONFRM") > 0 & screenOf(host~viewData(v, 2))~pos("   12") > 0, a
a = host~viewAct(v, "send", 2, "ANSWER=N")
call check "  and has the answer", host~viewData(v, 2)~pos("DSPLY  N") > 0, a
host~viewClose(v)

-- a colour under an indicator
t = .Dspf5250Target~new
file = t~read("CUSTMNT", fileText(here"../examples/CUSTMNT.dspf")~makeArray(nl))
r = file~record("CUSTREC")
on = .directory~new; on["IN40"] = 1
call check "BALANCE is red with 40 on, and not without", t~attribute(t~resolved(r, on)~field("BALANCE")) == "28"x & t~attribute(t~resolved(r, .directory~new)~field("BALANCE")) == "20"x
f2 = t~read("T", .array~of("     A          R R", "     A N40        A              3A  O  2  2", "     A  40N41     B              3A  O  2  2"))
call check "N40, and 40 without 41", names(t~resolved(f2~records[1], .directory~new)) == "A" & names(t~resolved(f2~records[1], on)) == "B", names(t~resolved(f2~records[1], on))

-- typed numbers, by IBM's text for S and Y
s = field("S 5 2 B"); y = field("Y 5 2 B")
call check "signed numeric: digits, the point is where the field has it", t~numberFrom(s, "1250") = 12.5 & t~mayType(s, "12.50") \== "" & t~numberFrom(s, "1250-") = -12.5
call check "numeric only: the point is typed", t~numberFrom(y, "12") = 12 & t~numberFrom(y, "12.5") = 12.5 & t~numberFrom(y, "1,2.5-") = -12.5
call check "  too much is said", t~numberFrom(y, "1234")~word(1) == "!" & t~numberFrom(y, "1.234")~word(1) == "!"
n = field("N 5 0 B"); call check "numeric shift: letters are dropped (IBM's 5_KAK_ without the sign)", t~numberFrom(n, "5 KA2") = 502, t~numberFrom(n, "5 KA2")

-- numbers shown, against the engine's %EDITC
if engine \== "" then do
  pk = .context~package~loadPackage(engine"/AsmMachines.cls")
  bad = 0; k = 0; list = .array~new; src = ""; q = "'"
  do shape over .array~of("7 2", "9 0", "5 5", "4 1")
    parse var shape dg dc
    i = 0
    do x over .array~of(0, 1, 12, 123, 999, 1234, 99999, 1234567)
      if x~length > dg then iterate
      do sign over .array~of(1, -1)
        if x = 0 & sign = -1 then iterate
        val = sign * x / 10 ** dc
        do code over "1234ABCDJKLMZ"~makeArray("")
          list~append(.array~of(dg, dc, val, code))
        end
      end
    end
  end
  do from = 1 to list~items by 60
    part = list~section(from, 60)
    src = "     D N72             S              7P 2"nl"     D N90             S              9P 0"nl"     D N55             S              5P 5"nl"     D N41             S              4P 1"nl"     D L               S             40A"nl
    do e over part
      nm = "N"e[1]e[2]
      src = src || "     C                   EVAL      "nm "=" format(e[3], , e[2])~strip || nl || "     C                   EVAL      L = '[' + %EDITC("nm":"q || e[4] || q") + ']'"nl"     C     L             DSPLY"nl
    end
    src = src || "     C                   SETON                                        LR"nl
    signal on syntax name notBuilt
    m = pk~findClass("AsmMachines")~build("ibm-rpgle", src)
    signal off syntax
    how = m~run(400000)
    got = m~environment~output~makeArray(nl)
    if how \== "RETURNED" | got~items \= part~items then do; call check "the engine edits", .false, how got~items part~items; leave; end
    do i = 1 to part~items
      e = part[i]; k += 1
      f = field("Y" e[1] e[2] "O"); f~entries~append(.ScreenEntry~new("EDTCDE("e[4]")"))
      parse value got[i] with "[" w "]"
      if t~shownAs(f, e[3]) \== w then do; bad += 1; if bad <= 8 then say "    " e~makeString("L", " ") "engine <"w"> here <"t~shownAs(f, e[3])">"; end
    end
  end
  call check "edited numbers:" k "against the engine's %EDITC", bad = 0, bad

  -- both readers of display files on the same source
  dds = pk~findClass("IbmLanguages")~class; cls = .nil
  p2 = .context~package~loadPackage(engine"/IbmDds.cls")
  names = .array~of("CUSTMNT")
  text = fileText(here"../examples/CUSTMNT.dspf")~makeArray(nl)
  other = p2~findClass("DdsDisplay")~new("CUSTMNT", text)
  call check "the engine's reader and this one: the same formats, fields and places", same(other, file) == "", same(other, file)
end
signal over
notBuilt:
  x = condition("A")[1]
  call check "the engine takes the edited numbers", .false, x~code x~line x~message x~source
over:
say "t05_workstation:" .checks - .fails "of" .checks "checks passed"
exit .fails

::routine same                             -- the engine's display file and this one: "" or the first difference
  use arg o, f
  if o~formats~items \= f~records~items then return "records"
  do i = 1 to f~records~items
    a = o~formats[i]; b = f~records[i]
    if a~name \== b~name then return a~name b~name
    j = 0
    do x over b~fields
      if x~isConstant then iterate
      j += 1; y = a~fields[j]
      if y == .nil then return "no" x~name
      d = x~decimals; if d == "" then d = 0
      if y~name \== x~name | y~digits \= x~digits | y~decimals \= d | y~usage \== x~usage | y~row \= x~row | (y~column \= x~column) then return b~name x~name "engine" y~row y~column y~digits y~decimals y~usage "here" x~row x~column x~digits d x~usage
    end
    if j \= a~fields~items then return b~name "has more fields there"
  end
  return ""
::routine field
  use arg spec
  parse var spec sh d p u
  f = .ScreenField~new("F"); f~row = 2; f~column = 2; f~shift = sh; f~digits = d; f~decimals = p; f~usage = u
  return f
::routine names
  use arg r
  o = ""; do f over r~fields; o = o f~name; end
  return o~strip
::routine screenOf
  use arg d
  parse var d "0a"x"detail" tt "0a"x
  return tt~changeStr("\n", "0a"x)
::routine check
  use arg what, ok, seen = ""
  .local~checks = .checks + 1
  if ok == .true then do; say "  ok  " what; return; end
  .local~fails = .fails + 1
  say "  FAIL" what "[" || seen || "]"
::routine fileText
  use arg f
  s = .stream~new(f); t = s~charIn(1, s~chars); s~close
  return t
::requires "OodPlugins.cls"
::requires "OodPluginViews.cls"
::requires "OodProject.cls"
::requires "Dspf5250Target.cls"

/* t01_screens.rex -- the screens plugin: DDS read and written, the form both
   ways, faults said, the plugin host, the Terminal Machine's 5250.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
   usage: rexx t01_screens.rex PLUGINS (a designer's plugins folder with screens/ in it) */
parse arg plugins
.local~checks = 0; .local~fails = 0
here = filespec("location", .context~package~name)
ex = here"../examples/CUSTMNT.dspf"
t = .Dspf5250Target~new

-- IBM's own examples of edited lengths (EDTCDE, DDS for display files)
do e over .array~of("5 2 J 7", "7 2 K$ 11", "8 2 1* 10", "6 0 Z 6", "9 2 J 13", "6 0 Y 8", "4 2 3 5")
  parse var e d p c w
  f = .ScreenField~new("X"); f~row = 2; f~column = 2; f~digits = d; f~decimals = p; f~usage = "O"
  v = c~left(1); if c~length > 1 then v = v c~substr(2)
  f~entries~append(.ScreenEntry~new("EDTCDE("v")"))
  call check "EDTCDE("v") on" d","p "takes" w, t~cells(f) = w, t~cells(f)
end
f = .ScreenField~new("X"); f~row = 2; f~digits = 5; f~decimals = 2; f~usage = "B"
call check "signed numeric, input: one more for the sign", t~cells(f) = 6
f~shift = "Y"; call check "numeric only with decimals, input: one more for the point", t~cells(f) = 6
f~usage = "O"; call check "  output: the program's length", t~cells(f) = 5

src = linesOf(ex)
file = t~read("CUSTMNT", src)
r = file~records[1]
call check "two records, their fields", file~records~items = 2 & r~fields~items = 15 & file~records[2]~fields~items = 2, r~fields~items
call check "a relative position is resolved", r~fields[11]~row = 7 & r~fields[11]~column = 24 + 7 + 2, r~fields[11]~column
call check "a text carried on with '-', its doubled quote", r~fields[11]~text == "whole pounds; it's checked when an order comes", r~fields[11]~text
call check "a conditioned keyword keeps its indicator", r~field("BALANCE")~entries[2]~condition~strip == "40" & r~field("BALANCE")~entries[2]~text == "COLOR(RED)"
call check "a hidden field has no place", r~field("LASTKEY")~row = 0
call check "no errors in it", errors(t~problems(file)) = 0, said(t~problems(file))
out = t~write(file)
long = 0; do l over out; if l~length > 80 then long += 1; end
call check "no line written is over 80", long = 0
again = t~write(t~read("CUSTMNT", out))
call check "written, read and written again: the same lines", out~makeString == again~makeString
call check "comments are still there", out~makeString~pos("Customer maintenance: one record") > 0 & out~makeString~pos("shown in red when") > 0
b = ""; do l over out; if l~pos("BALANCE   ") = 19 then b = l; end
call check "the columns: name 19, length 30-34, decimals 36-37, usage 38, line 39-41, position 42-44", -
  b~substr(6, 1) == "A" & b~substr(19, 7) == "BALANCE" & b~substr(30, 5) == "    9" & b~substr(36, 2) == " 2" & b~substr(38, 1) == "O" & b~substr(39, 3) == "  6" & b~substr(42, 3) == " 24", b

-- refused with the line, never guessed
call refused t, "     A          R A" || "0a"x || "     A          H                           HLPARA(1 1 2 2)", "Line 2: a help specification"
call refused t, "     A          R A" || "0a"x || "     A            F              5A  B  2 0X", "is '2','0X'"
call refused t, "     A            F              5A  B  2  2", "before the first record"
call refused t, "     A          R A" || "0a"x || "     A                                  2  2'abc", "a quote is not closed"
call refused t, "     A          R A" || "0a"x || "     A            F              5A  B  2  2" || "0a"x || "     A            F              5A  B  3  2", "two fields F"
call refused t, "     A          R A" || "0a"x || "     A            F              5A  B 2   2", "the line '2' does not end in position 41"
call refused t, "     A          R A" || "0a"x || "     A            F             5 A  B  2  2", "the length '5' does not end in position 34"
call check "DATE with edit code Y takes 8, and shows in the picture", t~cells(r~fields[2]) = 8 & t~picture(file, r)[2]~pos("########") = 75, t~picture(file, r)[2]
call refused t, "     A                                      DSPSIZ(24 80 *DS3 27 132 *DS4)", "DSPSIZ"

-- faults planted one at a time
call fault t, "B  1  1", "beginning attribute character"
call fault t, "B  2 78", "", "NOTE"                        -- (a named field may wrap)
call fault t, "B 25  2", "off a screen"
call fault t, "B 24 78", "runs off the end"
call pair t, 2, 2, 5, 2, 7, .true                          -- touching: no space
call pair t, 2, 2, 5, 2, 8, .false                         -- one space: enough
call pair t, 2, 2, 5, 2, 4, .true                          -- overlapping
call pair t, 2, 76, 5, 3, 1, .true                         -- the end of a line and position 1 of the next
call one t, "A2345678901", "5A", "10 are the most"
call one t, "1ABC", "5A", "begins with a letter"

-- the form, both ways
sf = .ScreenForm~new(t)
d = .OodDesign~new("CUSTREC")
sf~toForm(file, r, d)
call check "the form is 320 by 192 dialog units", d~getProp("form", "w") = 320 & d~getProp("form", "h") = 192
c = d~control("BALANCE")
call check "BALANCE is on its cells: x 92, y 40, w 52", c~x = 92 & c~y = 40 & c~w = 52, c~x c~y c~w
call check "an output field is read only, F3=Exit a button", c~prop("opts")~wordPos("READONLY") > 0 & buttons(d) == "F3=Exit|F6=Add|", buttons(d)
call check "the designer writes a program from it", d~generate~pos("createEdit(") > 0
f2 = t~read("CUSTMNT", out)
sf~toRecord(d, f2)
call check "form to source with nothing changed: the same lines", sameButOrder(out, t~render(f2)), t~render(f2)~makeString
call check "  and no report", sf~report~items = 0, said(sf~report)
d~setGeometry("BALANCE", 201, 43, 52, 12)                   -- dragged, not on a cell
sf~toRecord(d, f2)
x = f2~record("CUSTREC")~field("BALANCE")
call check "dragged: the nearest cell, and the control put on it", x~row = 6 & x~column = 51 & d~control("BALANCE")~x = 200 & d~control("BALANCE")~y = 40, x~row x~column d~control("BALANCE")~x
call check "  its edit code and conditioned colour stayed", x~entries~items = 2 & x~digits = 9
nm = d~addControl("EDIT", 92, 64); d~setProp(nm, "name", "PHONE"); d~setGeometry("PHONE", 92, 64, 60, 12)
nb = d~addControl("PUSHBUTTON", 100, 184); d~setProp(nb, "text", "F12=Cancel")
sf~toRecord(d, f2)
r2 = f2~record("CUSTREC")
call check "a new entry field: 15 characters, both, lower case kept", r2~field("PHONE")~digits = 15 & r2~field("PHONE")~usage == "B" & r2~field("PHONE")~hasWord("CHECK", "LC")
call check "a new button F12=Cancel: its text, and CA12", t~render(f2)~makeString~pos("CA12(12)") > 0
call check "  still no errors", errors(t~problems(f2)) = 0, said(t~problems(f2))
wide = t~read("W", .array~of("     A          R W", "     A                                  3 60'" || copies("x", 30) || "'", "     A            F              5A  B  3 50"))
dw = .OodDesign~new("W")
sf~toForm(wide, wide~records[1], dw)
call check "a text on two lines is left off the form, and that is said", dw~controls~items = 1 & sf~report~items = 1, said(sf~report)
was = t~render(wide)~makeString
sf~toRecord(dw, wide)
call check "  and kept in the source", t~render(wide)~makeString~length == was~length & t~render(wide)~makeString~pos("3 60'xxx") > 0, t~render(wide)~makeString
nt = dw~addControl("STATIC", 280, 64); dw~setProp(nt, "text", copies("y", 20))
sf~toRecord(dw, wide)
call check "a new text past the right edge is refused", said(sf~report)~pos("past the right edge") > 0, said(sf~report)
lb = d~addControl("LISTBOX", 200, 80)
sf~toRecord(d, f2)
call check "a list box is refused by name", sf~report~items = 1 & sf~report[1]~string~pos("LISTBOX") > 0
d~removeControl(lb)
d~setProp("form", "w", 200)
signal on syntax name wrongSize
sf~toRecord(d, f2)
call check "a form of another size is refused", .false
wrongSize:
signal off syntax
call check "a form of another size is refused", condition("A")[1]~pos("320 by 192") > 0, condition("A")[1]

-- what a person types
f = .ScreenField~new("AMT"); f~row = 2; f~column = 2; f~usage = "O"
call check "Set: 9 2, then EDTCDE(J)", t~setField(f, "9 2") == "" & t~setField(f, "EDTCDE(J)") == "" & t~cells(f) = 13, t~cells(f)
call check "Set: EDTCDE(L) takes the place of J; -EDTCDE takes it away", t~setField(f, "EDTCDE(L)") == "" & f~entries~items = 1 & t~cells(f) = 11 & t~setField(f, "-EDTCDE") == "" & f~entries~items = 0
call check "Set: nonsense is said", t~setField(f, "9 2 Q") \== "" & t~setField(f, "DSPATR(HI") \== ""

-- through the designer's own plugin host
if plugins \== "" then do
  .OodUi~use("en")
  host = .OodPluginHost~new(plugins)
  host~enable("screens")
  tab = "09"x
  call check "the host lists the view", host~viewLines~pos("screens"tab"as400"tab) = 1, host~viewLines
  pr = .OodProject~new("Orders")
  k = host~viewOpen("screens", "as400", pr)
  call check "nothing yet: how to begin", host~viewData(k, 0)~pos("No display file yet") > 0
  a = host~viewAct(k, "new", 0, "ORDER")
  call check "New screen", pr~formNamed("ORDER") \== .nil, a
  o = pr~formNamed("ORDER")~design
  n1 = o~addControl("STATIC", 120, 0); o~setProp(n1, "text", "Order entry")
  n2 = o~addControl("EDIT", 80, 24); o~setProp(n2, "name", "ORDNO"); o~setGeometry("ORDNO", 80, 24, 28, 12)
  n3 = o~addControl("PUSHBUTTON", 16, 184); o~setProp(n3, "text", "F3=Exit")
  a = host~viewAct(k, "tosource", 0, "ORDER")
  call check "Form to source", a~pos("Record ORDER written") > 0, a
  doc = pr~docs[1]
  call check "  the project's document ORDERS.dspf has it", doc~file == "ORDERS.dspf" & doc~text~pos("CA03(03)") > 0, doc~file
  a = host~viewAct(k, "set", 3, "NAME=Smith; F6"); call check "Set refuses what is no keyword", a~pos("no keyword of DDS") > 0, a
  a = host~viewAct(k, "set", 3, "7 0 Y")
  call check "Set on the field's row", a~pos("ORDNO set; it takes 7 cells") > 0, a
  a = host~viewAct(k, "check", 1, "")
  call check "5250 check, by the Terminal Machine", a~pos("shows the same screen") > 0, a
  host~viewDocText(k, 1, linesOf(ex)~makeString("L", "0a"x))
  call check "DDS typed into the document: 19 rows, no error", rowsOf(host~viewData(k, 1)) = 19 & host~viewData(k, 1)~pos("ERROR") = 0, rowsOf(host~viewData(k, 1))
  a = host~viewAct(k, "toform", 1, "")
  call check "Source to form: a new form CUSTREC", pr~formNamed("CUSTREC") \== .nil, a
  a = host~viewAct(k, "check", 1, "")
  call check "5250 check of CUSTREC", a~pos("shows the same screen") > 0, a
  a = host~viewAct(k, "check", 17, "")
  call check "5250 check of CONFIRM", a~pos("Record CONFIRM: the Terminal") > 0, a
ft = .Dspf5250Target~new; ff = ft~read("X", .array~of("     A          R R", "     A            A              7  0B  1  5CHECK(RB)", "     A            B              7  0B  2  5CHECK(RZ)", "     A            C              7A  B  3  5CHECK(MF)", "     A            D              7A  B  4  5CHECK(FE)"))
fs = ft~stream(ff, ff~records[1], .directory~new, .true)~c2x; call check "CHECK(RB), (RZ), (MF), (FE) are in the field's format word", fs~pos("4726") > 0 & fs~pos("4725") > 0 & fs~pos("4027") > 0 & fs~pos("4060") > 0, fs
  before = doc~text
  pr~formNamed("CUSTREC")~design~setGeometry("NAME", 28, 32, 120, 8)      -- on top of its own prompt
  a = host~viewAct(k, "tosource", 0, "CUSTREC")
  call check "an overlap is not written, and the source is untouched", a~pos("Not written") > 0 & doc~text == before, a
  host~viewDocText(k, 1, "     A          R X" || "0a"x || "     A          Q")
  call check "source that cannot be read says its line", host~viewData(k, 0)~pos("Line 2") > 0
  a = host~viewAct(k, "tosource", 0, "ORDER")
  call check "  and is not written over", a~pos("cannot be read") > 0 & doc~text~pos("R X") > 0, a
  host~viewClose(k)
end
say "t01_screens:" .checks - .fails "of" .checks "checks passed"
exit .fails

::routine check
  use arg what, ok, seen = ""
  .local~checks = .checks + 1
  if ok == .true then do; say "  ok  " what; return; end
  .local~fails = .fails + 1
  say "  FAIL" what "["seen"]"
::routine linesOf public
  use arg f
  s = .stream~new(f); a = s~arrayIn; s~close
  return a
::routine said
  use arg ps
  o = ""; do p over ps; o = o || p~string || "|"; end
  return o
::routine errors
  use arg ps
  n = 0; do p over ps; if p~severity == "ERROR" then n += 1; end
  return n
::routine refused
  use arg t, text, want
  signal on syntax name said
  t~read("T", text~makeArray("0a"x))
  call check "refused:" want, .false, "read"
  return
said:
  call check "refused:" want, condition("A")[1]~pos(want) > 0, condition("A")[1]
::routine fault
  use arg t, place, want, sev = "ERROR"
  f = t~read("T", .array~of("     A          R R", "     A            F              5A  "place))
  ps = t~problems(f)
  if want == "" then call check "  allowed at" place, errors(ps) = 0, said(ps)
  else call check "planted at" place":" want, errors(ps) = 1 & said(ps)~pos(want) > 0, said(ps)
::routine pair
  use arg t, r1, c1, n, r2, c2, bad
  f = t~read("T", .array~of("     A          R R", "     A            F1         " || n~right(5) || "A  B" || r1~right(3) || c1~right(3), -
    "     A            F2             5A  B" || r2~right(3) || c2~right(3)))
  call check "F1 at" r1","c1 "for" n", F2 at" r2","c2":" word("allowed refused", 1 + bad), (errors(t~problems(f)) > 0) = bad, said(t~problems(f))
::routine one
  use arg t, name, len, want
  f = .ScreenFile~new("T"); r = .ScreenRecord~new("R"); f~records~append(r)
  x = .ScreenField~new(name); x~row = 2; x~column = 2; x~digits = 5; x~usage = "B"; r~fields~append(x)
  call check "name" name":" want, said(t~problems(f))~pos(want) > 0, said(t~problems(f))
::routine buttons
  use arg d
  o = ""; do c over d~controls; if c~type == "PUSHBUTTON" then o = o || c~prop("text")"|"; end
  return o
::routine sameButOrder
  use arg a, b
  return a~copy~sort~makeString == b~copy~sort~makeString
::routine rowsOf
  use arg text
  n = 0; do l over text~makeArray("0a"x); if l~word(1) == "row" | l~left(4) == "row" || "09"x then n += 1; end
  return n

::requires "Dspf5250Target.cls"
::requires "ScreenForm.cls"
::requires "OodPlugins.cls"
::requires "OodPluginViews.cls"
::requires "OodProject.cls"
::requires "OodDesigner.cls"

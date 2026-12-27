/* t08_gddm.rex -- GDDM for the AS/400: IBM's names and rules (SC41-3718) on the
   5292 Model 2 of the Terminal Machine.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
   usage: rexx t08_gddm.rex PLUGINS                                          */
parse arg plugins .
.local~checks = 0; .local~fails = 0
.local~machine = screenTerminal(plugins)
if .machine~isA(.String) then do; say "FAIL the Terminal Machine is not here:" .machine; exit 1; end

call start; call g "GSMOVE", 0, 0; call g "GSLINE", 100, 100; call g "FSFRCE"
call check "without GSWIN the window is 0 to 100: corner to corner", pel(0, 0) = 4 & pel(479, 287) = 4 & pel(240, 144) = 4 & pel(0, 287) = 0, pel(0, 0) pel(479, 287)
call check "  colour 0 is green on a display; the keys of the blocks are good", bad() == "", bad()
call start; call g "GSWIN", -10, 10, -1, 1; call g "GSCOL", 2; call g "GSMOVE", -10, 0; call g "GSLINE", 10, 0; call g "FSFRCE"
call check "a window of its own", pel(0, 144) = 2 & pel(479, 144) = 2, pel(0, 144)

/* figure 2-7: colours are combined by their numbers */
do t over .array~of("1 2 4 6", "1 3 5 7", "4 3 5 6", "4 7 7 0", "2 7 1 1", "0 5 2 2")
  parse var t mode a b want
  call start; call box 10, 10, 60, 60, a; call g "GSMIX", mode; call box 40, 40, 60, 60, b; call g "FSFRCE"
  call check "GSMIX" mode": colour" a "and then" b "give" want, pel(240, 144) = want, pel(240, 144)
end
call check "  colour 1 is blue on the glass, 2 red, 4 green", .st~picture~rgb(1) .st~picture~rgb(2) .st~picture~rgb(4) == "#0000FF #FF0000 #00FF00", .st~picture~rgb(1)

/* lines */
call start; call g "GSMOVE", 10, 50; call g "GSPLNE", 3, .array~of(50, 50, 90), .array~of(50, 80, 80); call g "FSFRCE"; a = all()
call start; call g "GSVECM", 4, .array~of(0, 10, 50, 1, 50, 50, 1, 50, 80, 1, 90, 80); call g "FSFRCE"
call check "GSPLNE and GSVECM draw the same line", a == all() & a~pos("4") > 0
call start; call g "GSLT", 1; call g "GSMOVE", 0, 50; call g "GSLINE", 100, 50; call g "GSLT", 8; call g "GSMOVE", 0, 20; call g "GSLINE", 100, 20; call g "FSFRCE"
call check "line type 1 is dotted, 8 is invisible", .st~picture~row(144)~left(8) == "40004000" & .st~picture~row(57)~verify("0") = 0, .st~picture~row(144)~left(12)
call start; call g "GSLW", 2; call g "GSMOVE", 0, 50; call g "GSLINE", 100, 50; call g "GSSEG", 1; call g "GSMOVE", 0, 20; call g "GSLINE", 100, 20; call g "FSFRCE"
call check "line width 2; a new segment has the defaults again", pel(9, 144) = 4 & pel(9, 145) = 4 & pel(9, 57) = 4 & pel(9, 58) = 0, pel(9, 57)

/* round things */
call start; call g "GSPS", 1, 1; call g "GSWIN", -1, 1, -1, 1; call g "GSMOVE", 1, 0; call g "GSARC", 0, 0, 360; call g "FSFRCE"
w = wide(); h = high()
call check "a full arc in a square picture space: as wide as it is high on IBM's screen of 1 by .529663", abs((w - 1) / 479 - (h - 1) / 287 * .529663) < .005 & h > 285, w h
call start; call g "GSMOVE", 60, 50; call g "GSARC", 50, 50, 90; call g "GSLINE", 50, 90; call g "FSFRCE"
call check "a positive angle goes counterclockwise, and the position is at its end", pel(240, 172) = 4 & pel(240, 250) = 4 & pel(192, 144) = 0, pel(240, 172)

/* clipping */
call start; call g "GSVIEW", .25, .75, .1, .4; call g "GSWIN", 0, 100, 0, 100; call g "GSCLP", 1; call g "GSSEG", 1
call g "GSMOVE", -50, 50; call g "GSLINE", 150, 50; call box 80, 80, 200, 200, 2; call g "FSFRCE"
call check "GSCLP 1: nothing outside the viewport", left_() >= 119 & left_() <= 121 & wide() <= 242 & high() < 165, left_() wide() high()

/* areas */
call start; call g "GSAREA", 0; call fig 10, 10, 90, 90; call fig 30, 30, 70, 70; call g "GSENDA"; call g "FSFRCE"
call check "a figure in a figure is a hole", pel(100, 144) = 4 & pel(240, 144) = 0
call start; call g "GSAREA", 0; call fig 10, 10, 40, 40; call fig 60, 60, 90, 90; call g "GSENDA"; call g "FSFRCE"
call check "two figures side by side are both filled", pel(120, 70) = 4 & pel(360, 215) = 4 & pel(240, 144) = 0
do n = 0 to 16
  call start; call g "GSPAT", n; call g "GSAREA", 0; call fig 10, 10, 90, 90; call g "GSENDA"; call g "FSFRCE"
  c.n = all()~countStr("4")
end
call check "patterns 0 and 16 are solid, 15 is empty", c.0 = c.16 & c.15 = 0 & c.0 > 80000, c.0 c.16 c.15
ok = .true; do n = 2 to 8; m = n - 1; if c.n >= c.m then ok = .false; end
call check "  1 to 8 get thinner, as IBM says", ok & c.1 < c.0, c.1 c.2 c.3 c.4 c.5 c.6 c.7 c.8
call check "  9 stands and 10 lies", stripes(9) == "stand" & stripes(10) == "lie", stripes(9) stripes(10)
call check "  11 rises to the right, 13 falls", stripes(11) == "rise" & stripes(13) == "fall", stripes(11) stripes(13)

/* markers, characters, images */
call start; call g "GSMS", 8; call g "GSMRKS", 2, .array~of(0, 50), .array~of(50, 50); call g "FSFRCE"
call check "a marker that does not fit is left out, the other is drawn", pel(240, 144) = 4 & pel(238, 146) = 4 & pel(1, 144) = 0 & bad() == "", bad()
call start; call g "GSWIN", 0, 80, 0, 24; call g "GSCOL", 2; call g "GSCHAR", 10, 22, 5, "HELLO...."; call g "FSFRCE"
call check "GSCHAR: x 10, y 22 of 80 by 24 is line 2, position 11; the length counts", .model~readLinearText(2, 11, 6) == "HELLO ", .model~readLinearText(2, 1, 30)
bad = ""
do r = 1 to 24; do c = 1 to 78 by 7
  call start; call g "GSWIN", 0, 80, 0, 24; call g "GSCHAR", c, 24 - r, 1, "Z"; call g "FSFRCE"
  if .model~readLinearText(r, c + 1, 1) \== "Z" then bad = bad r","c
end; end
call check "  each of 288 cells is hit by its own number", bad == "", bad
call start; call g "GSMOVE", 50, 50; call g "GSIMG", 0, 10, 2, 4, "FFC08040"x; call g "FSFRCE"
call check "GSIMG: the first row on top, 1 is a pel", .st~picture~row(144)~substr(241, 11) == "44444444440" & .st~picture~row(143)~substr(241, 11) == "40000000040", .st~picture~row(144)~substr(241, 12) .st~picture~row(143)~substr(241, 12)

/* vector letters, mode 3 */
call start; call vec 10, 20; call g "GSMOVE", 10, 10; call g "GSCHAP", 1, "H"; call g "FSFRCE"
x1 = left_() - 1; x2 = x1 + wide() - 1
call check "an H in a box of 10 by 20 stands where the font has it: 5 to 19 of 24 across, 7 to 28 of 32 up", -
  x1 = pelx(10 + 10 * 5 / 24) & x2 = pelx(10 + 10 * 19 / 24) & low() = pely(10 + 20 * 7 / 32) & low() + high() - 1 = pely(10 + 20 * 28 / 32), x1 x2 low() high()
call g "GSMOVE", 10, 10; xs = .array~of(0, 0, 0, 0, 0); ys = xs~copy
call g "GSQTB", 3, "ABC", 5, xs, ys
call check "GSQTB: top left, bottom left, top right, bottom right, the next letter", round(xs) round(ys) == "0 0 30 30 30 20 0 20 0 0", round(xs) round(ys)
do t over .array~of("1 30 0", "2 0 -60", "3 -30 0", "4 0 60")
  parse var t w ex ey
  call g "GSCD", w; call g "GSQTB", 3, "ABC", 5, xs, ys
  call check "GSCD" w": three letters go to" ex ey, xs[5]~format(, 3) = ex & ys[5]~format(, 3) = ey, xs[5] ys[5]
end
call g "GSCD", 1; call g "GSCA", 0, 5; call g "GSQTB", 2, "AB", 5, xs, ys
call check "GSCA 0 5: the line goes up, the length does not count", round(xs) round(ys) == "-20 0 -20 0 0 0 0 20 20 20", round(xs) round(ys)
call g "GSCA", 1, 0; call g "GSQTB", 5, "AB" || "15"x || "CD", 5, xs, ys
call check "a new line is one box lower", round(xs) round(ys) == "0 0 20 20 20 20 -20 20 -20 -20", round(xs) round(ys)
/* the position moves on: one call or many, the same pels */
do m over .array~of("0 0", "3 0", "3 65")
  parse var m mode set
  call start; call g "GSLSS", 2, "ADMUWCSP", 65; call vec 4, 12; call g "GSCM", mode; call g "GSCS", set; call g "GSCHAR", 10, 40, 6, "Falcon"; call g "FSFRCE"; a = all() || .model~readLinearText(15, 1, 40)
  call start; call g "GSLSS", 2, "ADMUWCSP", 65; call vec 4, 12; call g "GSCM", mode; call g "GSCS", set; call g "GSMOVE", 10, 40
  do i = 1 to 6; call g "GSCHAP", 1, "Falcon"~substr(i, 1); end
  call g "FSFRCE"; b = all() || .model~readLinearText(15, 1, 40)
  if mode = 0 then do; a = .model~readLinearText(15, 1, 40); b = "Falcon"; a = a~space(0); end
  call check "mode" mode "set" set": letter by letter as in one piece", a == b, a~length b~length
end
call start; call g "GSLSS", 2, "ADMUVSRP", 65; call g "GSLSS", 2, "ADMUWSRP", 66; call vec 10, 20
call g "GSCS", 65; call g "GSQTB", 4, "iiii", 5, xs, ys; v = xs[5]; call g "GSCS", 66; call g "GSQTB", 4, "iiii", 5, xs, ys
call check "V sets have even spacing, W sets their own widths", v = 40 & xs[5] < 20, v xs[5]
do s over "ADMMVSS ADMUVSRP ADMUWDRP ADMUWCRP ADMUWTRP ADMUWCIP ADMUWTIP ADMUWCSP ADMUWGEP ADMUWGGP ADMUWGIP"~makeArray(" ")
  call start; call g "GSLSS", 2, s, 70; call vec 6, 16; call g "GSCS", 70; bad = ""
  do c = 33 to 126; say_ = no("GSCHAR", 10, 10, 1, c~d2c); if say_ \== "" then bad = bad c; end
  call check "all 94 characters of" s, bad == "", bad
end
call start; call vec 10, 20; call g "GSCH", 1, 1; call g "GSMOVE", 10, 10; call g "GSCHAP", 1, "l"; call g "FSFRCE"
call check "GSCH 1 1 leans to the right by its height", abs(wide() * 100 / 479 - 20 * 21 / 32) < .5, wide()
call start; call vec 10, 20; call g "GSCH", 0, -1; call g "GSMOVE", 10, 10; call g "GSCHAP", 1, "T"; call g "FSFRCE"
r = .st~picture~row(low())
call check "GSCH 0 -1 puts it on its head: the bar of the T is below", r~countStr("4") > 20, r~countStr("4")
call start; call vec 10, 20; call g "GSLT", 1; call g "GSLW", 2; call g "GSMOVE", 10, 10; call g "GSCHAP", 1, "H"; call g "FSFRCE"; a = all()
call start; call vec 10, 20; call g "GSMOVE", 10, 10; call g "GSCHAP", 1, "H"; call g "FSFRCE"
call check "line type and width do not change letters", a == all()

/* the page */
call start; call box 10, 10, 50, 50, 2; call g "FSFRCE"; call g "FSPCLR"; call g "FSFRCE"
call check "FSPCLR and FSFRCE: an empty screen", all()~verify("0") = 0
call start; call box 10, 10, 50, 50, 2
call check "nothing is sent before FSFRCE", .st~aids~items = 0
s = no("ASREAD", 0, 0, 0)
call check "ASREAD sends, and waits", s~pos("WAITING") > 0 & .gd~waiting & pel(100, 100) = 2, s
n = .st~aids~items; s = no("ASREAD", 0, 0, 0)
call check "  called again without a key it waits on, and sends nothing twice", s~pos("WAITING") > 0 & .st~aids~items = n
call check "  a key that is none", .gd~answer("X9")~pos("not a key") > 0
do k over .array~of("ENTER 0 0 0", "F3 1 3 0", "CLEAR 5 0 0", "ROLLUP 6 0 0")
  parse var k key want; s = no("ASREAD", 0, 0, 0); s = .gd~answer(key); a = g("ASREAD", 0, 0, 0)
  call check "  key" key "comes back as" want, a~makeString(, " ") == want & \.gd~waiting, a~makeString(, " ")
end

/* what is refused, with its name */
call start
do q over .array~of("GSCM 2", "GSCM 1", "GSCS 65", "GSLSS 2 ADMVMOB 65", "GSLSS 1 ADMMVSS 65", "GSLSS 2 ADMMVSS 64", "GSCB 0 1", "GSCA 0 0", "GSCH 1 0", "GSCD 5", "GSMIX 3", "GSLT 9", "GSMS 65", "GSPAT 17", "GSCOL 9", "GSARC 0 0 90", "GSELPS 1 1 1 1 1", "GSCLP 2", "GSVIEW 0 2 0 1", "GSWIN 0 0 1 1", "GSMOVE 1", "GSMOVE A 1", "GSENDA", "FSINIT", "DSUSE 2 1")
  parse var q name rest
  s = no(name, rest~makeArray(" "))
  call check "refused:" q, s~pos("GDDM" name) = 1, s
end
call g "GSAREA", 1; s = no("GSAREA", 1); call check "refused: an area in an area", s~pos("nested") > 0, s
.local~gd = .Gddm400~new(.machine, .st); s = no("GSCOL", 1)
call check "refused: anything before FSINIT", s~pos("FSINIT") > 0, s
call check "the engine can ask for the types", .Gddm400~signature("gschar") == "F F I C" & .Gddm400~signature("CHBAR") == "", .Gddm400~signature("gschar")
say "t08:" .checks - .fails "of" .checks
exit .fails

box: procedure
  parse arg x, y, x2, y2, c
  call g "GSCOL", c; call g "GSAREA", 0; call fig x, y, x2, y2; call g "GSENDA"
  return
fig: procedure
  parse arg x, y, x2, y2
  call g "GSMOVE", x, y; call g "GSLINE", x2, y; call g "GSLINE", x2, y2; call g "GSLINE", x, y2
  return
vec: procedure
  parse arg w, h
  call g "GSCM", 3; call g "GSCB", w, h
  return
pelx: return (arg(1) * 4.79 + .5)~floor
pely: return (arg(1) * 2.87 + .5)~floor
low: procedure
  do y = 0 to 287; if .st~picture~row(y)~verify("0") > 0 then return y; end; return -1
round: procedure
  use arg a
  o = ""; do v over a; o = o v~format(, 3) / 1; end; return o~strip
stripes: procedure                        -- how the lines of a pattern run, seen in the middle
  parse arg n
  call start; call g "GSPAT", n; call g "GSAREA", 0; call fig 10, 10, 90, 90; call g "GSENDA"; call g "FSFRCE"
  do x = 200; if pel(x, 144) = 4 then leave; if x > 230 then return "?"; end
  same = 1; up = 1; down = 1; flat = 1
  do i = 1 to 9; same = same & pel(x, 144 + i) = 4; up = up & pel(x + i, 144 + i) = 4; down = down & pel(x - i, 144 + i) = 4; flat = flat & pel(x + i, 144) = 4; end
  if same then return "stand"; if flat then return "lie"; if up then return "rise"; if down then return "fall"
  return "?"
all: procedure
  o = .mutableBuffer~new; do y = 0 to 287; o~append(.st~picture~row(y)); end; return o~string
wide: procedure
  a = 480; b = -1; do y = 0 to 287; r = .st~picture~row(y); i = r~verify("0"); if i > 0 then do; a = min(a, i); b = max(b, r~strip("T", "0")~length); end; end; return b - a + 1
left_: procedure
  a = 480; do y = 0 to 287; i = .st~picture~row(y)~verify("0"); if i > 0 then a = min(a, i); end; return a
high: procedure
  a = 0; do y = 0 to 287; if .st~picture~row(y)~verify("0") > 0 then a += 1; end; return a
::routine start
  .local~model = .machine~findClass("PresentationSpace5250")~new
  .local~st = .machine~findClass("Station5292")~new(.machine~findClass("DataStream5250Machine")~new(.model, .machine~findClass("CodePage037")~new))
  .local~gd = .Gddm400~new(.machine, .st)
  .gd~call("FSINIT")
::routine g
  use arg name, ...
  return .gd~call(name, arg(2, "A"))
::routine no                              -- the refusal of a call, or ""
  use arg name, ...
  a = arg(2, "A"); if a~items = 1 then if a[1]~isA(.array) then a = a[1]
  signal on syntax name yes
  .gd~call(name, a)
  return ""
yes:
  return condition("O")~additional[1]
::routine bad
  do k over .st~aids; if k \== "6F3C" then return k; end
  return ""
::routine pel
  use arg x, y
  return .st~picture~pel(x, y)
::routine check
  use arg what, ok, seen = ""
  .local~checks = .checks + 1
  if ok == .true then do; say "  ok  " what; return; end
  .local~fails = .fails + 1
  say "  FAIL" what "[" || seen || "]"
::requires "ScreenWorkstation.cls"
::requires "Gddm400.cls"

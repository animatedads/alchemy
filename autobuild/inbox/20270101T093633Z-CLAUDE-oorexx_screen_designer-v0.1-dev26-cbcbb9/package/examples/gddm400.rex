/* gddm400.rex -- the sales chart as an AS/400 program draws it: only calls of
   GDDM by IBM's names (SC41-3718), no graphic order and no pel in sight.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
   usage: rexx gddm400.rex OUT.svg      Needs ESTATE_PACKAGES and the REXX_PATH of integration.json. */
parse arg target .
here = filespec("location", .context~package~name)
machine = screenTerminal(here"../plugins")
if machine~isA(.String) then do; say machine "is not here"; exit 1; end
model = machine~findClass("PresentationSpace5250")~new
station = machine~findClass("Station5292")~new(machine~findClass("DataStream5250Machine")~new(model, machine~findClass("CodePage037")~new))
.local~g = .Gddm400~new(machine, station)

call gddm "FSINIT"
call gddm "GSCHAR", 36, 97, 19, "Sales 2025 and 2026"
/* the bars: a field of rows 4 to 21, columns 4 to 48, quarters across, 0 to 160 up */
call gddm "GSFLD", 4, 4, 18, 45
call gddm "GSWIN", -.4, 4.2, -15, 165
call gddm "GSSEG", 1
call gddm "GSCOL", 7
do y = 50 to 150 by 50
  call gddm "GSLT", 1; call gddm "GSMOVE", 0, y; call gddm "GSLINE", 4.2, y
  call gddm "GSCHAR", -.38, y, 3, y~right(3)
end
call gddm "GSLT", 0; call gddm "GSMOVE", 0, 160; call gddm "GSLINE", 0, 0; call gddm "GSLINE", 4.2, 0
old = .array~of(62, 81, 74, 118); new = .array~of(88, 97, 126, 143)
do i = 1 to 4
  call bar i - .85, .35, old[i], 1, 0
  call bar i - .5, .35, new[i], 4, 0
  call gddm "GSCOL", 7; call gddm "GSCHAR", i - .6, -12, 2, "Q"i
end
call gddm "GSCOL", 6; call gddm "GSLW", 2; call gddm "GSMOVE", .5, 80
call gddm "GSPLNE", 3, .array~of(1.5, 2.5, 3.5), .array~of(100, 120, 140)
call gddm "GSMS", 7; call gddm "GSMRKS", 4, .array~of(.5, 1.5, 2.5, 3.5), .array~of(80, 100, 120, 140)
call gddm "GSSCLS"
/* the pie: a square window, so a circle is round */
call gddm "GSFLD", 4, 52, 14, 27
call gddm "GSPS", 1, 1
call gddm "GSWIN", -1.1, 1.1, -1.1, 1.1
call gddm "GSSEG", 2
share = .array~of(35, 28, 22, 15); at = 90
do i = 1 to 4
  call gddm "GSCOL", word("2 4 1 6", i); call gddm "GSPAT", word("0 9 10 12", i)
  call gddm "GSAREA", 1
  call gddm "GSMOVE", 0, 0
  call gddm "GSLINE", RxCalcCos(at, , "D"), RxCalcSin(at, , "D")
  call gddm "GSARC", 0, 0, -share[i] * 3.6
  call gddm "GSENDA"
  at -= share[i] * 3.6
end
call gddm "GSSCLS"
/* its legend, in the window that every page begins with */
call gddm "GSFLD", 1, 1, 24, 80
call gddm "GSWIN", 0, 80, 0, 24
call gddm "GSSEG", 3
do i = 1 to 4
  call gddm "GSCOL", word("2 4 1 6", i); call gddm "GSPAT", word("0 9 10 12", i)
  call bar 56, 1.5, .8, word("2 4 1 6", i), word("0 9 10 12", i), 6 - i
  call gddm "GSCOL", 7; call gddm "GSCHAR", 59, 6 - i, 9, word("North South East West", i)~left(6) || share[i]"%"
end
call gddm "GSCHAR", 2, 0, 7, "F3=Exit"
call gddm "GSSCLS"
signal on syntax name waits
call gddm "ASREAD", 0, 0, 0
waits:
say .g~waiting~?("ASREAD waits;", condition("O")~message) station~aids~items "blocks sent"
bad = .g~answer("F3")
key = .g~call("ASREAD", .array~of(0, 0, 0))
say "ASREAD:" key~makeString(, " ") "(1 is a function key, then its number)"
call gddm "FSTERM"
lines = .array~new; do i = 1 to 24; lines~append(model~readLinearText(i, 1, 80)); end
o = .stream~new(target); o~open("write replace"); 
/* the letters in the font of github.com/rbanffy/3270font where it is installed;
   a pel of the 5292 is not square: the whole screen is 1 by .529663 */
o~charOut(station~picture~svg(lines, 2, "#ffffff")~changeStr('height="576"', 'height="508" preserveAspectRatio="none"') -
  ~changeStr("DejaVu Sans Mono", "'IBM 3270',DejaVu Sans Mono")~changeStr('font-size="10"', 'font-size="11.111"')); o~close
exit
bar: procedure
  parse arg x, w, h, c, p, y
  if y == "" then y = 0
  call gddm "GSCOL", c; call gddm "GSPAT", p
  call gddm "GSAREA", 1; call gddm "GSMOVE", x, y; call gddm "GSLINE", x + w, y; call gddm "GSLINE", x + w, y + h; call gddm "GSLINE", x, y + h; call gddm "GSENDA"
  return
::routine gddm
  use arg name, ...
  return .g~call(name, arg(2, "A"))
::requires "ScreenWorkstation.cls"
::requires "Gddm400.cls"
::requires "rxmath" LIBRARY

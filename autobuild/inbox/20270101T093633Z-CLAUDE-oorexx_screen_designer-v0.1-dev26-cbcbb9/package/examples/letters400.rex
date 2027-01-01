/* letters400.rex -- vector lettering by IBM's calls and IBM's names of the
   symbol sets.  The letters are Dr. A. V. Hershey's.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
   usage: rexx letters400.rex OUT.svg      Needs ESTATE_PACKAGES and the REXX_PATH of integration.json. */
parse arg target .
machine = screenTerminal(filespec("location", .context~package~name)"../plugins")
if machine~isA(.String) then do; say machine "is not here"; exit 1; end
model = machine~findClass("PresentationSpace5250")~new
station = machine~findClass("Station5292")~new(machine~findClass("DataStream5250Machine")~new(model, machine~findClass("CodePage037")~new))
.local~g = .Gddm400~new(machine, station)
call gddm "FSINIT"
call gddm "GSWIN", 0, 100, 0, 53                                         -- one unit across is one unit up on the glass
call gddm "GSCM", 3
sets = .array~of("ADMUWGEP", "ADMUWCSP", "ADMUWTRP", "ADMUWCIP", "ADMUWGGP", "ADMUWSRP")
do i = 1 to sets~items; call gddm "GSLSS", 2, sets[i], 64 + i; end
call put 65, 6, 5.5, 8, 3, 43, "Rasen Falcon"
call put 66, 5, 4.6, 7, 3, 33.5, "Vector lettering"
call put 67, 2, 2.6, 4, 3, 28.5, "Triplex Roman"
call put 68, 4, 2.6, 4, 3, 24, "Complex Italic"
call put 69, 3, 2.6, 4, 3, 19.5, "Fraktur, if you like"
call gddm "GSCH", .5, 1; call put 70, 7, 2.2, 3.6, 3, 15, "Slanted with GSCH"; call gddm "GSCH", 0, 1
/* round a point, each with its own GSCA */
do d = 0 to 330 by 30
  c = RxCalcCos(d, , "D"); s = RxCalcSin(d, , "D")
  call gddm "GSCA", c, s
  call put 70, d // 90 % 30 + 4, 1.5, 2.6, 80 + 4 * c, 23 + 4 * s, "5292-2"
end
call gddm "GSCA", 1, 0
/* centred, as GSQTB measures it */
t = "GDDM on an AS/400 terminal"
call gddm "GSCS", 67; call gddm "GSCB", 3, 5
xs = .array~of(0, 0, 0, 0, 0); ys = xs~copy
call gddm "GSQTB", t~length, t, 5, xs, ys
call put 67, 1, 3, 5, 50 - xs[5] / 2, 3, t
call gddm "GSCOL", 1; call gddm "GSMOVE", 50 - xs[5] / 2, 2.6; call gddm "GSLINE", 50 + xs[5] / 2, 2.6
call gddm "FSFRCE"
call gddm "FSTERM"
o = .stream~new(target); o~open("write replace")
o~charOut(station~picture~svg(.array~new, 2)~changeStr('height="576"', 'height="508" preserveAspectRatio="none"')); o~close
say station~aids~items "blocks sent"
exit
put: procedure
  parse arg set, colour, w, h, x, y, t
  call gddm "GSCS", set; call gddm "GSCOL", colour; call gddm "GSCB", w, h
  call gddm "GSCHAR", x, y, t~length, t
  return
::routine gddm
  use arg name, ...
  return .g~call(name, arg(2, "A"))
::requires "ScreenWorkstation.cls"
::requires "Gddm400.cls"
::requires "rxmath" LIBRARY

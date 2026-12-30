/* sales5292.rex -- a chart under a display file: SALES.dspf goes to the 5250 as
   characters, the chart as graphic blocks of the 5292 Model 2; both on one station.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
   usage: rexx sales5292.rex OUT.svg      Needs ESTATE_PACKAGES and the REXX_PATH of integration.json. */
parse arg target .
here = filespec("location", .context~package~name)
s = .stream~new(here"SALES.dspf"); src = s~arrayIn; s~close
t = .Dspf5250Target~new
file = t~read("SALES", src)
do p over t~problems(file); say p; end
values = .directory~new
share = .array~of(35, 28, 22, 15); names = .array~of("NORTH", "SOUTH", "EAST", "WEST")
do i = 1 to 4; values[names[i]] = t~shownAs(file~records[1]~field(names[i]), share[i]); end

machine = screenTerminal(here"../plugins")
if machine~isA(.String) then do; say machine "is not here"; exit 1; end
model = machine~findClass("PresentationSpace5250")~new
station = .Station5292~new(machine~findClass("DataStream5250Machine")~new(model, machine~findClass("CodePage037")~new))
wire = t~stream(file, file~records[1], values)
bad = station~consume(wire~left(2)) station~consume(wire~substr(3))      -- CLEAR UNIT, then the characters

pen = .Pen5292~new
pen~on~background(0)
pen~color(7)~style(1, 5, 1, 5)                                          -- the grid
do y over .array~of(114, 162, 210); pen~lines(60, y, 280, y); end
old = .array~of(62, 81, 74, 118); new = .array~of(88, 97, 126, 143); goal = .array~of(80, 100, 120, 140)
pen~style(15, 0, 15, 0)~fill("BOTH")
do i = 1 to 4
  x = 66 + 54 * (i - 1)
  pen~color(3)~box(x, 66, 18, trunc(old[i] * .96))
  pen~color(2)~box(x + 18, 66, 18, trunc(new[i] * .96))
end
pen~color(7)~lines(60, 222, 60, 66, 280, 66)                            -- the axes
pen~color(5)~weight(2)
line = .array~new
do i = 1 to 4; line~append(84 + 54 * (i - 1)); line~append(66 + trunc(goal[i] * .96)); end
pen~lines(line)~weight(1)~marker(5)~marks(line)
colours = .array~of(1, 2, 3, 5); from = 90                              -- the pie: polygons, clockwise from the top
do i = 1 to 4
  to = from - share[i] * 3.6
  a = .array~of(384, 170); steps = max(2, share[i] % 2)
  do k = 0 to steps
    d = from + (to - from) * k / steps
    a~append(format(384 + 60 * RxCalcCos(d, 9), , 0)); a~append(format(170 + 60 * RxCalcSin(d, 9), , 0))
  end
  pen~color(colours[i])
  if i = 4 then pen~style(2, 2, 2, 2)~fill("BOTH", "RIGHT")             -- one hatched, as IBM's +45 degree example
  pen~polygon(a)~style(15, 0, 15, 0)~fill("BOTH")
  pen~box(342, 288 - (16 + i) * 12 + 1, 9, 9)
  from = to
end
do i = 1 to 3                                                            -- the legend
  pen~color(word("3 2 5", i))~box(64 + 72 * (i - 1), 25, 9, 9)
end
n = 0
do w over pen~streams; bad = bad station~consume(w); n += w~length; end
if bad~strip \== "" then say "refused:" bad
say pen~blocks~items "graphic blocks," n "bytes; keys sent back:" station~aids~makeString(, " ")
lines = .array~new; do i = 1 to 24; lines~append(model~readLinearText(i, 1, 80)); end
o = .stream~new(target); o~open("write replace"); o~charOut(station~picture~svg(lines)); o~close
::requires "Dspf5250Target.cls"
::requires "ScreenWorkstation.cls"
::requires "Graphics5292.cls"
::requires "rxmath" LIBRARY

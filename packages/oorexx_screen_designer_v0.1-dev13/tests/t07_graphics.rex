/* t07_graphics.rex -- the 5292 Model 2: IBM's own examples, blocks, errors, and
   the station with characters and picture.  Pages are those of SA21-9247-6.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
   usage: rexx t07_graphics.rex PLUGINS                                      */
parse arg plugins .
.local~checks = 0; .local~fails = 0
-- the manual's own bytes
ibm = "FF93A342B041A040404 04A4164407292 95"~space(0)
p = .Pen5292~new~~on~~background(2)~~color(1)~~lines(0, 10, 100, 50)
call check "1-35: a red line on green, the pen writes the manual's 17 bytes", p~blocks[1]~c2x == ibm, p~blocks[1]~c2x
d = .Display5292~new; r = d~consume(ibm~x2c)
call check "  the display takes them: Cmd-12, switched on, mode ended", r["AID"]~c2x == "6F3C" & d~shown & \d~graphics
call check "  red from (0,10) to (100,50), green elsewhere", d~pel(0, 10) = 1 & d~pel(100, 50) = 1 & d~pel(101, 50) = 2 & d~pel(479, 287) = 2
call same "2-92: polyline of three points", .Pen5292~new~~lines(0, 10, 100, 50, 150, 25), "A040404 04A41644072425640 5992"
call same "2-96: the same as a polygon", .Pen5292~new~~polygon(0, 10, 100, 50, 150, 25), "A540404 04A41644072425640 5992"
call same "2-81: red two steps darker", .Pen5292~new~~table(1, 5, 0, 0), "B441684092"
call same "2-85: begin with the third segment, 1 pel", .Pen5292~new~~styleOffset(3, 1), "B261"
call same "2-89: solid edge, +45 degree fill, 3 to the left", .Pen5292~new~~fill("BOTH", "RIGHT", 3), "B74843"
call check "2-86: red over white is white by OR, turquoise by XOR, red by replace", over("OR") over("XOR") over("REPLACE") == "7 6 1", over("OR") over("XOR") over("REPLACE")
d = .Display5292~new; d~consume(.Pen5292~new~table(1, 5, 0, 0)~blocks[1])
call check "2-81: the colour of index 1 then", d~rgb(1) == "#B60000" & d~rgb(2) == "#00FF00", d~rgb(1)
-- styles
d = show(.Pen5292~new~~style(3, 5, 4, 2)~~lines(0, 5, 27, 5))
call check "a style, twice round", d~row(5)~left(28) == "7770000077770077700000777700", d~row(5)~left(28)
d = show(.Pen5292~new~~style(10, 2, 2, 2)~~styleOffset(3, 1)~~lines(0, 5, 21, 5))
call check "2-85: its picture: 1 pel, 2 off, then 10, 2, 2, 2", d~row(5)~left(22) == "7007777777777007700777", d~row(5)~left(22)
d = show(.Pen5292~new~~scan(10, 7, "111000001111"))
call check "2-94: a scan line: 3 set, 5 not, 4 set", d~row(7)~substr(11, 12) == "777000007777", d~row(7)~substr(11, 12)
d = show(.Pen5292~new~~scan(476, 7, "111111"))
call check "  over the edge it is cut off", d~row(7)~right(6) == "007777" & d~row(8)~left(3) == "000", d~row(7)~right(6)
d = show(.Pen5292~new~~background(5)~~mix("XOR")~~background(1)~~mix("OR")~~background(2))
call check "2-90: the background is written with the current function", d~pel(9, 9) = 6, d~pel(9, 9)
-- areas
d = show(.Pen5292~new~~shield(20, 20, 40, 20, 40, 40, 20, 40)~~shield(26, 26, 34, 26, 34, 34, 26, 34)~~polygon(10, 10, 50, 10, 50, 50, 10, 50)~~color(1)~~polygon(100, 10, 150, 10, 150, 50, 100, 50))
call check "2-96: a shield is left out, a shield in a shield is not", d~pel(15, 30) = 7 & d~pel(23, 30) = 0 & d~pel(30, 30) = 7
call check "  and the next polygon has none", d~pel(125, 30) = 1
d = show(.Pen5292~new~~fill("INSIDE")~~box(10, 10, 20, 20)); e = show(.Pen5292~new~~fill("BOUNDARY")~~box(10, 10, 20, 20))
call check "inside only and boundary only", d~pel(15, 15) = 7 & e~pel(15, 15) = 0 & e~pel(10, 15) = 7
-- blocks
a = .array~new; do i = 0 to 299; a~append(i); a~append(i // 288); end
p = .Pen5292~new~~lines(a); b = p~blocks; ok = .true; do x over b; if x~length > 256 | x~length < 11 then ok = .false; end
call check "300 points: spanned with 91, no block over 256", ok & b~items = 5 & b[1]~right(1) == "91"x & b[2]~left(1) \== "FF"x & b~lastItem~right(1) == "95"x, b~items
d = show(p); call check "  one line comes out", d~pel(0, 0) = 7 & d~pel(150, 150) = 7 & d~pel(287, 287) = 7
call check "a short block is filled with 40", .Pen5292~new~~on~blocks[1]~c2x == "FF93954040404040404040", .Pen5292~new~~on~blocks[1]~c2x
d = .Display5292~new
call check "FFFF: reset, Cmd-8", d~consume("FFFF"x)["AID"]~c2x == "6F38"
call check "a block without FF when no picture is under way is refused", d~consume(copies("40"x, 11))["CODE"] == "BLOCK"
call check "96: no key is sent back", d~consume(.Pen5292~new~~quiet~blocks[1])["AID"] == ""
-- errors, 2-105
call wrong "G1: a byte that is none", "FF93204040404040404095", "G1"
call wrong "G2: an order that is none", "FF979340404040404040 95", "G2"
call wrong "G3: colour index 0 cannot be changed", "FFB440684092404040404095", "G3"
call wrong "G3: marker 9", "FFB54993939393939393 95", "G3"
a = .array~new; do i = 1 to 130; a~append(i); a~append(i // 2 * 50); end
d = .Display5292~new; code = ""; do x over .Pen5292~new~~polygon(a)~blocks; code = d~consume(x)["CODE"]; if code \== "" then leave; end
call check "G4: over 128 edges", code == "G4" & \d~graphics, code
d = .Display5292~new; r = d~consume(.Pen5292~new~~marks(1, 1, 50, 50)~blocks[1])
call check "G5: a marker over the edge: said (Cmd-9), and the others are drawn", r["CODE"] == "G5" & r["AID"]~c2x == "6F39" & d~pel(50, 50) = 7
do q over .array~of("lines(480, 0)", "lines(0, 288)", "color(8)", "table(0, 1, 1, 1)", "marker(9)", "style(16, 0, 0, 0)")
  parse var q m "(" args ")"
  call check "the pen refuses" q, refused(m, args)
end
-- the station
if plugins \== "" then do
  machine = screenTerminal(plugins)
  if machine~isA(.String) then call check "the Terminal Machine is there", .false, machine
  else do
    model = machine~findClass("PresentationSpace5250")~new
    s = .Station5292~new(machine~findClass("DataStream5250Machine")~new(model, machine~findClass("CodePage037")~new))
    no = s~consume("0440"x) s~consume("0411"x || "0000"x || "110202"x || "C1C2C3"x)
    w = .Pen5292~new~~on~~lines(a~section(1, 200))~~box(5, 5, 9, 9)~streams
    do x over w; no = no s~consume(x); end
    call check "characters and picture on one station", no~strip == "" & model~readLinearText(2, 2, 3) == "ABC" & s~picture~pel(6, 6) = 7, no
    call check "  a key for each block", s~aids~items = w~items & s~aids[1] == "6F3C"
    no = s~consume("0411"x || "0000"x || "110302"x || "C4"x)
    call check "  after the picture characters again", no == "" & model~readLinearText(3, 2, 1) == "D", no
    v = s~picture~svg(.array~of("a<b&c"))
    call check "  as SVG, with its text", v~pos("a&lt;b&amp;c") > 0 & v~pos('fill="#FFFFFF" d="M') > 0
  end
end
say "t07:" .checks - .fails "of" .checks
exit .fails
::routine same
  use arg what, pen, hex
  hex = hex~space(0); got = pen~blocks[1]~c2x
  call check what, got~substr(3, hex~length) == hex, got
::routine show
  use arg pen
  d = .Display5292~new
  do b over pen~blocks; r = d~consume(b); if \r["OK"] then say "refused" r["CODE"]; end
  return d
::routine over
  use arg how
  d = show(.Pen5292~new~~background(7)~~color(1)~~mix(how)~~lines(0, 0, 9, 0))
  return d~pel(4, 0)
::routine wrong
  use arg what, hex, code
  d = .Display5292~new; r = d~consume(hex~space(0)~x2c)
  call check what || ": Cmd-10, mode ended", r["CODE"] == code & r["AID"]~c2x == "6F3A" & \d~graphics, r["CODE"]
::routine refused
  use arg m, args
  signal on syntax name yes
  x = .Pen5292~new~sendWith(m, args~changeStr(" ", "")~makeArray(","))
  return .false
yes:
  return .true
::routine check
  use arg what, ok, seen = ""
  .local~checks = .checks + 1
  if ok == .true then do; say "  ok  " what; return; end
  .local~fails = .fails + 1
  say "  FAIL" what "[" || seen || "]"
::requires "Graphics5292.cls"
::requires "ScreenWorkstation.cls"

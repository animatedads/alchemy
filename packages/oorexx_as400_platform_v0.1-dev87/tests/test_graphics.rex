/* test_graphics.rex - CALL 'GDDM' from an RPG IV program: at the session, and over telnet to a terminal that shows pictures.
   What is compared is always a 5292 that got the bytes, never what the program meant.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6), lane screen-designer. */
.local~checks = 0; .local~bad = 0
here = filespec("location", .context~package~name); root = SysTempFileName("/tmp/as400-gfx-??????")
s = .As400System~new(root); j = s~newJob("H", "QSECOFR"); do f over .array~of("SHOP", "CHART"); do l over s~attach(j, here"../examples/"f, "SHOP"); call check "  " || l, l~pos("NOT created") = 0; end; end
ignore = j~do("CHGCURLIB SHOP"); o = j~do("CALL STOCKRUN"); call check "the stock is filled", o~ok, o~text
o = j~do("CALL STOCKCHT"); call check "a job without a display: GDDM is refused by name", \o~ok & o~text~pos("GDDM") > 0, o~text

say "the session"
t = .As400Session~new(s); why = t~send("USER=QSECOFR; ENTER"); call text "CHGCURLIB SHOP"
call check "the menu", t~text~pos("Main Menu") > 0, t~text
call text "CALL STOCKCHT"
call check "the program waits at its picture", t~state == "PROGRAM" & t~inPicture, t~state t~text
a = t~port~svg; if .syscargs~items > 0 then do; f = .stream~new(.syscargs[1]); f~open("write replace"); f~charOut(a); f~close; end
call check "  with something on it", a~length > 5000, a~length
bars = a
why = t~send("NONSENSE"); call check "a key that there is not", why \== "" & t~inPicture, why
why = t~send("F3"); call check "F3 ends the program, the menu is there", why == "" & t~state == "COMMAND" & t~text~pos("Main Menu") > 0, why t~state t~text
call text "CALL STOCKCHT"; call check "a second time: the same picture", t~port~svg == bars; why = t~send("ENTER")
t~graphical = .false; call text "CALL STOCKCHT"; call check "at a display without graphics it is refused by name", t~state == "COMMAND" & t~text~pos("GDDM") > 0, t~text

say "telnet"
do port = 23291 to 23330; s~network~server = .As400TelnetServer~new(s, .Doorman~new, port); o = j~do("STRTCPSVR"); if o~ok then leave; end
call check "the server listens", o~ok, o~text; .local~srv = s~network~server
c = .Caller~new(port, "IBM-5292-2"); c~pump; c~key("F1", 8, 52, "QSECOFR", 9, 52, "SESAME"); c~line("CHGCURLIB SHOP"); call check "a terminal IBM-5292-2 signs on", c~text~pos("Main Menu") > 0, c~text
c~line("CALL STOCKCHT"); call check "the picture comes in blocks, each one after the key of the one before", c~blocks > 2 & c~ahead = 0, c~blocks c~ahead
call check "  it is the session's picture, pel for pel", c~svg == bars, c~blocks c~text
c~key("33"); call check "  F3: the menu, and no picture left", c~text~pos("Main Menu") > 0 & c~dark, c~text
d = .Caller~new(port, "IBM-3179-2"); d~pump; d~key("F1", 8, 52, "QSECOFR", 9, 52, "SESAME"); d~line("CHGCURLIB SHOP"); d~line("CALL STOCKCHT")
call check "a terminal IBM-3179-2 is sent no graphic block, and told why", d~blocks = 0 & d~text~pos("GDDM") > 0, d~blocks d~text
e = .Caller~new(port, "IBM-5292-2"); e~key2 = "3A"x; e~pump; e~key("F1", 8, 52, "QSECOFR", 9, 52, "SESAME"); e~line("CHGCURLIB SHOP"); e~line("CALL STOCKCHT")
call check "a terminal that stops a picture is let go; the others work", e~gone & c~line("DSPSYSVAL QCCSID")~pos("37") > 0, e~gone c~text
ignore = j~do("ENDTCPSVR"); s~powerDown; address system "rm -rf '"root"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0

text: procedure expose t; w = t~send("CMDLINE="arg(1)"; ENTER"); if w \== "" then say "FAILED to send" arg(1)":" w; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(2500)~strip
  return
::requires "As400Telnet.cls"
::requires "Graphics5292.cls"
::requires "TN5250Automation.cls"

::class Doorman
::method check
  use strict arg user, password; return password == "SESAME"

/* a terminal: telnet by hand, the records to a 5292 of its own */
::class Caller
::attribute gone
::attribute blocks get                     /* graphic blocks that came */
::attribute ahead get                      /* those that came while one waited for its key */
::attribute key2                           /* what it answers to a block */
::method init
  expose socket kind have station model text blocks ahead gone key2
  use strict arg port, kind
  socket = .Socket~new; ignore = socket~connect(.InetAddress~new("127.0.0.1", port)); have = ""; blocks = 0; ahead = 0; gone = .false; key2 = "3C"x
  model = .PresentationSpace5250~new
  text = .DataStream5250Machine~new(model, .CodePage037~new); station = .Station5292~new(text)
::method pump
  expose socket kind have station text blocks ahead gone key2
  idle = 0
  do while idle < 4 & \gone
    did = .As400Server~turn(.array~of(.srv), 0.01)
    if socket~select(.array~of(socket), .array~new, .array~new, 0.02) < 1 then do; idle += did = 0; iterate; end
    idle = 0; b = socket~recv(8192); if b == .nil | b == "" then do; gone = .true; leave; end
    have = have || b; now = 0
    do while have \== ""
      if have~left(1) \== "FF"x then do
        p = have~pos("FFEF"x); if p = 0 then leave
        r = have~left(p - 1)~changeStr("FFFF"x, "FF"x); have = have~substr(p + 2); body = r~substr(7 + r~substr(7, 1)~c2d)
        picture = body~left(2) == "0411"x & (body~substr(5, 1) == "FF"x | station~picture~graphics)
        if body~right(4)~left(2) == "0452"x then body = body~left(body~length - 4); w = ""
        if picture then w = station~consume(body); else do while body \== ""      /* the machine takes one command at a time */
          a = text~consume(body); if a~ok then body = body~substr(a~value~consumedBytes + 1); else do; w = a~code; leave; end
        end
        if w \== "" then say "FAILED the 5292 refused:" w body~left(30)~c2x
        if picture then do; blocks += 1; now += 1; if now > 1 then ahead += 1; self~record("0101"x || key2); end
        iterate
      end
      if have~length < 3 then leave
      c = have~substr(2, 1)~c2x; o = have~substr(3, 1)
      if c == "FA" then do; p = have~pos("FFF0"x); if p = 0 then leave; have = have~substr(p + 2); self~send("FFFA1800"x || kind || "FFF0"x); iterate; end
      have = have~substr(4); if c == "FD" then self~send("FFFB"x || o); if c == "FB" then self~send("FFFD"x || o)
    end
  end
::method send
  expose socket
  ignore = socket~send(arg(1))
::method record
  self~send(.TelnetCodec~frameRecord(.TN5250RecordCodec~encode("00"x, arg(1))~value))
::method key
  b = "0101"x || arg(1)~x2c; do i = 2 to arg() by 3; b = b || "11"x || d2c(arg(i)) || d2c(arg(i + 1)) || dspfToEbcdic(arg(i + 2)); end
  self~record(b); self~pump
::method line
  self~key("F1", 20, 7, arg(1)); return self~text
::method text
  expose model
  t = ""; do i = 1 to 24; t = t || model~readLinearText(i, 1, 80)~translate(" ", "00"x)~strip("T") || "0A"x; end; return t
::method lines
  expose model
  o = .array~new; do i = 1 to 24; o~append(model~readLinearText(i, 1, 80)); end; return o
::method svg                               /* as As400GraphicsPort does it */
  expose station
  return station~picture~svg(self~lines, 2, "#f2f7f3")~changeStr('height="576"', 'height="508" preserveAspectRatio="none"')
::method dark
  expose station
  return \station~picture~shown

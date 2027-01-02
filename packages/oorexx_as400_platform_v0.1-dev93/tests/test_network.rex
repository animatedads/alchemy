/* test_network.rex - lines, interfaces, routes, hosts, and terminals over a real socket of this machine.
   The other end of telnet is the Terminal Machine's own client (ChatGPT), fed from the socket.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0
here = filespec("location", .context~package~name); root = SysTempFileName("/tmp/as400-test-??????")
s = .As400System~new(root); j = s~newJob("H", "QSECOFR"); .local~j = j; ignore = s~attach(j, here"../examples/SHOP")
say "lines and interfaces"
call shows "WRKNET", "LOOPBACK      *LOOPBACK   127.0.0.1        ACTIVE"; call ok "CRTLINETH ETH1 TEXT('First')"; call shows "WRKNET", "VARIED OFF"
call ok "ADDTCPIFC '127.0.0.2' ETH1 '255.0.0.0'"; call refuses "STRTCPIFC '127.0.0.2'", "TCP1B05", "its line is off"; call ok "VRYCFG ETH1 *LIN *ON"; call shows "WRKNET", "ETH1          *ELAN       127.0.0.2        ACTIVE"
call ok "ADDTCPIFC '203.0.113.9' ETH1 ALIASNAME(FAR)"; call refuses "STRTCPIFC FAR", "TCP1B05", "the host does not have that address"; call shows "WRKNET", "203.0.113.9      FAILED"
call shows "RUNSQL SQL('SELECT NAME FROM QUSRSYS/QATOCIFC WHERE LINE = ''ETH1'' ORDER BY NAME')", "FAR"
call refuses "ADDTCPIFC '127.0.0.2' ETH1 ALIASNAME(X)", "TCP1B13", "twice"; call refuses "ADDTCPIFC '1.2.3' ETH1", "CPD0084", "no address"; call refuses "ADDTCPIFC '1.2.3.400' ETH1", "CPD0084", "no address"; call refuses "ADDTCPIFC '1.2.3.4' ETH1 '255.0.255.0'", "CPD0084", "no mask"; call refuses "ADDTCPIFC '1.2.3.4' NOLINE", "CPF2702", "no line"
call refuses "DLTLIND ETH1", "CPF2615", "a line in use"; call refuses "RMVTCPIFC '127.0.0.2'", "TCP1B14", "an active interface"; call ok "CHGTCPIFC FAR TEXT('Elsewhere')"; call shows "WRKNET", "Elsewhere"; call ok "RMVTCPIFC FAR"
call ok "VRYCFG ETH1 *LIN *OFF"; call check "  its interface goes with it", s~network~statusOf("127.0.0.2") == "INACTIVE"; call shows "DSPMSG QSYS/QSYSOPR", "Interface 127.0.0.2 is ended"
say "XTP"
call ok "CRTLINXTP XTP1"; call refuses "ADDTCPIFC '10.36.0.1' XTP1", "ALC0023", "an address of XTP is no machine"; call ok "ADDTCPIFC 'tn5250.alchemy4' XTP1"; call refuses "VRYCFG XTP1 *LIN *ON", "CPF2640", "without a carrier it does not say ACTIVE"
c = .Carrier~new; s~network~carrier("XTP", c); call ok "VRYCFG XTP1 *LIN *ON"; call check "  the carrier has the service", c~names == "+tn5250.alchemy4", c~names; call ok "VRYCFG XTP1 *LIN *OFF"; call check "  and gives it back", c~names == "+tn5250.alchemy4 -tn5250.alchemy4", c~names
say "routes and hosts"
call ok "ADDTCPRTE *DFTROUTE NEXTHOP('10.0.0.1')"; call ok "ADDTCPRTE '10.36.0.0' '255.255.0.0' '10.0.0.9'"; call ok "ADDTCPRTE '10.36.5.0' '255.255.255.0' '10.0.0.7'"; call refuses "ADDTCPRTE '10.36.5.1' '255.255.255.0' '10.0.0.7'", "CPD0084", "a machine is no network"
n = s~network; call check "the longest mask counts", n~routeTo("10.36.5.4")[3] n~routeTo("10.36.6.4")[3] n~routeTo("8.8.8.8")[3] == "10.0.0.7 10.0.0.9 10.0.0.1"; call ok "RMVTCPRTE '10.36.5.0' '255.255.255.0'"; call check "  one less", n~routeTo("10.36.5.4")[3] == "10.0.0.9"
call ok "ADDTCPHTE '10.0.0.14' 'Paisley.example'"; call check "a host's name", n~resolve("PAISLEY.example") == "10.0.0.14" & n~resolve("nobody") == .nil; call shows "NETSTAT *HST", "paisley.example"
say "who may"
call ok "CRTUSRPRF OPER SPCAUT(*JOBCTL)"; call ok "CRTUSRPRF ANN"; .local~j = s~newJob("O", "OPER"); call ok "ENDTCPIFC LOOPBACK"; call ok "STRTCPIFC LOOPBACK"; call refuses "ADDTCPHTE '1.2.3.4' X", "CPF2622", "an operator starts and ends, and changes nothing"
.local~j = s~newJob("A", "ANN"); call shows "WRKNET", "LOOPBACK"; call refuses "ENDTCPIFC LOOPBACK", "CPF2622", "ANN"; call refuses "RUNSQL SQL('DELETE FROM QUSRSYS/QATOCIFC')", "CPF9802", "nor by SQL"
.local~j = j; call refuses "STRTCPSVR", "ALC0021", "nobody serves"

say "a terminal"
do port = 23251 to 23290; n~server = .As400TelnetServer~new(s, .Doorman~new, port); o = j~do("STRTCPSVR"); if o~ok then leave; end
call check "the server listens", o~ok & n~serving, o~text; call ok "VRYCFG ETH1 *LIN *ON"; call check "  at the loopback only, telnet being no secret", n~server~places~items = 1; call shows "WRKNET", "127.0.0.1:"port || "  ACTIVE"
.local~srv = n~server; t = .Terminal~new(port); .local~t = t; t~pump
call check "the sign on, drawn by the other end's own 5250", t~text~pos("AlchemyOS4 Environment") > 0 & t~text~pos("QPADEV0001") > 0, t~text
t~key("ENTER", 8, 52, "ANN", 9, 52, "WRONG"); call check "a wrong password", t~text~pos("CPF1120") > 0, t~text; t~key("ENTER", 9, 52, "SESAME"); call check "the user that stands there need not be typed again", t~text~pos("AlchemyOS4 Main Menu") > 0, t~text
call shows "NETSTAT *CNN", "ANN/QPADEV0001"; t~command("CHGCURLIB SHOP"); t~command("CALL MAINT"); call check "an RPG IV program shows its display file at a terminal", t~text~pos("Customer Maintenance") > 0, t~text
t~key("F3"); t~key("ENTER", , , ); t~key("F12");
ignore = s~attach(j, here"../examples/DISPLAY"); t~command("CHGCURLIB DISPLAY"); t~command("CALL ATTP")
t~key("ENTER", 15, 40, "  123M"); call check "a negative number as a 5250 sends it: blanks before, the sign in the last digit", t~text~pos(" 1234-") > 0, t~text; t~key("ENTER", 15, 40, "    7}"); call check "  70-", t~text~pos("   70-") > 0, t~text; t~key("ENTER", 15, 40, "    12"); call check "  a positive one", t~text~pos("   12" || "0A"x) > 0, t~text
t~key("F3"); t~command("CHGCURLIB SHOP"); u = .Terminal~new(port); u~pump; call check "a second terminal has its own device", u~text~pos("QPADEV0002") > 0, u~text
t~key("F6"); call check "a key that does nothing leaves the screen and says so on line 24", t~said~pos("F6 is not a key") > 0, t~said
call ok "VRYCFG QPADEV0002 *DEV *OFF"; u~pump; call check "a device varied off: its terminal is gone, the other stays", u~gone & n~server~peers~items = 1; w = .Terminal~new(port); w~pump; call check "  and it is not given to the next one", w~text~pos("QPADEV0003") > 0, w~text; w~close; call turns; call check "one that hangs up is let go", n~server~peers~items = 1
say "what comes over a network"
do x over .array~of(.array~of("not a telnet", "GET / HTTP/1.1"||"0D0A0D0A"x), .array~of("no 5250", "FFFB18FFFA1800"x || "XTERM" || "FFF0"x), .array~of("a refusal", "FFFC18"x), .array~of("no end", copies("x", 20000)))
  r = .Raw~new(port); call turns; r~send(x[2]); call turns 12; if x[1] == "not a telnet" then call check "  " || x[1] || ": it waits, and has no screen", n~server~peers~lastItem~session == .nil; else call check "  " || x[1] || ": let go", n~server~peers~items = 1 + (r~late > 0), n~server~peers~items; r~close; call turns
end
do x over .array~of(.array~of("a field that is not there", "0101F1110101"x || "C1"x), .array~of("no field where one belongs", "0101F1C1C2"x), .array~of("a record too short", "00"x), .array~of("a wrong length", "00FF12A00000040000030101F1"x))
  v = .Terminal~new(port); v~pump; if x[2]~length > 8 | x[2]~length = 1 then v~raw(x[2]); else v~record(x[2]); call check "  " || x[1] || ": it costs that terminal only", v~gone & n~server~peers~items = 1
end
v = .Terminal~new(port); v~pump; do 5; v~key("ENTER", 8, 52, "QSECOFR", 9, 52, "GUESS"); end; call check "  five wrong passwords: gone", v~gone
v = .Terminal~new(port); v~pump; v~key("ENTER", 8, 52, "ANN; PASSWD=SESAME", 9, 52, "X"); call check "  a ; does not make a second field", v~said~pos("USER has 10 places") > 0, v~said; v~close; call turns
call check "after all that the first terminal works", t~command("DSPLIBL")~pos("SHOP") > 0, t~text
do 25; r = .Raw~new(port); call turns 2; end; call check "at most" n~server~MOST "terminals", n~server~peers~items <= n~server~MOST; call check "  and those there still work", t~command("DSPSYSVAL QCCSID")~pos("37") > 0, t~text
call ok "ENDTCPIFC LOOPBACK"; t~pump; call check "the interface ends: no terminal, no job, no listener", t~gone & n~server~peers~items = 0 & n~server~places~items = 0 & \n~serving & s~jobNamed("QPADEV0001")~status == "OUTQ"
call ok "STRTCPIFC LOOPBACK"; call check "  and starts with its server", n~serving; call ok "ENDTCPSVR"; call check "  until that is ended", \n~serving
s~powerDown; s = .As400System~new(root); .local~j = s~newJob("H", "QSECOFR"); call shows "WRKNET", "127.0.0.2        ACTIVE"; call shows "WRKNET", "tn5250.alchemy4  FAILED"
s~powerDown; address system "rm -rf '"root"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0

turns: procedure; n = 4; if arg(1, "E") then n = arg(1); do n; ignore = .As400Server~turn(.array~of(.srv), 0.01); end; return
ok: procedure; parse arg c; o = .j~do(c); call check "  ok:" c, o~ok, o~text; return
refuses: procedure; c = arg(1); o = .j~do(c); m = "nothing"; if o~message \== .nil then m = o~message~id; call check "  " || arg(2) || ":" arg(3), m == arg(2), c "->" o~text; return
shows: procedure; o = .j~do(arg(1)); call check "  " || arg(1) "shows" arg(2), o~ok & o~text~pos(arg(2)) > 0, o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(2500)~strip
  return
::requires "As400Telnet.cls"
::requires "TN5250Automation.cls"

::class Doorman
::method check
  return arg(2) == "SESAME"
::class Carrier
::attribute names
::method init
  self~names = ""
::method open
  self~names = strip(self~names "+"arg(1)); return ""
::method close
  self~names = self~names "-"arg(1); return ""
::class Raw                                /* a socket and nothing else */
::attribute socket
::attribute late
::method init
  self~socket = .Socket~new; ignore = self~socket~connect(.InetAddress~new("127.0.0.1", arg(1))); self~late = 0
::method send
  t = arg(1); do while t \== ""; if self~socket~select(.array~new, .array~of(self~socket), .array~new, 1) < 1 then return; n = self~socket~send(t~left(min(2000, t~length))); if n < 1 then return; t = t~substr(n + 1); ignore = .As400Server~turn(.array~of(.srv), 0.01); end
::method close
  ignore = self~socket~close
::class Terminal
::attribute gone
::attribute said
::method init
  expose raw run
  raw = .Raw~new(arg(1)); run = .TN5250RuntimeSession~new("T"); self~gone = .false; self~said = ""
::method pump
  expose raw run
  idle = 0; do while idle < 3 & \self~gone
    did = .As400Server~turn(.array~of(.srv), 0.01); if raw~socket~select(.array~of(raw~socket), .array~new, .array~new, 0.02) < 1 then do; idle += did = 0; iterate; end
    idle = 0; b = raw~socket~recv(4096); if b == .nil | b == "" then do; self~gone = .true; return; end
    p = b~pos("0421"x || "22"x); if p > 0 then self~said = ebcdicText(b~substr(p + 3, 77)); f = run~feedNetwork(b); if \f~ok then do; if p = 0 then say "FAILED the terminal refused:" f~code f~detail; iterate; end
    raw~send(f~value~outboundBytes)
  end
::method text
  expose run
  t = ""; do r over run~snapshot~textRows; t = t || r~translate(" ", "00"x)~strip("T") || "0A"x; end; return t
::method raw
  expose raw
  raw~send(.TelnetCodec~frameRecord(arg(1))); self~pump
::method record
  self~raw(.TN5250RecordCodec~encode("00"x, arg(1))~value)
::method key                               /* key(name, row, column, text, ...) */
  aid = "F1"x; if arg(1) \== "ENTER" then aid = d2c(48 + arg(1)~substr(2)); b = "0101"x || aid
  if arg(2, "E") then do i = 2 to arg() by 3; b = b || "11"x || d2c(arg(i)) || d2c(arg(i + 1)) || dspfToEbcdic(arg(i + 2)); end
  self~said = ""; self~record(b)
::method command
  expose run
  use arg c
  row = 20; if run~snapshot~textRows[21]~pos("===>") > 0 then row = 21; self~key("ENTER", row, 7, c); return self~text
::method close
  expose raw
  raw~close; self~gone = .true
::routine ebcdicText
  a = xrange("20"x, "7E"x); return arg(1)~translate(a || " ", dspfToEbcdic(a) || "00"x, "?")

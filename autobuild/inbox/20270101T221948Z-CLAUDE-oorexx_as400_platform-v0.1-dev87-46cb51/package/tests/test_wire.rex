/* test_wire.rex - 5250 and FTP over a line in Muse's switch: every byte goes through it.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0; .local~turn = .Wheel~new
root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); lab = .As400Lab~new(s, root); .local~lab = lab; pw = lab~door~text; me = "10.0.10.10"
call ok "CRTLINETH ETHLINE"; call ok "ADDTCPIFC '10.0.10.10' ETHLINE"; call ok "VRYCFG ETHLINE *LIN *ON"; call ok "CRTUSRPRF ANN"
call sw "configure terminal", "vlan 10", "exit", "vlan 20", "exit", "interface range Gi0/1-3", "switchport access vlan 10", "end"
ignore = lab~do("plug ETHLINE 1"); pc = station("PC1", "10.0.10.5", 2); pc3 = station("PC2", "10.0.10.6", 3)
say "nobody listens yet"
call check "refused", pc~call(me, 23)~string~pos("refused") > 0; call check "an address of nobody", pc~call("10.0.10.77", 23) == "nobody answers for 10.0.10.77"; call check "another network without a router", pc~call("10.9.9.9", 23) == "no way to 10.9.9.9"
o = .j~do("STRTCPSVR *TELNET"); call check "it listens at port 23", o~text~pos("listens at 10.0.10.10:23.") > 0, o~text; call check "  and not at the host", o~text~pos("not at 127.0.0.1: this system is in a laboratory") > 0, o~text; call shows "WRKNET", "10.0.10.10:23"
do h over .array~of(23, 2323); k = .Socket~new; r = k~connect(.InetAddress~new("127.0.0.1", h)); ignore = k~close; call check "  the host has no port" h, r \== 0; end
say "a 5250 session"
t = .WireTerminal~new(pc, me); call check "the sign on screen", t~text~pos("Sign On") > 0, t; ignore = t~signOn("ANN", "WRONG"); call check "a wrong password", t~text~pos("CPF1120") > 0, t~text; ignore = t~signOn("ANN", pw); call check "the menu", t~text~pos("AlchemyOS4 Main Menu") > 0, t~text
ignore = t~command("DSPLIBL"); call check "a command", t~text~pos("QTEMP") > 0, t~text; call shows "NETSTAT *CNN", "10.0.10.5        10.0.10.10:23"; call check "the segments are in the journal of the station", pc~tcpJournal~items > 20
t2 = .WireTerminal~new(pc3, me); call check "a second terminal has its own device", t2~text~pos("QPADEV0002") > 0, t2~text
say "FTP"
call ok "STRTCPSVR *FTP"; call ok "CRTSRCPF QGPL/SRC"; f = .WireFtp~new(pc, me); call check "log on", f~log("QSECOFR", pw)~left(3) == 230; r = f~ask("PASV"); call check "the way back is the address of the line", r~pos("(10,0,10,10,") > 0, r
big = ""; do i = 1 to 900; big = big || "line" i~right(6) copies("abcdefg ", 6)"."||"0D0A"x; end
r = f~up("STOR QGPL/SRC.BIG", big); call check big~length "bytes go in", r~left(3) == 226, r; r = f~down("RETR QGPL/SRC.BIG"); call check "  and out, more than one window, each the same", r~left(3) == 226 & f~got == big, r f~got~length
ignore = f~ask("TYPE I"); call ok "CRTSAVF QGPL/A"; call ok "SAVLIB QGPL QGPL/A"; r = f~down("RETR QGPL/A"); call check "a save file", r~left(3) == 226 & f~got~length > 1000, r
say "an access list stops one and not the other"
call sw "configure terminal", "ip access-list extended EDGE", "deny tcp any host 10.0.10.10 eq 23", "permit ip any any", "exit", "interface Gi0/3", "ip access-group EDGE in", "end"
call check "no answer at 23", pc3~call(me, 23) == "no answer from 10.0.10.10:23"; g = .WireFtp~new(pc3, me); call check "FTP goes on", g~log("ANN", pw)~left(3) == 230; call check "PC1 is at another port", t~command("DSPLIBL")~pos("QTEMP") > 0
say "a cable goes, and comes back"
call sw "fault inject pc1-drop link-down"; x = f~s~send("PWD"||"0D0A"x); do 3; .turn~turn; end; call check "no answer without a cable", f~s~recv(100) == .nil; call sw "fault clear pc1-drop"; do 4; ignore = pc~advanceTick; end; r = f~ask; call check "what was sent goes again, and the session lives", r~left(3) == 257, r
call check "  the terminal, too", t~command("DSPLIBL")~pos("QTEMP") > 0
call sw "fault inject pc1-drop link-down"; x = f~s~send("NOOP"||"0D0A"x); do 25; ignore = pc~advanceTick; end; call check "  but not for ever", f~ask == "(closed)"; call sw "fault clear pc1-drop"
say "ends"
f = .WireFtp~new(pc, me); ignore = f~log("ANN", pw); r = f~ask("QUIT"); call check "QUIT", r~left(3) == 221 & f~ask == "(closed)", r
v = .WireTerminal~new(pc, me); do 5; ignore = v~signOn("QSECOFR", "GUESS"); end; call check "five wrong passwords: gone", v~gone
f = .WireFtp~new(pc, me); ignore = f~log("ANN", pw); call ok "ENDTCPSVR *FTP"; call check "ENDTCPSVR ends its connections", f~ask == "(closed)"; call check "  and its port", pc~call(me, 21)~string~pos("refused") > 0
call ok "VRYCFG ETHLINE *LIN *OFF"; t~pump; call check "a line that is varied off ends the terminal", t~gone; call check "  nobody is at the address", pc~call(me, 23) == "nobody answers for 10.0.10.10"
call ok "VRYCFG ETHLINE *LIN *ON"; t = .WireTerminal~new(pc, me); call check "varied on, the server listens again", t~text~pos("Sign On") > 0, t
say "a desk: the real network of the host, up to the station"
do p = 23391 to 23430; r = lab~do("desk D1 10.0.10.7 4" p me "23")[1]; if r~left(4) == "Desk" then leave; call sw "configure terminal", "interface Gi0/4", "end"; leave; end; call sw "configure terminal", "interface Gi0/4", "switchport access vlan 10", "end"; call check "a desk", r~pos("at 127.0.0.1:"p) > 0, r
k = .Socket~new; ignore = k~connect(.InetAddress~new("127.0.0.1", p)); do 5; .turn~turn; end; b = ""; if k~select(.array~of(k), .array~new, .array~new, 1) > 0 then b = k~recv(100); call check "  TN5250D greets through it", b == "FFFD18"x, b~c2x; call shows "NETSTAT *CNN", "10.0.10.7"
ignore = k~close; do 5; .turn~turn; end; call check "  it hangs up on both sides", .j~do("NETSTAT *CNN")~text~pos("10.0.10.7") = 0
lab~powerDown; s~powerDown; address system "rm -rf '"root"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0
station: st = .As400Station~new(arg(1), "0200.0000.00A"arg(3), arg(2)); r = .s~network~cable(arg(1))~connect(st, .lab~switch~port(arg(3)), "copper"); return st
sw: do i = 1 to arg(); a = .lab~do("switch" arg(i)); do l over a; if l~strip~left(1) == "%" & l~pos("%LINK") = 0 then call check "the switch takes" arg(i), .false, l; end; end; return
shows: o = .j~do(arg(1)); call check arg(1) "->" arg(2), o~text~pos(arg(2)) > 0, o~text; return
ok: o = .j~do(arg(1)); call check arg(1), o~ok, o~text; return
refuses: o = .j~do(arg(1)); id = ""; if o~message \== .nil then id = o~message~id; call check arg(3), id == arg(2), o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
::class Wheel
::method turn
  ignore = .lab~turn(0.001)
::requires "As400System.cls"
::requires "wire_clients.cls"

/* test_lab.rex - an Ethernet line in a port of Muse's switch, PING, links that go and come.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0
root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); n = s~network
say "plugging in"
call ok "CRTLINETH ETHLINE"; call ok "CRTLINXTP XTPLINE"; call ok "ADDTCPIFC '10.0.10.10' ETHLINE"; lab = .As400Lab~new(s, root); .local~lab = lab; call sw "configure terminal", "vlan 10", "exit", "vlan 20", "exit", "interface range Gi0/1-3", "switchport access vlan 10", "end"
call check "a line that is not there", lab~do("plug NOLINE 1")[1]~pos("no line NOLINE") > 0; call check "XTP is no Ethernet", lab~do("plug XTPLINE 1")[1]~left(1) == "%"; call check "a port as a word", lab~do("plug ETHLINE one")[1]~abbrev("plug LINE"); call check "varied off: it is plugged in, and there is no link", lab~do("plug ETHLINE 1")[1]~abbrev("Connected") & line()~status == "VARIED OFF"; call check "  twice is refused", lab~do("plug ETHLINE 2")[1]~left(1) == "%"; ignore = lab~do("host PRINTER 10.0.10.20 2"); ignore = lab~do("host FAR 10.0.10.30 3")
call ok "VRYCFG ETHLINE *LIN *ON"; call shows "WRKNET", "ETHLINE       *ELAN       10.0.10.10       ACTIVE"; m = line()~wire~macAddress; call check "an address of its own making, the same each time", m~left(5) == "0200." & .As400Wire~new("ETHLINE", s~name)~macAddress == m & .As400Wire~new("LINE2", s~name)~macAddress \== m, m; call says "show cdp neighbors detail", "AlchemyOS4"; call says "show mac address-table", m
say "PING"
call shows "PING '10.0.10.20'", "5 of 5 answered"; call shows "PING '10.0.10.10' 1", "by this system"; call shows "PING '127.0.0.1' 1", "1 of 1"; call refuses "PING '10.0.10.99' 1", "ALC0088", "nobody there"; call refuses "PING '10.0.10' 1", "CPD0084", "no address"; call refuses "PING NOHOST", "ALC0088", "no such host"; call ok "ADDTCPHTE HOSTNAME('printer.lab') INTNETADR('10.0.10.20')"; call shows "PING 'printer.lab' 1", "from 10.0.10.20"; call refuses "PING '10.0.10.20' 0", "CPD0084", "no packets"
call check "the printer reaches us", station("PRINTER")~ping("10.0.10.10")~abbrev("PING OK"), station("PRINTER")~ping("10.0.10.10"); call check "nobody signs on over it", station("PRINTER")~tcpConnect("10.0.10.10", 23)~pos("refused") > 0
call sw "configure terminal", "interface Gi0/3", "switchport access vlan 20", "end"; call refuses "PING '10.0.10.30' 1", "ALC0088", "another VLAN is another world"; call sw "configure terminal", "interface Gi0/1", "switchport access vlan 20", "end"; call shows "PING '10.0.10.30' 1", "1 of 1"; call refuses "PING '10.0.10.20' 1", "ALC0088", "  and now the printer is in the other one"; call sw "configure terminal", "interface range Gi0/1,Gi0/3", "switchport access vlan 10", "end"
say "a link goes and comes"
call sw "configure terminal", "interface Gi0/1", "shutdown", "end"; n~look; call shows "WRKNET", "10.0.10.10       RCYPND"; call shows "WRKCFGSTS", "RCYPND"; call check "the operator hears of it", last()~pos("lost its link") > 0, last(); call refuses "PING '10.0.10.20' 1", "ALC0088", "no way out"; call refuses "DLTLIND ETHLINE", "CPF2615", "it is still varied on"; call sw "configure terminal", "interface Gi0/1", "no shutdown", "end"; n~look; call check "  and again", last()~pos("has its link again") > 0, last(); call shows "PING '10.0.10.20' 1", "1 of 1"
call sw "fault inject ethline-drop link-down"; call shows "WRKNET", "RCYPND"; call sw "fault clear ethline-drop"; call shows "WRKNET", "10.0.10.10       ACTIVE"
call ok "VRYCFG ETHLINE *LIN *OFF"; call check "varied off: the port of the switch is down", lab~switch~port(1)~linkState \== "connected", lab~switch~port(1)~linkState; call check "  its address is forgotten there", lab~do("switch show mac address-table")~toString~pos(m) = 0; call check "  the printer finds nobody", station("PRINTER")~ping("10.0.10.10")~abbrev("PING FAIL"); call ok "VRYCFG ETHLINE *LIN *ON"; call shows "PING '10.0.10.20' 1", "1 of 1"
ignore = lab~do("unplug ETHLINE"); call shows "WRKNET", "RCYPND"; call shows "DSPOBJD ETHLINE *LIND", "no cable"; ignore = lab~do("plug ETHLINE 4 fibre"); call sw "configure terminal", "interface Gi0/4", "switchport access vlan 10", "end"; call shows "PING '10.0.10.20' 1", "1 of 1"; call shows "DSPOBJD ETHLINE *LIND", "fibre to SWLAB"
say "an address twice, and the way of a route"
ignore = station("FAR")~arp("10.0.10.20"); call ok "ADDTCPIFC '10.0.10.30' ETHLINE ALIASNAME(TWICE)"; call refuses "STRTCPIFC '10.0.10.30'", "TCP1B05", "another station has it"; call ok "ADDTCPRTE '10.9.0.0' SUBNETMASK('255.255.0.0') NEXTHOP('10.0.10.20')"; o = .j~do("PING '10.9.9.9' 1"); call check "by the next hop, that is no router", o~message~id == "ALC0088" & o~text~pos("line ETHLINE and 10.0.10.20") = 0 & o~text~pos("no reply") > 0, o~text
call ok "RMVTCPIFC '10.0.10.30'"; call check "a line of the host is as it was", n~ping("10.0.10.20")[1] == "line ETHLINE"
say "the next day"
call sw "write memory"; s~powerDown; s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); lab = .As400Lab~new(s, root); .local~lab = lab; call shows "PING '10.0.10.20' 1", "1 of 1"; call says "show vlan brief", "VLAN0020"
s~powerDown; address system "rm -rf '"root"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0
line: return .s~qsys~find("ETHLINE", "*LIND")
last: .s~network~look; return .s~operatorQueue~messages~lastItem~string
station: do c over .lab~switch~port(1)~class~package~findClass("NetworkConnector")~allConnectors; if c~name \== arg(1)~lower"-drop" then iterate; do e over c~ends; if e \== .nil then if e~kind == "endpoint" then return e~owner; end; end; return .nil
sw: do i = 1 to arg(); a = .lab~do("switch" arg(i)); do l over a; if l~strip~left(1) == "%" & l~pos("%LINK") = 0 then call check "the switch takes" arg(i), .false, l; end; end; return
says: a = .lab~do("switch" arg(1))~toString; call check "switch:" arg(1) "->" arg(2), a~pos(arg(2)) > 0, a; return
shows: o = .j~do(arg(1)); call check arg(1) "->" arg(2), o~text~pos(arg(2)) > 0, o~text; return
ok: o = .j~do(arg(1)); call check arg(1), o~ok, o~text; return
refuses: o = .j~do(arg(1)); id = ""; if o~message \== .nil then id = o~message~id; call check arg(3), id == arg(2), o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
::requires "As400System.cls"

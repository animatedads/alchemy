/* test_cloud.rex - an IBM i ordered in Muse's emulated IBM Cloud, and what comes up.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
if SysSearchPath("REXX_PATH", "Providers.cls") == "" then do; say "NOT RUN: the cloud emulator (oorexx_cloud_emulator, Muse) is not in REXX_PATH.  0 checks of the cloud."; exit 0; end
.local~checks = 0; .local~bad = 0; .local~turn = .Wheel~new
root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); lab = .As400Lab~new(s, root); .local~lab = lab
call sw "configure terminal", "vlan 10", "exit", "interface range Gi0/1-4", "switchport access vlan 10", "end", "write memory"
say "an order"
call no "ibmcloud pi workspace create ws1", "missing-option --datacenter"; call yes "ibmcloud pi workspace create ws1 --datacenter lon06 --group g1 --plan public", "OK workspace ws1"
call no "ibmcloud pi subnet create n1 --cidr-block 172.16.0.0/24 --net-type private", "subnet-outside-vpc"; call yes "ibmcloud pi subnet create net1 --cidr-block 10.3.1.0/24 --net-type=private", "gateway 10.3.1.1"; call yes "ibmcloud pi subnet list", "10.3.1.0/24"
call yes "ibmcloud is security-group-create sg1 --vpc ws1", "ingress-default-deny"; order = 'ibmcloud pi instance create PROD-I --image AlchemyOS4 --subnets "net1 10.3.1.10 sg1" --memory 8 --processors 0.5 --sys-type s1022'
call no order, "nothing leads to the cloud"; call yes "edge 192.168.10.1 1", "Connected"; call no "edge 192.168.10.2 2", "is there"
call no order~changeStr("AlchemyOS4", "IBMi-75-05-2924-1"), "there is AlchemyOS4"; call no order~changeStr("s1022", "z16"), "sys-type"; call no order~changeStr("sg1", "sg9"), "no-sg sg9"; call no order~changeStr("10.3.1.10", "10.3.1.1"), "is the gateway"; call no order "--gpu 4", "unknown-option"; call no "ibmcloud pi volume create", "not-modelled"
call yes order, "OK instance PROD-I 10.3.1.10 in net1 status ACTIVE"; call no order, "instance-exists"; call yes "ibmcloud pi instance list", "PROD-I           ACTIVE     10.3.1.10"; call yes "ibmcloud pi instance get PROD-I", "Servers           none"; call yes "ibmcloud pi instance console get PROD-I", "password of this start"
g = lab~cloud~guests["PROD-I"]; pw = g~password~text; call check "a system of its own", g~system \== s & g~system~name == "PRODI" & s~name \== "PRODI", g~system~name; call yes "on PROD-I WRKNET", "10.3.1.10        ACTIVE"; call yes "on PROD-I NETSTAT *RTE", "10.3.1.1"
say "nobody comes in yet"
pc = station("PC1", "192.168.10.5", 2); me = "10.3.1.10"
call check "no rule: silence", pc~call(me, 23) == "no answer from 10.3.1.10:23"; call yes "seen", "sg-ingress-deny sg1 tcp 23 from 192.168.10.5"
call yes "ibmcloud is security-group-rule-add sg1 --protocol tcp --port 23 --remote 192.168.10.0/24", "OK sg"; call check "a rule, and no server: refused", pc~call(me, 23)~string~pos("refused") > 0
call yes "on PROD-I STRTCPSVR *TELNET", "listens at 10.3.1.10:23."; t = .WireTerminal~new(pc, me); call check "the sign on screen of the new system", t~text~pos("PRODI") > 0 & t~text~pos("Sign On") > 0, t~text; call check "our own password is not its password", t~signOn("QSECOFR", lab~door~text)~pos("CPF1120") > 0, t~text
call check "QSECOFR is in", t~signOn("QSECOFR", pw)~pos("Main Menu") > 0, t~text; call check "NETSTAT names the desk", t~command("NETSTAT *CNN")~pos("192.168.10.5     10.3.1.10:23") > 0, t~text; ignore = t~command("CRTLIB CLOUDLIB")
say "FTP: port 21 is not enough"
call yes "on PROD-I STRTCPSVR *FTP", "10.3.1.10:21."; call check "no rule for 21", pc~call(me, 21) == "no answer from 10.3.1.10:21"; call yes "ibmcloud is security-group-rule-add sg1 --protocol tcp --port 21 --remote 192.168.10.0/24", "OK sg"
f = .WireFtp~new(pc, me); call check "log on", f~log("QSECOFR", pw)~left(3) == 230; r = f~down("NLST CLOUDLIB"); call check "the list has no way: the data comes at another port", r == "DATA no answer from 10.3.1.10:61001", r
call yes "ibmcloud is security-group-rule-add sg1 --protocol tcp --port 61001-65000 --remote 192.168.10.0/24", "OK sg"; f = .WireFtp~new(pc, me); ignore = f~log("QSECOFR", pw); call check "SRC goes there", f~ask("RCMD CRTSRCPF CLOUDLIB/SRC")~left(1) == 2; r = f~up("STOR CLOUDLIB/SRC.ONE", "hello cloud"||"0D0A"x); call check "a file goes into the cloud", r~left(3) == 226, r; r = f~down("RETR CLOUDLIB/SRC.ONE"); call check "  and comes back", f~got == "hello cloud"||"0D0A"x, r f~got
say "what cuts a session, and what does not"
call yes "ibmcloud is security-group-rule-delete sg1 --protocol tcp --port 23 --remote 192.168.10.0/24", "OK"; call check "the rule is gone: who is in stays", t~command("DSPLIBL")~pos("QTEMP") > 0, t~text; call check "  and nobody new comes", pc~call(me, 23) == "no answer from 10.3.1.10:23"
r = lab~cloud~naclRule("ws1-default-nacl", 50, "deny", "in", "tcp", "0.0.0.0/0", "0-65535"); call check "a deny of the network ACL", r~left(2) == "OK", r; b = pc~tcpTick; x = f~s~send("PWD"||"0D0A"x); do 3; .turn~turn; end; call check "  cuts those who are in", f~s~recv(99) == .nil
say "the way out"
o = lab~do("on PROD-I PING '192.168.10.5' 2")~toString; call check "a PING to the desk goes", o~pos("2 of 2") > 0, o; o = lab~do("on PROD-I PING '192.168.10.99' 1")~toString; call check "  not to nobody", o~pos("ALC0088") > 0, o; o = lab~do("on PROD-I PING '203.0.113.1' 1")~toString; call check "  nor to the internet", o~pos("ALC0088") > 0, o; call yes "seen", "no-route-to-internet"
call yes 'ibmcloud pi instance create DEV-I --image AlchemyOS4 --subnets "net1"', "DEV-I 10.3.1.11 in net1"; call no 'ibmcloud pi instance create DEVI --image AlchemyOS4 --subnets "net1"', "is that of DEV-I"; o = lab~do("on PROD-I PING '10.3.1.11' 1")~toString; call check "a second instance answers", o~pos("1 of 1") > 0, o
o = lab~do("on DEV-I PING '10.3.1.10' 1")~toString; call check "  the first does not: sg1 has no rule for icmp", o~pos("ALC0088") > 0, o; call yes "ibmcloud pi instance get DEV-I", "Security group    (none)"
call yes "on PROD-I ADDCOMSNMP 'alchemy'", "added"; call yes "on PROD-I STRTCPSVR *SNMP", "10.3.1.10:161."; q = .SnmpMessage~new("GET", "alchemy", .array~of(.array~of("1.3.6.1.2.1.1.5.0", .SnmpValue~new("NULL"))), 5)~encode; r = lab~cloud~naclRule("ws1-default-nacl", 40, "allow", "in", "udp", "0.0.0.0/0", "0-65535")
call check "SNMP without a rule: silence", pc~ask(me, 161, q, .turn) == .nil; call yes "ibmcloud is security-group-rule-add sg1 --protocol udp --port 161 --remote 192.168.10.0/24", "OK sg"; r = pc~ask(me, 161, q, .turn); call check "  with one: the name of the system", r \== .nil; if r \== .nil then call check "  PRODI", .SnmpMessage~decode(r)~binds[1][2]~value == "PRODI"
say "off and on"
call yes "ibmcloud pi instance action PROD-I --operation stop", "OK stopped"; call yes "ibmcloud pi instance list", "PROD-I           SHUTOFF"; call no "on PROD-I DSPLIBL", "is stopped"; call no "ibmcloud pi instance action PROD-I --operation stop", "is stopped"; call no "ibmcloud pi instance action PROD-I --operation dance", "operation dance"
call check "nobody is there", lab~cloud~evaluate("192.168.10.5", me, "tcp", 21)~pos("not-running") > 0; call yes "ibmcloud pi instance action PROD-I --operation start", "OK running"; call yes "ibmcloud pi instance get PROD-I", "Servers           FTPD SNMPD TN5250D"; call check "a new start has a new password", lab~cloud~guests["PROD-I"]~password~text \== pw; call yes "on PROD-I DSPOBJD CLOUDLIB *LIB", "CLOUDLIB"; call yes "ibmcloud pi instance action PROD-I --operation soft-reboot", "OK soft-reboot"
say "the next day"
call yes "ibmcloud is security-group-rule-add sg1 --protocol tcp --port 23 --remote 192.168.10.0/24", "OK sg"; lab~powerDown; s~powerDown; s = .As400System~new(root); .local~s = s; lab = .As400Lab~new(s, root); .local~lab = lab
call yes "ibmcloud pi instance list", "PROD-I           ACTIVE"; pc = station("PC1", "192.168.10.5", 2); t = .WireTerminal~new(pc, me); call check "the same system, at the same address", t~signOn("QSECOFR", lab~cloud~guests["PROD-I"]~password~text)~pos("Main Menu") > 0, t t~text; call check "  with its library", t~command("DSPOBJD CLOUDLIB *LIB")~pos("CLOUDLIB") > 0, t~text
shell = lab~cloud~class~package~findRoutine("as400Shell"); call check "words as a shell parts them", shell~call('a "b  c" --x="d e" ""')~makeString("L", "|") == 'a|b  c|--x=d e|'
lab~powerDown; s~powerDown; address system "rm -rf '"root"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0
station: st = .As400Station~new(arg(1), "0200.0000.00A"arg(3), arg(2), "192.168.10.1"); r = .s~network~cable(arg(1))~connect(st, .lab~switch~port(arg(3)), "copper"); return st
yes: a = .lab~do(arg(1))~toString; call check arg(1) "->" arg(2), a~pos(arg(2)) > 0 & a~left(1) \== "%", a; return
no: a = .lab~do(arg(1))~toString; call check "refused:" arg(1) "->" arg(2), a~pos(arg(2)) > 0 & a~left(1) == "%", a; return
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
::requires "SnmpWire.cls"

/* test_ha.rex -- high availability as a client sees it: a two-node cluster of AlchemyOS4 (PowerHA: independent ASP, geographic
 * mirroring, a cluster resource group with a takeover address) and a virtual PC whose data source names the takeover address.
 * Architecture: Tom Dyer ("the alchemyos4 will run in HA mode if you give it a buddy"). Code: Claude (Fable 5.2), 2026-12-29.
 * AlchemyOS4 and its PowerHA: Claude (Opus 5.6), unchanged. The host servers are the system's own, started with STRHOSTSVR,
 * and the password is the one of that run. Nothing was compared with a real cluster, a real IBM i or a real isql.
 *   ALCHEMY4 10.0.10.10 port 1     NODEB 10.0.10.20 port 2     takeover 10.0.10.50     pc1 10.0.10.30 port 4     one VLAN
 */
if SysSearchPath("REXX_PATH", "CryptoAuth.cls") == "" | SysSearchPath("REXX_PATH", "As400System.cls") == "" then do; say "NOT RUN test_ha: oorexx_crypto_auth or oorexx_as400_platform is not in REXX_PATH. 0 checks."; exit 0; end
nl = "0a"x; t = .Tally~new; .local~t = t
root = SysTempFileName("/tmp/cage_ha_??????"); s = .As400System~new(root); .local~j = s~newJob("H", "QSECOFR")
lab = .As400Lab~new(s, root); .local~lab = lab; a = s~name
call A "CRTLINETH ETHLINE"; call A "ADDTCPIFC '10.0.10.10' ETHLINE"; call A "ADDTCPIFC '10.0.10.50' ETHLINE ALIASNAME(TAKEOVER) AUTOSTART(*NO)"
do c over .array~of("configure terminal", "vlan 10", "exit", "interface range Gi0/1-5", "switchport access vlan 10", "end"); ignore = lab~do("switch" c); end
ignore = lab~do("plug ETHLINE 1"); call A "VRYCFG ETHLINE *LIN *ON"; call A "STRTCPIFC '10.0.10.10'"
t~has("a second system", lab~do("twin NODEB 10.0.10.20 2")~toString, "is on")
call B "CHGNETA ALWADDCLU(*ANY)"; call A "CRTCLU PAY NODE((" || a "'10.0.10.10') (NODEB '10.0.10.20'))"; call A "ADDDEVDMNE PAY PAYDMN" a; call A "ADDDEVDMNE PAY PAYDMN NODEB"
call A "CRTCRG PAY PAYCRG *DEV *NONE QSECOFR RCYDMN((" || a "*PRIMARY *LAST SITE1) (NODEB *BACKUP 1 SITE2))"
call A "CRTDEVASP IASP1"; call A "VRYCFG IASP1 *DEV *ON"; call A "CRTLIB PAYLIB ASPDEV(IASP1)"
call A "RUNSQL SQL('CREATE TABLE PAYLIB/WAGES (NAME CHAR(10), AMOUNT DEC(9,2))')"; call A "RUNSQL SQL('INSERT INTO PAYLIB/WAGES VALUES(''SMITH'', 10)')"
call B "CRTDEVASP IASP1"; call A "ADDCRGDEVE PAY PAYCRG CFGOBJ((IASP1 *DEVD *ONLINE '10.0.10.50'))"; call A "CFGGEOMIR IASP1 *CREATE SSN(PAYSSN)"
call B "ADDTCPIFC '10.0.10.50' LNNODEB ALIASNAME(TAKEOVER) AUTOSTART(*NO)"; call A "STRCRG PAY PAYCRG"; call A "STRHOSTSVR *ALL"; call B "STRHOSTSVR *ALL"
/* --- the PC: one card in port 4 of the laboratory's switch, and two data sources */
hp = .VirtualLinux~new("pc1", "0200.5043.0001", "", 10); hp~setStatic("10.0.10.30", "255.255.255.0", "10.0.10.1", "")
net = .Network~new("ROOM"); net~add(lab~switch); net~add(hp); ignore = net~link(hp~port, lab~switch~port(4), .NetworkConnector~fibre)
room = .MachineRoom~new; pc = room~linux(hp, "Debian 12 with bash."); .local~pc = pc; .Os4LabTurns~join(room, lab); .IbmiOdbc~install(pc)
pc~world~file("/etc/odbc.ini", "[PAY]" || nl || "Driver = IBM i Access ODBC Driver" || nl || "System = 10.0.10.50" || nl || nl || "[NODEA]" || nl || "Driver = IBM i Access ODBC Driver" || nl || "System = 10.0.10.10" || nl, "0644")
.local~pw = lab~door~text
say "1. the application uses the takeover address"
t~is("1a read", Q("PAY", "select * from paylib.wages"), "SMITH     ,10.00 [0]")
t~is("1b write", Q("PAY", "insert into paylib.wages values('JONES', 20)"), "SQLRowCount returns 1 [0]")
t~is("1c a wrong password of the run", pc~run('echo "select 1 from paylib.wages" | isql -b PAY QSECOFR NOTIT')~err~pos("[28000]") > 0, .true)
say "2. a planned switchover to NODEB, with a session of the application open"
held = .IbmiClient~new(pc); t~is("2- a session is open", held~connect("10.0.10.50", 8471, "QSECOFR", .pw), .true)
r = held~query("select count(*) from paylib.wages"); t~is("2-- it reads", r["kind"] r["rows"][1][1], "rows 2")
call A "CHGCRGPRI PAY PAYCRG"
r = held~query("select count(*) from paylib.wages"); t~is("2--- after the switchover the open session is gone: the application has to connect again", r["kind"] held~state held~lost, "error 08S01 1")
ignore = held~close
t~has("2a the mirror has what the PC wrote", .lab~twins["NODEB"]~do("RUNSQL SQL('select count(*) from paylib.wages')")~text, " 2")
t~is("2b the address has moved: NODEB answers it, and the application reads both rows after it connects again", Q("PAY", "select * from paylib.wages"), "SMITH     ,10.00" || nl || "JONES     ,20.00 [0]")
t~is("2c   and writes at NODEB", Q("PAY", "insert into paylib.wages values('GREEN', 25)"), "SQLRowCount returns 1 [0]")
t~has("2d the old node answers and has the library no more", Q("NODEA", "select * from paylib.wages"), "CPF2110 - There is no library PAYLIB.")
t~is("2e ping of the takeover address still answers", pc~run("ping -c 1 10.0.10.50 > /dev/null && echo yes")~out, "yes" || nl)
say "3. the primary node NODEB is powered down: failover to ALCHEMY4"
t~has("3a", lab~do("twin NODEB off")~toString, "is off")
t~is("3b the same data source, nothing changed on the PC, and all three rows", Q("PAY", "select * from paylib.wages"), "SMITH     ,10.00" || nl || "JONES     ,20.00" || nl || "GREEN     ,25.00 [0]")       /* GREEN was written at NODEB: the mirror brought it back */
t~is("3c it takes writes again", Q("PAY", "insert into paylib.wages values('BROWN', 30)"), "SQLRowCount returns 1 [0]")
t~has("3d", lab~do("twin NODEB on")~toString, "is on")
say "4. NODEB is primary again and its cable is pulled: a partition, and nothing moves"
call A "STRCLUNOD PAY NODEB"; call A "CHGASPSSN PAYSSN *RESUME"; call A "CHGCRGPRI PAY PAYCRG"; call B "STRHOSTSVR *ALL"       /* after off and on, the servers of a node wait until this is typed again */
do c over .array~of("configure terminal", "interface Gi0/2", "shutdown", "end"); ignore = lab~do("switch" c); end
do 5; ignore = lab~turn(0.001); end
t~has("4a the node that is left says partition", .j~do("DSPCLUINF")~text, "NODEB      PARTITION")
t~has("4b the takeover address is silent", Q("PAY", "select * from paylib.wages"), "CWBCO1048")
t~has("4c the node that is left does not take the library by itself", Q("NODEA", "select * from paylib.wages"), "CPF2110")
do c over .array~of("configure terminal", "interface Gi0/2", "no shutdown", "end"); ignore = lab~do("switch" c); end
do 5; ignore = lab~turn(0.001); end
t~has("4d the cable is back: the cluster is whole", .j~do("DSPCLUINF")~text, "NODEB      ACTIVE")
t~is("4e and the address answers again, at NODEB, with all four rows", Q("PAY", "select count(*) from paylib.wages")~space, "4 [0]")
t~is("version", .Os4LabTurns~module_version, "0.1-dev36")
lab~powerDown; s~powerDown; address system "rm -rf '" || root || "'"
exit t~report("test_ha")
A: o = .j~do(arg(1)); if \o~ok then .t~is("ALCHEMY4:" arg(1), o~text~space, "ok"); return
B: o = .lab~twins["NODEB"]~do(arg(1)); if \o~ok then .t~is("NODEB:" arg(1), o~text~space, "ok"); return
Q: r = .pc~run('echo "' || arg(2) || '" | isql -b -d, ' || arg(1) || ' QSECOFR ' || .pw); return (r~out || r~err)~strip("T", "0a"x) "[" || r~status || "]"

::class Tally
::method init; expose n fails; n = 0; fails = 0
::method is
  expose n fails
  use strict arg id, got, want
  n = n + 1
  if got == want then return self
  fails = fails + 1; say "FAIL" id "got [" || got || "] want [" || want || "]"; return self
::method has
  expose n fails
  use strict arg id, text, part
  n = n + 1
  if text~pos(part) > 0 then return self
  fails = fails + 1; say "FAIL" id "[" || text || "] lacks [" || part || "]"; return self
::method report
  expose n fails
  use strict arg name
  if fails = 0 then do; say "PASS" name || ":" n "checks"; return 0; end
  say "FAIL" name || ":" fails "of" n; return 1

::requires "CageIbmi.cls"
::requires "CageOs4.cls"
::requires "NetworkDevices.cls"

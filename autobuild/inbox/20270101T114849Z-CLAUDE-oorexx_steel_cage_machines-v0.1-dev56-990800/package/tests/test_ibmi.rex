/* test_ibmi.rex -- step 3 of Tom Dyer's target, the DB2 half: from a virtual PC behind the virtual router, isql with the
 * driver for IBM i against the database host server of AlchemyOS4 (As400DatabaseServer, unchanged), over the switch.
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29. AlchemyOS4: Claude (Opus 5.6).
 *   pc1  Debian  VLAN 10  10.0.10.20        os4  the card of AlchemyOS4  VLAN 20  10.0.20.40 port 8471        router R1 between
 * Needs the path of oorexx_as400_platform and oorexx_crypto_auth; without them it says so and counts as not run.
 * No IBM i and no real isql were beside this test: the texts of isql and of the driver are from general knowledge.
 */
if SysSearchPath("REXX_PATH", "CryptoAuth.cls") == "" | SysSearchPath("REXX_PATH", "As400System.cls") == "" then do; say "NOT RUN test_ibmi: oorexx_crypto_auth or oorexx_as400_platform is not in REXX_PATH. 0 checks."; exit 0; end
call run filespec("location", .context~package~name)
exit result

::routine run
  use arg here
  nl = "0a"x
  shop = .TestPaths~shop
  if shop == "" then do; say "NOT RUN test_ibmi: the example library SHOP of oorexx_as400_platform was not found. 0 checks."; return 0; end
  sw = .CiscoSwitch~new
  sw~cli(.array~of("enable", "configure terminal", "hostname SW1", "vlan 10", "exit", "vlan 20", "exit", "interface range GigabitEthernet0/1 - 3", "switchport access vlan 10", "exit", "interface range GigabitEthernet0/5 - 6", "switchport access vlan 20", "exit", "end"))
  net = .Network~new("ROOM")
  hp = .VirtualLinux~new("pc1", "0200.5043.0001", "", 10); hp~setStatic("10.0.10.20", "255.255.255.0", "10.0.10.1", "")
  ha = .VirtualLinux~new("aix1", "0200.4149.0001", "", 10); ha~setStatic("10.0.10.70", "255.255.255.0", "10.0.10.1", "")
  ho = .VirtualLinux~new("os4", "0200.4F53.0001", "", 20); ho~setStatic("10.0.20.40", "255.255.255.0", "10.0.20.1", "")
  router = .Router~new("R1")
  r10 = router~addInterface("GigabitEthernet0/0", "0200.2222.0010", "10.0.10.1", "255.255.255.0", 10)
  r20 = router~addInterface("GigabitEthernet0/1", "0200.2222.0020", "10.0.20.1", "255.255.255.0", 20)
  net~add(sw); net~add(hp); net~add(ha); net~add(ho); net~add(router)
  net~link(hp~port, sw~port(1), .NetworkConnector~fibre); net~link(ha~port, sw~port(2), .NetworkConnector~fibre); net~link(r10, sw~port(3), .NetworkConnector~fibre)
  cos = net~link(ho~port, sw~port(5), .NetworkConnector~fibre); net~link(r20, sw~port(6), .NetworkConnector~fibre)
  room = .MachineRoom~new
  pc = room~linux(hp, "Debian 12 with bash."); aix = room~aix(ha, "AIX 7.3 with ksh."); card = room~linux(ho, "Debian 12 with bash.")
  root = SysTempFileName("/tmp/cage_os4_??????"); s = .As400System~new(root); j = s~newJob("H", "QSECOFR"); ignore = s~attach(j, shop, "SHOP")
  ignore = j~do("CHGCURLIB SHOP"); ignore = j~do("CALL STOCKRUN"); ignore = j~do("CRTUSRPRF ANN")
  t = .Tally~new
  /* --- 1. isql is not on a machine until it is put there */
  r = pc~run('echo "select * from shop.stock" | isql -b SHOP QSECOFR SESAME'); t~is(1, r~status, 127)
  .IbmiOdbc~install(pc)
  r = pc~run("grep -c 'IBM i Access ODBC Driver' /etc/odbcinst.ini"); t~is(2, r~out, "1" || nl)
  r = pc~run('echo "select * from shop.stock" | isql -b SHOP QSECOFR SESAME'); t~is(3, r~status, 1)
  t~is(4, r~err, "[IM002][unixODBC][Driver Manager]Data source name not found and no default driver specified" || nl || "[ISQL]ERROR: Could not SQLConnect" || nl)
  pc~world~file("/etc/odbc.ini", "[SHOP]" || nl || "Description = the shop on AlchemyOS4" || nl || "Driver = IBM i Access ODBC Driver" || nl || "System = 10.0.20.40" || nl || nl || "[OTHER]" || nl || "Driver = PostgreSQL" || nl, "0644")
  /* --- 2. no server yet: the port is closed */
  r = pc~run('echo "select * from shop.stock" | isql -b SHOP QSECOFR SESAME'); t~is(5, r~status, 1); t~has(6, r~err, "[08001][unixODBC][IBM][System i Access ODBC Driver]Communication link failure. comm rc=8001 - CWBCO1049")
  front = .Os4DatabaseFront~new(card, s, "SESAME")
  /* --- 3. through the router: read the table that a CL program of the system filled */
  jobs = s~jobs~items
  r = pc~run('echo "select * from shop.stock" | isql -b SHOP QSECOFR SESAME'); t~is(7, r~status, 0)
  t~is(8, r~out, "+----------+---------+--------+----------+" || nl || "| WAREHOUSE| ITEM    | ONHAND | PRICE    |" || nl || "+----------+---------+--------+----------+" || nl || -
    "| GLA      | WIDGET  | 40     | 12.50    |" || nl || "| EDI      | BOLT    | 1200   | 0.35     |" || nl || "| GLA      | GASKET  | 25     | 4.99     |" || nl || "| EDI      | WASHER  | 9000   | 0.02     |" || nl || -
    "+----------+---------+--------+----------+" || nl || "SQLRowCount returns -1" || nl || "4 rows fetched" || nl)
  t~is(9, s~jobs~items, jobs)                       /* the job of the connection went with the connection */
  r = pc~run('echo "select item, onhand from shop.stock where warehouse = ''EDI'' order by item" | isql -b -d, -c SHOP QSECOFR SESAME'); t~is(10, r~out, "ITEM,ONHAND" || nl || "BOLT    ,1200" || nl || "WASHER  ,9000" || nl)
  /* --- 4. change a row from the PC; the system sees it */
  r = pc~run('echo "update shop.stock set onhand = 39 where item = ''WIDGET''" | isql -b SHOP QSECOFR SESAME'); t~is(11, r~out, "SQLRowCount returns 1" || nl); t~is(12, r~status, 0)
  o = j~do("RUNSQL SQL('select onhand from shop.stock where item = ''WIDGET''')"); t~has(13, o~text, "39")
  r = pc~run('printf "update shop.stock set onhand = 40 where item = ''WIDGET''\nselect onhand from shop.stock where item = ''WIDGET''\n" | isql -b -d, SHOP QSECOFR SESAME'); t~is(14, r~out, "SQLRowCount returns 1" || nl || "40" || nl)
  r = pc~run('n=$(echo "select count(*) from shop.stock" | isql -b -d, SHOP QSECOFR SESAME); echo "rows: $n"'); t~is(15, r~out, "rows: 4" || nl)
  /* --- 5. what the system refuses */
  r = pc~run('echo "select * from shop.nosuch" | isql -b SHOP QSECOFR SESAME'); t~is(16, r~status, 1)
  t~is(17, r~err, "[42704][unixODBC][IBM][System i Access ODBC Driver][DB2 for i5/OS]CPF9801 - There is no NOSUCH type *FILE in SHOP." || nl || "[ISQL]ERROR: Could not SQLExecute" || nl)
  r = pc~run('echo "select * from shop.stock" | isql -b SHOP QSECOFR WRONG'); t~is(18, r~status, 1); t~has(19, r~err, "[28000]"); t~has(20, r~err, "CWBSY0002 - Password for user QSECOFR")
  r = pc~run('echo "select * from shop.stock" | isql -b SHOP NOBODY SESAME'); t~has(21, r~err, "[28000]")
  ignore = j~do("CHGUSRPRF ANN STATUS(*DISABLED)")
  r = pc~run('echo "select * from shop.stock" | isql -b SHOP ANN SESAME'); t~has(22, r~err, "[28000]")
  /* --- 6. the client's own refusals */
  r = pc~run('echo "select 1" | isql -b OTHER a b'); t~is(23, r~status, 126)
  r = pc~run('isql SHOP QSECOFR SESAME'); t~is(24, r~status, 126); t~has(25, r~err, "isql: not modelled here")
  r = aix~run('echo "select 1" | isql -b SHOP a b'); t~is(26, r~status, 127)
  /* --- 6b. the port mapper (449) is asked first, as IBM's driver does; a data source with Port goes straight there */
  pc~world~file("/etc/odbc.ini", pc~world~node("/etc/odbc.ini")["data"] || nl || "[DIRECT]" || nl || "Driver = IBM i Access ODBC Driver" || nl || "System = 10.0.20.40" || nl || "Port = 8471" || nl || nl || "[WRONGPORT]" || nl || "Driver = IBM i Access ODBC Driver" || nl || "System = 10.0.20.40" || nl || "Port = 9999" || nl, "0644")
  r = pc~run('echo "select count(*) from shop.stock" | isql -b -d, DIRECT QSECOFR SESAME'); t~is("6b1 a port of its own", r~out, "4" || nl)
  r = pc~run('echo "select count(*) from shop.stock" | isql -b -d, WRONGPORT QSECOFR SESAME'); t~has("6b2 a port where nothing listens", r~err, "CWBCO1049")
  ignore = router~addAcl("GigabitEthernet0/0", "in", "deny", "tcp", "any", "10.0.20.40", 449); ignore = router~addAcl("GigabitEthernet0/0", "in", "permit", "ip", "any", "any", "")
  r = pc~run('echo "select count(*) from shop.stock" | isql -b -d, SHOP QSECOFR SESAME'); t~has("6b3 a firewall that lets 8471 through and not 449: the usual data source fails", r~err, "CWBCO1048")
  r = pc~run('echo "select count(*) from shop.stock" | isql -b -d, DIRECT QSECOFR SESAME'); t~is("6b4   and the one with its port works", r~out, "4" || nl)
  router~acls~empty
  /* --- 7. break it: an access list, a cut cable, the server stopped */
  ignore = router~addAcl("GigabitEthernet0/0", "in", "deny", "tcp", "any", "10.0.20.40", 8471); ignore = router~addAcl("GigabitEthernet0/0", "in", "permit", "ip", "any", "any", "")
  r = pc~run('echo "select * from shop.stock" | isql -b SHOP QSECOFR SESAME'); t~has(27, r~err, "CWBCO1048")
  r = pc~run("ping -c 1 10.0.20.40 > /dev/null && echo ping still answers"); t~is(28, r~out, "ping still answers" || nl)
  router~acls~empty
  ignore = cos~injectFault("link-down", "")
  r = pc~run('echo "select * from shop.stock" | isql -b SHOP QSECOFR SESAME'); t~has(29, r~err, "CWBCO1048")
  ignore = cos~clearFault("")
  r = pc~run('echo "select count(*) from shop.stock" | isql -b -d, SHOP QSECOFR SESAME'); t~is(30, r~out, "4" || nl)
  front~stop
  r = pc~run('echo "select * from shop.stock" | isql -b SHOP QSECOFR SESAME'); t~has(31, r~err, "CWBCO1049")
  do c over .array~of(.IbmiOdbc, .IbmiClient, .Os4DatabaseFront, .Os4MapperFront); t~is("version of" c~id, c~module_version, "0.1-dev56"); end
  s~powerDown; address system "rm -rf '" || root || "'"
  return t~report("test_ibmi")

::class TestPaths
::method shop class
  do d over value("REXX_PATH", , "ENVIRONMENT")~makeArray(":")
    if d~pos("oorexx_as400_platform") = 0 then iterate
    p = d || "/../examples/SHOP"
    if SysIsFileDirectory(p) then return p
  end
  return ""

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

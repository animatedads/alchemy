/* test_mysql.rex -- step 3 of Tom Dyer's target, the MySQL half: from a virtual PC behind the virtual router,
 * the mysql command against NoSQLServer's own MySQL front (msqlshim's MySQLWireServer v0.22, unchanged) on another machine.
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29.
 *   pc1  Debian   VLAN 10  10.0.10.20        db1  Debian + the front   VLAN 20  10.0.20.30 port 3306
 *   mac1 macOS    VLAN 10  10.0.10.60        aix1 AIX                  VLAN 10  10.0.10.70        router R1 between
 * No real mysql client was beside this test: the texts of its errors are from general knowledge.
 */
nl = "0a"x; tab = "09"x
sw = .CiscoSwitch~new
sw~cli(.array~of("enable", "configure terminal", "hostname SW1", "vlan 10", "exit", "vlan 20", "exit", -
  "interface range GigabitEthernet0/1 - 4", "switchport access vlan 10", "exit", "interface range GigabitEthernet0/5 - 6", "switchport access vlan 20", "exit", "interface GigabitEthernet0/7", "switchport access vlan 10", "exit", "end"))
net = .Network~new("ROOM")
hp = .VirtualLinux~new("pc1", "0200.5043.0001", "", 10); hp~setStatic("10.0.10.20", "255.255.255.0", "10.0.10.1", "")
hm = .VirtualLinux~new("mac1", "0200.4D41.0001", "", 10); hm~setStatic("10.0.10.60", "255.255.255.0", "10.0.10.1", "")
ha = .VirtualLinux~new("aix1", "0200.4149.0001", "", 10); ha~setStatic("10.0.10.70", "255.255.255.0", "10.0.10.1", "")
hd = .VirtualLinux~new("db1", "0200.4442.0001", "", 20); hd~setStatic("10.0.20.30", "255.255.255.0", "10.0.20.1", "")
router = .Router~new("R1")
r10 = router~addInterface("GigabitEthernet0/0", "0200.2222.0010", "10.0.10.1", "255.255.255.0", 10)
r20 = router~addInterface("GigabitEthernet0/1", "0200.2222.0020", "10.0.20.1", "255.255.255.0", 20)
net~add(sw); net~add(hp); net~add(hm); net~add(ha); net~add(hd); net~add(router)
net~link(hp~port, sw~port(1), .NetworkConnector~fibre); net~link(hm~port, sw~port(2), .NetworkConnector~fibre); net~link(ha~port, sw~port(3), .NetworkConnector~fibre)
net~link(r10, sw~port(4), .NetworkConnector~fibre); cdb = net~link(hd~port, sw~port(5), .NetworkConnector~fibre); net~link(r20, sw~port(6), .NetworkConnector~fibre)
room = .MachineRoom~new
pc = room~linux(hp, "Debian 12 with bash."); mac = room~mac(hm, "macOS 15 with zsh."); aix = room~aix(ha, "AIX 7.3 with ksh."); db = room~linux(hd, "Debian 12 with bash.")
folder = SysTempFileName("/tmp/cage_mysql_????"); call SysMkDir folder
t = .Tally~new
/* --- 1. no front yet: the port is closed */
r = pc~run('mysql -h 10.0.20.30 -e "show tables"'); t~is(1, r~status, 1); t~is(2, r~err, "ERROR 2003 (HY000): Can't connect to MySQL server on '10.0.20.30:3306' (111)" || nl)
front = .MySqlFront~new(db, folder)
r = pc~run("ss -tln 2>/dev/null | grep -c 3306; true"); r2 = db~run("ss -tln | grep -c 3306"); t~is(3, r2~out, "1" || nl)
/* --- 2. through the router: make a table, fill it, read it */
r = pc~run('mysql -h 10.0.20.30 -u clerk -e "create table parts (id integer, name varchar(20)); insert into parts values (1, ''bolt''); insert into parts values (2, ''nut'')"')
t~is(4, r~status, 0); t~is(5, r~out || r~err, "")
r = pc~run('mysql -h 10.0.20.30 -e "select * from parts order by id"'); t~is(6, r~out, "id" || tab || "name" || nl || "1" || tab || "bolt" || nl || "2" || tab || "nut" || nl)
r = pc~run('mysql -h 10.0.20.30 -t -e "select * from parts order by id"')
t~is(7, r~out, "+----+------+" || nl || "| id | name |" || nl || "+----+------+" || nl || "|  1 | bolt |" || nl || "|  2 | nut  |" || nl || "+----+------+" || nl)
r = pc~run('mysql -h 10.0.20.30 -N -e "select name from parts where id = 2"'); t~is(8, r~out, "nut" || nl)
r = pc~run('n=$(mysql -h 10.0.20.30 -N -e "select count(*) from parts"); echo "there are $n parts"'); t~is(9, r~out, "there are 2 parts" || nl)
r = pc~run('mysql --host=10.0.20.30 --execute="select version()" | tail -1'); t~is(10, r~out, "5.7.44-NoSQLServer-ooRexx" || nl)
/* --- 3. what the server refuses comes back as mysql prints it */
r = pc~run('mysql -h 10.0.20.30 -e "select * from nosuch"'); t~is(11, r~status, 1); t~is(12, r~err, "ERROR 1146 (42S02) at line 1: Table 'nosqlserver.nosuch' doesn't exist" || nl)
r = pc~run('mysql -h 10.0.20.30 -e "select name from parts where id = 1; select * from nosuch; select name from parts"'); t~is(13, r~out, "name" || nl || "bolt" || nl); t~is(14, r~status, 1)
/* --- 4. the client's own errors */
r = pc~run('mysql -h nosuchhost -e "select 1"'); t~is(15, r~err, "ERROR 2005 (HY000): Unknown MySQL server host 'nosuchhost' (-2)" || nl)
r = pc~run('mysql -h 10.0.20.30 -P 3307 -e "show tables"'); t~has(16, r~err, "'10.0.20.30:3307' (111)")
r = pc~run('mysql -h 10.0.20.99 -e "show tables"'); t~has(17, r~err, "(110)")
r = pc~run("mysql -h 10.0.20.30"); t~is(18, r~status, 126); t~has(19, r~err, "mysql: not modelled here; nothing was done")
r = pc~run('mysql -h 10.0.20.30 --ssl-mode=REQUIRED -e "show tables"'); t~is(20, r~status, 126)
/* --- 5. the Mac has the client too; AIX has none */
r = mac~run('mysql -h 10.0.20.30 -N -e "select name from parts where id = 1"'); t~is(21, r~out, "bolt" || nl)
r = aix~run('mysql -h 10.0.20.30 -e "show tables"'); t~is(22, r~status, 127); t~is(23, r~err, "ksh: mysql:  not found." || nl)
/* --- 6. break it: an access list on the router, then a cut cable */
ignore = router~addAcl("GigabitEthernet0/0", "in", "deny", "tcp", "any", "10.0.20.30", 3306); ignore = router~addAcl("GigabitEthernet0/0", "in", "permit", "ip", "any", "any", "")
r = pc~run('mysql -h 10.0.20.30 -e "show tables"'); t~is(24, r~status, 1); t~has(25, r~err, "ERROR 2003 (HY000)")
r = pc~run("ping -c 1 10.0.20.30 > /dev/null && echo ping still answers"); t~is(26, r~out, "ping still answers" || nl)
router~acls~empty
r = pc~run('mysql -h 10.0.20.30 -N -e "select count(*) from parts"'); t~is(27, r~out, "2" || nl)
ignore = cdb~injectFault("link-down", "")
r = pc~run('mysql -h 10.0.20.30 -e "show tables"'); t~has(28, r~err, "(110)")
ignore = cdb~clearFault("")
/* --- 6b. transactions (msqlshim v0.22), and a cable cut in the middle of one */
r = pc~run('mysql -h 10.0.20.30 -N -e "select 1; create table acct (id integer, amount integer); insert into acct values (1, 100); select amount from acct"'); t~is("6b1", r~out, "1" || nl || "100" || nl)
r = pc~run('mysql -h 10.0.20.30 -N -e "start transaction; update acct set amount = 50 where id = 1; select amount from acct; rollback; select amount from acct"'); t~is("6b2 rollback", r~out, "50" || nl || "100" || nl)
r = pc~run('mysql -h 10.0.20.30 -N -e "start transaction; update acct set amount = 60 where id = 1; commit; select amount from acct"'); t~is("6b3 commit", r~out, "60" || nl)
held = .MySqlClient~new(pc); t~is("6b4 a session of an application", held~connect("10.0.20.30", 3306, "clerk", ""), .true)
ignore = held~query("start transaction"); ignore = held~query("update acct set amount = 1 where id = 1"); q = held~query("select amount from acct"); t~is("6b5 it sees its own change", q["rows"][1][1], "1")
r = pc~run('mysql -h 10.0.20.30 -N -e "select amount from acct"'); t~is("6b6 nobody else does", r~out, "60" || nl)
ignore = cdb~injectFault("link-down", "")
q = held~query("commit"); t~is("6b7 COMMIT over a cut cable is lost", q["kind"] held~error, "error ERROR 2013 (HY000): Lost connection to MySQL server during query")
ignore = cdb~clearFault("")
r = pc~run('mysql -h 10.0.20.30 -N -e "select amount from acct"'); t~is("6b8 the change was never made", r~out, "60" || nl)
/* the server never heard that the session ended: it sleeps there and holds its lock */
r = pc~run('mysql -h 10.0.20.30 -N -e "show processlist" | grep -c clerk'); t~is("6b9 the dead session is still listed", r~out, "1" || nl)
r = pc~run('mysql -h 10.0.20.30 -N -e "set innodb_lock_wait_timeout = 1; update acct set amount = 2 where id = 1"'); t~is("6b10 another writer waits and gives up", r~err, "ERROR 1205 (HY000) at line 1: Lock wait timeout exceeded; try restarting transaction" || nl)
r = pc~run('id=$(mysql -h 10.0.20.30 -N -e "show processlist" | grep clerk | cut -f1); mysql -h 10.0.20.30 -e "kill $id"'); t~is("6b11 an administrator kills it", (r~out || r~err) r~status, " 0")
/* with msqlshim v0.22-dev3 the killed session is still in the list, as Sleep; its lock is free. Told to lane mysql-front; not checked here */
r = pc~run('mysql -h 10.0.20.30 -N -e "set innodb_lock_wait_timeout = 1; update acct set amount = 2 where id = 1; select amount from acct"'); t~is("6b12 and the writer gets through", r~out || r~err, "2" || nl)
/* --- 6c. a Windows machine: mysql.exe is there once it is put there */
hw = .VirtualWindowsServer~new("win1", "0200.5749.0001", "", 10); hw~setStatic("10.0.10.80", "255.255.255.0", "10.0.10.1", "")
net~add(hw); net~link(hw~port, sw~port(7), .NetworkConnector~fibre)
win = room~windows(hw, "Windows 11 with PowerShell 7.4.")
r = win~run('mysql -h 10.0.20.30 -N -e "select amount from acct"'); t~is("6c1 not installed", r~status \= 0, .true)
.MySqlForWindows~install(win)
r = win~run('mysql -h 10.0.20.30 -N -e "select amount from acct"'); t~is("6c2 a query from PowerShell", r~out, "2" || nl)
r = win~run('$n = mysql -h 10.0.20.30 -N -e "select count(*) from parts"; "there are $n parts"'); t~is("6c3 its output in a variable", r~out, "there are 2 parts" || nl)
r = win~run('mysql -h 10.0.20.30 -e "select * from nosuch"; $LASTEXITCODE'); t~has("6c4 an error of the server", r~out, "ERROR 1146 (42S02)"); t~has("6c5 and its exit code", r~out, nl || "1" || nl)
r = win~run('mysql -h 10.0.20.99 -e "select 1"'); t~has("6c6 nobody there", r~out || r~err, "ERROR 2003 (HY000)")
r = win~run('mysql -h 10.0.20.30'); t~has("6c7 without -e: not modelled", r~out || r~err, "not modelled")
/* --- 7. the front stopped; a new front on the same folder has the data */
front~stop
r = pc~run('mysql -h 10.0.20.30 -e "show tables"'); t~has(29, r~err, "(111)")
front = .MySqlFront~new(db, folder)
r = pc~run('mysql -h 10.0.20.30 -N -e "select name from parts order by id"'); t~is(30, r~out, "bolt" || nl || "nut" || nl)
front~stop
/* --- 8. a machine without a card is as before */
w = .ShellWorld~fromContext("Debian 12 with bash."); r = .ShellExec~new(w)~run("mysql -h 10.0.20.30 -e 'show tables'"); t~is(31, r~status, 127)
do c over .array~of(.CageSocket, .ByteBox, .MySqlClient, .MySqlFront, .MySqlCommand, .MySqlForWindows); t~is("version of" c~id, c~module_version, "0.1-dev45"); end
exit t~report("test_mysql")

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

::requires "CageMySql.cls"
::requires "NetworkDevices.cls"

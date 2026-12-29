/* CageRinger.cls - Ringer, the MySQL front of NoSQLServer, as a machine of a Steel Cage.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * Used unchanged: the Linux machine and MySqlFront by Claude (Fable 5.2), msqlshim (Ringer), NoSQLServer.
 *   uses   CageRinger.cls
 *   ringer DB 10.0.20.30 vlan 20 port 3 [words of a Linux machine]
 * It is a Linux machine with a shell, and on its port 3306 a database that passes as MySQL. */
.SteelCage~kind("ringer", .CageRinger)
::requires "CageMachines.cls"
::requires "CageMySql.cls"
::options digits 20

::class CageRinger public subclass CageLinuxPC
::attribute front get
::method init
  expose folder clock front ip
  use strict arg cage, name, mac, ip, vlan, words
  self~init:super(cage, name, mac, ip, vlan, words)
  folder = cage~root(name)"-ringer"; clock = .CageClock~new
  /* a cage that is built again starts with an empty disk */
  call SysMkDir cage~root("")~left(cage~root("")~lastPos("/") - 1)
  .DatabaseFileSystem~removeTree(folder); call SysMkDir folder
  self~begin
::method begin private
  expose folder clock front
  front = .MySqlFront~new(self~machine, folder"/home"); front~server~clock = clock
::method kind; return "linux"
::method about; return "Ringer: a database that passes as MySQL, port 3306"
::method address; expose ip; return ip

/* off: every line breaks, and work that was not committed is gone. on: the same disk */
::method power
  expose front
  use strict arg on
  if on then do; self~begin; return; end
  old = front~server; front~stop
  do 300 while old~sessionRegistry~count > 0; call SysSleep 0.01; end

/* the shell of the machine, and three words of its own */
::method do
  expose front
  use strict arg line
  if line~word(1)~lower \== "ringer" then return self~do:super(line)
  what = line~word(2)~lower
  select
    when what == "status" then return "Ringer" front~server~compatibilitySnapshot["msqlshim_version"] "on port" front~port", databases:" front~server~house~made~toString("L", " ")", connected now:" front~server~sessionRegistry~count
    when what == "dump" then return self~dump
    when what == "sql" then return self~sql(line~subword(3))
    otherwise return "ringer status | ringer dump | ringer sql DATABASE STATEMENT"
  end
/* at the machine itself, without the network */
::method sql private
  expose front
  use strict arg text
  signal on syntax name no
  s = .MySQLSession~new(front~server~house, front~server, 0)
  parse var text db rest; if db \== "-" then s~useDatabase(db)
  a = s~run(rest)
  if a == .nil then return "% not at the machine itself: ask over the network"
  if a~kind == "OK" then return "Query OK," a~affected "row"copies("s", a~affected \= 1) "affected"
  return self~lines(a~rows)
no:
  f = .MySQLFault~of(condition("O")); if f == .nil then raise propagate
  return "ERROR" f~code "("f~state"):" f~text
::method lines private
  use strict arg r
  tab = "09"x; out = .array~of(r~columns~toString("L", tab))
  do x over r~rows
    l = ""; do c over r~columns; v = x~valueAt(c); if v == .nil then v = "NULL"; else v = .MySQLText~unpack(v~string); l = l || tab || v; end
    out~append(l~substr(2))
  end
  return out~toString("L", "0a"x)
/* every table of every database: the same state gives the same text */
::method dump private
  expose front
  h = front~server~house; out = .array~new; names = h~made; names~append(h~HOME)
  do db over names
    e = h~engine(db); if db == h~HOME, names~items > 1 then e = h~engine(h~HOME)
    tables = e~readCatalog["tables"]; if tables == .nil then iterate
    do n over tables~sort
      out~append("-- "db"."n); rows = .array~new; cols = e~table(n)~definition~columnNames
      do r over e~table(n)~readRows
        l = ""; do c over cols; v = r[c]; if v == .nil then v = "NULL"; l = l || "09"x || v; end
        rows~append(l~substr(2))
      end
      do l over rows~sort; out~append(l); end
    end
  end
  return out~toString("L", "0a"x)
::method holds
  return self~holds:super || "0a"x || self~dump

/* the clock of a sealed network: each look at it is one second later. A rematch sees the same times again. */
::class CageClock public
::method init; expose n; n = 0
::method now
  expose n
  n += 1; s = 9 * 3600 + n; d = 1 + s % 86400; s = s // 86400
  return "2026-01-"right(d, 2, 0) right(s % 3600, 2, 0)":"right(s // 3600 % 60, 2, 0)":"right(s // 60, 2, 0)

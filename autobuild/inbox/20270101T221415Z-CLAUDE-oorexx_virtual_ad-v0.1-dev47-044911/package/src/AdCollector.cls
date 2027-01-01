/* AdCollector.cls - one table for the security logs of all controllers of a
   domain. A machine of the domain fetches them over the network and writes
   them into Ringer, the MySQL front of NoSQLServer.
   Architecture: Tom Dyer, and the thought that this needs Ringer. Code: Claude
   (Opus 5.6), 30 Dec 2026. Used unchanged: Ringer and its cage machine
   (ChatGPT, Claude (Opus 5.6)), the MySQL client (Claude (Fable 5.2)).
     uses       AdCollector.cls
     collector  LOG1 10.0.10.9 vlan 10 port 6 shop.example ringer 10.0.10.30 sources HQPC,BRPC
   sources: machines that are no controllers, for 4624 and 4625. They may be left out.
   The database machine stands above it in the model, or is started later.
   What is typed: status | collect | sql STATEMENT |
   subscribe NAME | unsubscribe NAME | whatever a machine of the
   domain knows */
.SteelCage~kind("collector", .CageCollector)
::requires "VirtualAd.cls"
::requires "AdEvents.cls"
::requires "CageSql.cls"
::requires "CageMachines.cls"
::options digits 20

/* The machines of Fable's own kinds, the database among them, stand in a room
   of their own. Whoever waits here for a packet lets them work too */
::class CageNextRoom public
::constant module_version "0.1-dev47"
::constant module_lastChanged "2026-12-30"
::method init; expose cage; use strict arg cage
::method pump
  expose cage
  room = .CageLinuxPC~rooms[cage~identityHash cage~root("")]; if room \== .nil then room~pump

::class CageCollector public subclass CageAdPc
::constant module_version "0.1-dev47"
::constant module_lastChanged "2027-01-01"
::constant EVERY 900
/* sign-ons, failures, lockouts, and changes to accounts, groups and rules.
   Not 4769: a ticket for each service is much, and says little */
::constant WANTED "1102 4624 4625 4634 4647 4672 4720 4722 4723 4724 4725 4726 4727 4728 4729 4730 4731 4732 4733 4734 4735 4737 4738 4739 4740 4741 4742 4743 4744 4745 4746 4747 4748 4749 4750 4751 4752 4753 4754 4755 4756 4757 4758 4759 4760 4761 4762 4763 4764 4767 4768 4771 4776 4781 5138"
::method init
  expose ringer last told ran sources
  use strict arg cage, name, mac, ip, vlan, words
  at = words~lower~wordPos("ringer"); if at = 0 | words~words = at then raise syntax 93.900 array("virtual AD:" name "needs the address of the database: ringer 10.0.10.30")
  ringer = words~word(at + 1); words = words~delWord(at, 2); sources = .array~new
  at = words~lower~wordPos("sources"); if at > 0 then do; do n over words~word(at + 1)~upper~makeArray(","); sources~append(n); end; words = words~delWord(at, 2); end
  if words~words = 1 | words~caselessPos("Windows") = 0 then words = words "Windows Server 2022 with Windows PowerShell 5.1."
  self~init:super(cage, name, mac, ip, vlan, words)
  last = -900; told = .directory~new; ran = "never"
  t = .CageAd~of(cage); t["collectors"]~append(self)
  t["room"]~addService(.CageNextRoom~new(cage))
  /* its own account may read the logs: that is all it needs */
  d = t["labs"][self~domain]~first~domain; d~link(d~idBySam("Event Log Readers"), d~idBySam(name"$"), "1")
::method about; return "collector of the security logs, into Ringer"
/* time went by */
::method tick
  expose last
  if self~client~time - last < self~EVERY then return
  self~collect
::method do
  use strict arg line
  verb = line~word(1)~lower; if self~off then return self~do:super(line)
  select
    when verb = "collect", line~words = 1 then do; self~collect; return self~status; end
    when verb = "status", line~words = 1 then return self~status
    when wordpos(verb, "subscribe unsubscribe") > 0, line~words = 2 then return self~subscribe(verb = "subscribe", line~word(2)~upper)
    when verb = "sql", line~words > 1 then return self~sql(line~subWord(2))
    otherwise return self~do:super(line)
  end
::method subscribe private
  expose sources told
  use strict arg on, name
  at = sources~index(name); if on, at \== .nil then return name "is a source already"
  if on then do; sources~append(name); return name "is a source from now on. Its group Event Log Readers needs" self~nic~name"$, and its service WinRM has to run"; end
  if at == .nil then return name "is no source"
  sources~delete(at); told~remove(name); return name "is no source any more. What was collected stays"
::method power
  expose off last
  use strict arg on
  off = \on; self~power:super(on)
::method off private; expose off; if \var("off") then off = .false; return off
::method status private
  expose told ran ringer
  out = .array~of("collector" self~nic~name "into Ringer at" ringer", last run:" ran)
  do n over told~allIndexes~sort; out~append(n":" told[n]); end
  return out~makeString("L", "0a"x)
/* one text for the database: quotes and backslashes are text */
::method q private; return "'" || arg(1)~changestr("\", "\\")~changestr("'", "\'") || "'"
/* the database, open, with its tables; or .nil */
::method open private
  expose ringer told
  told~remove("Ringer"); db = .MySqlClient~new(self~machine)
  if \db~connect(ringer, 3306, "collector", "") then do; told["Ringer"] = db~error; return .nil; end
  do s over .array~of("CREATE DATABASE IF NOT EXISTS audit", "USE audit", -
    "CREATE TABLE IF NOT EXISTS events (dc VARCHAR(20) NOT NULL, n INT NOT NULL, time DATETIME NOT NULL, id INT NOT NULL, ok INT NOT NULL, account VARCHAR(120) NOT NULL, actor VARCHAR(120) NOT NULL, pc VARCHAR(60) NOT NULL, address VARCHAR(60) NOT NULL, detail VARCHAR(250) NOT NULL, PRIMARY KEY (dc, n))", -
    "CREATE TABLE IF NOT EXISTS bookmarks (dc VARCHAR(20) NOT NULL PRIMARY KEY, n INT NOT NULL)", -
    "CREATE TABLE IF NOT EXISTS gaps (dc VARCHAR(20) NOT NULL, first INT NOT NULL, last INT NOT NULL, time DATETIME NOT NULL, PRIMARY KEY (dc, first))")
    if db~query(s)["kind"] == "error" then do; told["Ringer"] = db~error; db~close; return .nil; end
  end
  return db
/* From every controller what is new. The events and the bookmark go into the
   database together or not at all: so nothing is lost and nothing is there
   twice, whatever breaks, and whenever */
::method collect
  expose last told ran sources
  c = self~client; last = c~time; ran = .AdClock~iso(last)
  if self~off then return
  db = self~open; if db == .nil then return
  parse value c~machineTicket with yes ticket; if yes <> "OK" then ticket = ""
  names = .array~new; do r over c~discover; names~append(r~word(1)~upper); end
  a = c~askRpc("READONES"); if a \== .nil then do; a~delete(a~items); do r over a; if \names~hasItem(r~word(1)) then names~append(r~word(1)); end; end
  do n over told~allIndexes; if n <> "Ringer", \names~hasItem(n), \sources~hasItem(n) then names~append(n); end      /* one that is silent now is still one of them */
  do dc over names~sort; told[dc] = self~from(db, dc, ticket); if told~hasIndex("Ringer") then leave; end
  if \told~hasIndex("Ringer") then do n over sources; told[n] = self~from(db, n, ""); if told~hasIndex("Ringer") then leave; end
  db~close
/* the next records of one log: of a controller by RPC, of another machine at the port of WinRM */
::method next private
  expose sources
  use strict arg dc, ticket, mark
  c = self~client; if \sources~hasItem(dc) then return c~askRpc("EVENTS" c2x(ticket) mark 40 self~WANTED, dc)
  parse value c~machineServiceFor(dc) with yes card; if yes <> "OK" then return .array~of("END NO" card)
  s = c~reach(5985, dc); if s == .nil then return .nil
  a = s~ask("EVENTS" card mark 40 self~WANTED); s~close; return a
::method from private
  expose told sources
  use strict arg db, dc, ticket
  c = self~client; total = 0; lost = 0
  r = db~query("SELECT n FROM bookmarks WHERE dc =" self~q(dc)); if r["kind"] == "error" then do; told["Ringer"] = db~error; return "not asked: the database broke off"; end
  mark = 0; known = r["rows"]~items > 0; if known then mark = r["rows"][1][1]
  do forever
    a = self~next(dc, ticket, mark)
    if a == .nil then do
      if sources~hasItem(dc) then return self~sum(total, lost) "WinRM does not answer there."
      return self~sum(total, lost) "The RPC server is unavailable."
    end
    parse value a[a~items] with . yes first to end; a~delete(a~items)
    if yes <> "OK" then return self~sum(total, lost) "Access is denied."
    if end < mark then return self~sum(total, lost) "Its log is older than what was collected: it was put back to an old copy."
    if to = mark then return self~sum(total, lost) "up to record" mark
    todo = .array~of("BEGIN")
    /* the oldest that is there is not the next one: some went before we came */
    if known, first > mark + 1 then do; todo~append("INSERT INTO gaps (dc, first, last, time) VALUES ("self~q(dc)"," mark + 1"," first - 1"," self~q(.AdClock~iso(c~time))")"); lost = lost + first - mark - 1; end
    if a~items > 0 then do
      v = ""
      do row over a
        parse var row . n when id ok hexes; f = .array~new; do h over hexes~strip~makeArray("."); f~append(x2c(h)); end
        g = .AdEvents~gist(id, f)
        v = v", ("self~q(dc)"," n"," self~q(.AdClock~iso(when))"," id"," ok"," self~q(g["account"]~left(min(120, g["account"]~length)))"," self~q(g["actor"])"," self~q(g["pc"])"," self~q(g["address"]~changestr("::ffff:", ""))"," self~q(g["detail"]~left(min(250, g["detail"]~length)))")"
      end
      todo~append("INSERT INTO events (dc, n, time, id, ok, account, actor, pc, address, detail) VALUES" v~substr(3))
    end
    if known then todo~append("UPDATE bookmarks SET n =" to "WHERE dc =" self~q(dc)); else todo~append("INSERT INTO bookmarks (dc, n) VALUES ("self~q(dc)"," to")")
    todo~append("COMMIT")
    do s over todo
      if db~query(s)["kind"] == "error" then do; told["Ringer"] = db~error; return self~sum(total, lost) "the database broke off; it goes on from record" mark; end
    end
    total = total + a~items; mark = to; known = .true
  end
::method sum private
  use strict arg total, lost
  t = total "new events;"; if lost > 0 then t = t lost "records were gone before they were fetched;"
  return t
/* a question to the table, from here and over the network */
::method sql private
  expose ringer told
  use strict arg text
  db = .MySqlClient~new(self~machine); if \db~connect(ringer, 3306, "collector", "audit") then return db~error
  r = db~query(text~strip("T", ";")); db~close
  if r["kind"] == "error" then return db~error
  if r["kind"] == "ok" then return "Query OK," r["affected"] "rows affected"
  tab = "09"x; out = .array~of(r["names"]~makeString("L", tab))
  do row over r["rows"]; l = ""; do v over row; if v == .nil then v = "NULL"; l = l || tab || v; end; out~append(l~substr(2)); end
  return out~makeString("L", "0a"x)
::method holds
  expose told ran
  t = "collected:" ran; do n over told~allIndexes~sort; t = t || "0a"x || n":" told[n]; end
  return self~holds:super || "0a"x || t

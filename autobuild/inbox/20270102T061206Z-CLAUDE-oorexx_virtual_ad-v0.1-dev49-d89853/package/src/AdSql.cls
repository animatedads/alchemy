/* AdSql.cls - a SQL Server in a domain: people sign on with their Windows
   account, and their groups decide what they may read and write.
   Architecture: Tom Dyer ("an ms SQL server lookalike mode for .net apps ...
   for both .clr and emulated windows"). Code: Claude (Opus 5.6), 31 Dec 2026.
   Used unchanged: Ganger (mssqlshim), its T-SQL, its TDS server and client (Claude
   (Fable 5.2)), and NoSQLServer below it (ChatGPT, Muse, Claude).
     uses       AdSql.cls
     sqlserver  SQL1 10.0.10.80 vlan 10 port 7 shop.example script ./payroll.sql
   Words after the domain: sysadmin NAME (who installed it; Administrator),
   account NAME password WORD (what the service runs as; else the computer),
   script FILE. What is typed there: errorlog | what a machine of a domain knows.
   TDS goes over the virtual network, packet for packet. */
.SteelCage~kind("sqlserver", .CageSqlServer); .CageAdPc~extra(.AdSqlTools)
::requires "VirtualAd.cls"
::requires "AdNegotiate.cls"
::requires "TdsServer.cls"
::requires "TdsClient.cls"
::requires "TSqlHouse.cls"
::options digits 20

/* ------------------------------------------------------------ the server's side of a line */
/* mssqlshim keeps its connection class to itself, so the subclass is made when
   it is first needed; one method that shows the session is added to the class
   in memory. No file of that package is changed */
::class AdTdsSeats public
::constant module_version "0.1-dev49"
::constant module_lastChanged "2026-12-31"
::method seat class
  expose kind
  use strict arg front, role, address
  if \var("kind") then do
    base = .TdsServer~package~findClass("TDSCONNECTION")
    base~define("AD_SESSION", .AdTdsAccess~method("AD_SESSION"))
    kind = base~subclass("AdTdsSeat")
    do n over .array~of("INIT", "STEP", "MESSAGE", "LOGIN", "REFUSE", "LEAVE", "OVER"); kind~define(n, .AdTdsMethods~method(n)); end
  end
  return kind~new(front, role, address)
::class AdTdsAccess
::constant module_version "0.1-dev49"
::constant module_lastChanged "2026-12-31"
::method ad_session; expose session; if arg() = 1 then use strict arg session; return session
::class AdTdsMethods
::constant module_version "0.1-dev49"
::constant module_lastChanged "2027-01-01"
::method init
  expose role address held over
  use strict arg front, role, address
  held = ""; over = .false
  self~init:super(front, front)
::method over; expose over; return over
/* bytes came: every message that is whole now is answered */
::method step
  expose held over
  use strict arg bytes
  held = held || bytes
  do forever
    m = self~message; if m == .nil | over then return
    parse value m[1] with type
    select
      when type = 18 then self~prelogin(m[2])
      when type = 16 then if \self~login(m[2]) then do; over = .true; return; end
      when self~ad_session == .nil then do; over = .true; return; end
      when type = 1 then self~sqlBatch(m[2])
      when type = 3 then self~rpc(m[2])
      when type = 14 then self~transactionManager(m[2])
      when type = 6 then self~send(self~done(32, 0, 0))
      otherwise self~send(self~error(.TSqlFault~new(50000, 16, "Not supported by this server: the TDS message type" type || ".")) || self~done(2, 0, 0))
    end
  end
::method message private
  expose held
  data = ""; at = 1
  do forever
    if held~length < at + 7 then return .nil
    n = c2d(held~substr(at + 2, 2)); if n < 8 then do; held = ""; return .nil; end
    if held~length < at + n - 1 then return .nil
    data = data || held~substr(at + 8, n - 8); type = c2d(held~subChar(at)); last = c2d(held~subChar(at + 1)) // 2 = 1; at = at + n
    if last then leave
  end
  held = held~substr(at); return .array~of(type, data)
::method refuse private
  use strict arg number, text, more = ""
  t = ""; if more <> "" then t = self~error(.TSqlFault~new(4060, 11, more))
  self~send(t || self~error(.TSqlFault~new(number, 14, text)) || self~done(2, 0, 0)); return .false
/* Windows or not? A Windows login brings its token in the SSPI field */
::method login private
  expose role address guest
  use strict arg data
  field = data~substr(69, 4); base = .TdsReader~new(field); at = base~number(2); n = base~number(2)
  database = .TdsWire~utf8(data~substr(at + 1, n * 2))
  if bitand(data~subChar(26), "80"x) \== "80"x then do
    r = .TdsReader~new(data~substr(41, 4)); at = r~number(2); n = r~number(2); user = .TdsWire~utf8(data~substr(at + 1, n * 2))
    role~write("Login failed for user '"user"'. Reason: An attempt to login using SQL authentication failed. Server is configured for Integrated authentication only. [CLIENT:" address"]")
    return self~refuse(18456, "Login failed for user '"user"'.")
  end
  r = .TdsReader~new(data~substr(79, 4)); at = r~number(2); n = r~number(2)
  who = role~admit(data~substr(at + 1, n), address)
  if who~isA(.String) then do
    if who = "SPN" then return self~refuse(17806, "SSPI handshake failed")
    if who = "UNTRUSTED" then return self~refuse(18452, "Login failed. The login is from an untrusted domain and cannot be used with Integrated authentication.")
    return self~refuse(18456, "Login failed for user '"who"'.")
  end
  if database == "" then database = "master"
  if \role~house~exists(database) | \role~enters(database, who["ids"]) then do
    role~gone(who)
    role~write("Login failed for user '"who["name"]"'. Reason: Failed to open the explicitly specified database '"database"'. [CLIENT:" address"]")
    return self~refuse(18456, "Login failed for user '"who["name"]"'.", 'Cannot open database "'database'" requested by the login. The login failed.')
  end
  /* the rest is as for any login: the name goes into its field */
  name = .TdsWire~utf16(who["name"])
  ignore = self~login:super(data~overlay(.TdsWire~le(data~length, 2) || .TdsWire~le(name~length % 2, 2), 41) || name)
  guest = who; s = .AdSqlSession~new(role, who, role~house~nameOf(database), self~ad_session~spid); ignore = self~ad_session(s)
  return .true
/* the line is cut: open work is gone */
::method leave
  expose role guest
  if var("guest") then do; role~gone(guest); drop guest; end
  if self~ad_session \== .nil then do; self~ad_session~close; ignore = self~ad_session(.nil); end

/* what a seat takes for a server, and for a socket */
::class AdSqlFront public
::constant module_version "0.1-dev49"
::constant module_lastChanged "2026-12-31"
::attribute house get
::attribute spid get
::attribute logins get
::attribute name get                                     /* said in every error */
::method init; expose house conn spid logins name; use strict arg house, conn, spid, name; logins = .nil
::method send; expose conn; use strict arg bytes; conn~send(bytes); return bytes~length

::class AdTdsPort public
::constant module_version "0.1-dev49"
::constant module_lastChanged "2026-12-31"
::method init; expose role; use strict arg role
::method onConnect; expose role; use arg conn; conn~appData["seat"] = role~seat(conn)
::method onData
  use arg conn, data
  s = conn~appData["seat"]; if s == .nil then return
  s~step(data); if s~over then do; self~gone(conn); conn~close; end
::method onPeerClose; use arg conn; self~gone(conn); conn~close
::method onClose; use arg conn; self~gone(conn)
::method gone private; expose role; use strict arg conn; s = conn~appData["seat"]; if s \== .nil then do; s~leave; role~left(s); conn~appData["seat"] = .nil; end

/* ------------------------------------------------------------ the service */
::class AdSqlService public
::constant module_version "0.1-dev49"
::constant module_lastChanged "2027-01-01"
::constant PORT 1433
::attribute house get
::attribute computer get
::attribute running get
::attribute account get
::method init
  expose client nic computer house account password key running log seats next names mine logins
  use strict arg client, nic, folder
  computer = nic~name; house = .TSqlHouse~new(folder); house~clock = self; house~lockSeconds = 0
  account = ""; password = ""; key = ""; running = .false; log = .array~new; seats = .array~new; next = 50; names = .array~new; mine = .directory~new
  logins = .AdSqlRights~new(self)
/* the clock of the lab, for GETDATE() */
::method now; expose client; return .AdClock~iso(client~time) || ".0000000"
::method rights; expose logins; return logins
::method runsAs; expose account; if account = "" then return "NT Service\MSSQLSERVER"; return account
::method runAs; expose account password; use strict arg account, password
::method write; expose log client; use strict arg text; log~append(.AdClock~iso(client~time) text)
::method log; expose log; return log
::method idOf; expose client; use strict arg who; return client~local~idOf(who)
::method flat; expose client; parse value client~dnsName with f "."; return f~upper
/* SHOP\svc_sql, .\svc_sql or svc_sql -> the name in the domain; "" for the computer */
::method known private
  expose client
  use strict arg who
  if who = "" | wordpos(who~lower, "localsystem networkservice") > 0 | who~caselessPos("nt ") = 1 then return ""
  parse var who "\" n; if n = "" then n = who; return n
/* "" or why it does not start */
::method start
  expose client nic computer account password key running names mine user renew old
  if running then return ""
  user = self~known(account); if user = "" then do; user = computer"$"; key = client~machineKey; end; else key = .AdDomain~keyOf(client~dnsName, password)
  renew = ""; old = "-"
  if client~isManaged(user) then do; a = client~managedStart(user); key = a[1]; renew = a[2]; old = a[3]; parse value a[4] with yes ticket; end
  else parse value client~vouch(user, key) with yes ticket
  if yes <> "OK", ticket <> "NO-DC", user <> computer"$" then do
    key = ""; self~write("The MSSQLSERVER service was unable to log on as" self~runsAs "with the currently configured password.")
    return "Service 'SQL Server (MSSQLSERVER) (MSSQLSERVER)' cannot be started due to the following error: Cannot start service MSSQLSERVER on computer '.'. (The service did not start due to a logon failure.)"
  end
  running = .true; nic~listen(self~PORT, .AdTdsPort~new(self))
  self~write("SQL Server is starting. The service account is '"self~runsAs"'.")
  host = computer"."client~dnsName; names = .array~of("MSSQLSvc/"host, "MSSQLSvc/"host":"self~PORT); mine = .directory~new
  do n over names
    code = "0x54b"; if yes = "OK" then code = client~nameService(user, ticket, "ADD", n)
    if code = "" then do; mine[n] = 1; self~write("The SQL Server Network Interface library successfully registered the Service Principal Name (SPN) ["n"] for the SQL Server service."); end
    else self~write("The SQL Server Network Interface library could not register the Service Principal Name (SPN) ["n"] for the SQL Server service. Windows return code:" code", state: 15. Failure to register a SPN might cause integrated authentication to use NTLM instead of Kerberos.")
  end
  self~write("SQL Server is now ready for client connections.")
  return ""
/* it is stopped, and takes back the names that it gave */
::method stop
  expose client key running mine user               /* as whom it was started, not what stands in its settings now */
  if \running then return
  parse value client~vouch(user, key) with yes ticket
  if yes = "OK" then do n over mine~allIndexes~sort
    if client~nameService(user, ticket, "DELETE", n) = "" then self~write("The SQL Server Network Interface library successfully deregistered the Service Principal Name (SPN) ["n"] for the SQL Server service.")
  end
  self~crash(.true); self~write("SQL Server is terminating in response to a 'stop' request from Service Control Manager.")
/* somebody who came by Windows login has left: 4634 in the log of this machine */
::method gone; expose client quiet; use strict arg d; if \var("quiet") then quiet = .false; if \quiet then .AdNegotiate~gone(client, d)
/* the power goes: nobody takes back anything, and nobody writes down who left */
::method crash
  expose nic running seats mine quiet
  use strict arg orderly = .false
  quiet = \orderly
  running = .false; mine = .directory~new; nic~unlisten(self~PORT)
  do s over seats~copy; s~leave; end; seats~empty; quiet = .false
::method seat
  expose house seats next
  use strict arg conn
  next = next + 1; ip = "<local machine>"; if conn~hasMethod("REMOTEIP") then ip = conn~remoteIp
  s = .AdTdsSeats~seat(.AdSqlFront~new(house, conn, next, self~flat), self, ip); seats~append(s); return s
::method left; expose seats; use strict arg s; at = seats~index(s); if at \== .nil then seats~delete(at)
::method enters; expose logins; use strict arg database, ids; return logins~enters(database, ids)
/* Who is it? A directory with name, ids and scheme, or a word: SPN (the ticket
   is for another account), UNTRUSTED, or the name that has no login here */
::method admit
  expose client computer key logins renew user old
  use strict arg token, address
  if renew <> "", client~time >= renew then do; parse value client~managedKey(user) with yes new until was; if yes = "OK", new <> key then do; key = new; renew = until; old = was; end; end
  d = .AdNegotiate~either(client, key, old, token, self~flat, address)
  if d~isA(.String) then select
    when d = "SPN" then do; self~write("SSPI handshake failed with error code 0x8009030c, state 14 while establishing a connection with integrated security; the connection has been closed. [CLIENT:" address"]"); return d; end
    when d~word(1) = "NO" then do
      parse var d . code full; self~write("Login failed for user '"full"'. Reason: the domain said" code". [CLIENT:" address"]")
      if wordpos(code, "NO-DC SKEW TRUST 52f") > 0 then return "UNTRUSTED"; return full
    end
    when d = "ANON" then do; d = .directory~new; d["name"] = "NT AUTHORITY\ANONYMOUS LOGON"; d["ids"] = ""; d["scheme"] = "NTLM"; end
    otherwise return d
  end
  full = d["name"]; ids = d["ids"]
  if ids = "" | \logins~lets(ids) then do
    self~write("Login failed for user '"full"'. Reason: Could not find a login matching the name provided. [CLIENT:" address"]"); self~gone(d); return full
  end
  d["address"] = address; return d
::method string
  expose running account house logins names mine
  t = "SQL Server" word("stopped running", 1 + running) "as" self~runsAs", names registered by it:" mine~allIndexes~sort~makeString("L", " ")
  t = t || "0a"x || "databases:" house~names~makeString("L", " ")
  return t || "0a"x || logins~string

/* ------------------------------------------------------------ logins, users, roles, grants */
/* Kept by the id in the directory, as SQL Server keeps the SID: a group that
   gets another name stays what it was */
::class AdSqlRights public
::constant module_version "0.1-dev49"
::constant module_lastChanged "2026-12-31"
::constant ROLES "db_owner db_datareader db_datawriter db_ddladmin db_denydatareader db_denydatawriter"
::constant WAYS "SELECT INSERT UPDATE DELETE"
::method init
  expose service logins users grants
  use strict arg service
  logins = .directory~new; users = .directory~new; grants = .directory~new
/* a login: name, id, sysadmin */
::method login; expose logins; use strict arg name; return logins~at(name~lower)
::method addLogin
  expose logins
  use strict arg name, id, admin = .false
  d = .directory~new; d["name"] = name; d["id"] = id; d["admin"] = admin; logins[name~lower] = d
::method dropLogin; expose logins; use strict arg name; logins~remove(name~lower)
::method among private; use strict arg id, ids; return id = "public" | wordpos(id, ids) > 0
::method lets; expose logins; use strict arg ids; do d over logins~allItems; if self~among(d["id"], ids) then return .true; end; return .false
::method admin; expose logins; use strict arg ids; do d over logins~allItems; if d["admin"], self~among(d["id"], ids) then return .true; end; return .false
::method room private; expose users; use strict arg db; k = db~lower; if \users~hasIndex(k) then users[k] = .directory~new; return users[k]
::method user; use strict arg db, name; return self~room(db)~at(name~lower)
::method addUser; use strict arg db, name, id; d = .directory~new; d["name"] = name; d["id"] = id; d["roles"] = .set~new; self~room(db)[name~lower] = d
::method dropUser; expose grants; use strict arg db, name; d = self~room(db)~remove(name~lower); do k over grants~allIndexes; if k~abbrev(db~lower"|") & k~right(d["id"]~length + 1) == "|"d["id"] then grants~remove(k); end
::method dropDatabase; expose users grants; use strict arg db; users~remove(db~lower); do k over grants~allIndexes; if k~abbrev(db~lower"|") then grants~remove(k); end
::method dropTable; expose grants; use strict arg db, table; do k over grants~allIndexes; if k~abbrev(db~lower"|"table~lower"|") then grants~remove(k); end
::method enters
  use strict arg db, ids
  if db~caselessEquals("master") | self~admin(ids) then return .true
  do u over self~room(db)~allItems; if self~among(u["id"], ids) then return .true; end
  return .false
::method inRole
  use strict arg db, ids, role
  do u over self~room(db)~allItems; if self~among(u["id"], ids), u["roles"]~hasIndex(role) then return .true; end
  return .false
/* GRANT, DENY or "" (taken back) */
::method set; expose grants; use strict arg db, table, way, id, what; k = db~lower"|"table~lower"|"way"|"id; if what = "" then grants~remove(k); else grants[k] = what
/* a refusal for one of all the groups is stronger than any permission */
::method may
  expose grants
  use strict arg db, ids, way, table
  if self~admin(ids) then return .true
  if way = "SELECT" then do; if self~inRole(db, ids, "db_denydatareader") then return .false; end
  else if self~inRole(db, ids, "db_denydatawriter") then return .false
  yes = self~inRole(db, ids, "db_owner")
  if way = "SELECT" then do; if self~inRole(db, ids, "db_datareader") then yes = .true; end
  else if self~inRole(db, ids, "db_datawriter") then yes = .true
  head = db~lower"|"table~lower"|"way"|"
  do k over grants~allIndexes
    if \k~abbrev(head) then iterate; if \self~among(k~substr(head~length + 1), ids) then iterate
    if grants[k] = "DENY" then return .false; yes = .true
  end
  return yes
::method string
  expose logins users grants
  t = "logins:"; do k over logins~allIndexes~sort; t = t logins[k]["name"]; if logins[k]["admin"] then t = t"(sysadmin)"; end
  do db over users~allIndexes~sort; if users[db]~items = 0 then iterate; t = t || "0a"x || "users of" db":"
    do u over users[db]~allIndexes~sort; d = users[db][u]; t = t d["name"]"("d["roles"]~allIndexes~sort~makeString("L", ",")")"; end; end
  do k over grants~allIndexes~sort; t = t || "0a"x || grants[k] k; end
  return t

/* ------------------------------------------------------------ one session */
::class AdSqlSession public subclass TSqlSession
::constant module_version "0.1-dev49"
::constant module_lastChanged "2027-01-02"
::constant GIVING "GRANT DENY REVOKE"
::method init
  expose role ids scheme address rights
  use strict arg role, who, database, spid
  ids = who["ids"]; scheme = who["scheme"]; address = who["address"]; rights = role~rights
  self~init:super(role~house, who["name"], database); self~spid = spid
/* [SHOP\ann] is no name for the parser below: it goes on as a quoted text. A
   line that begins with GRANT, or with ALTER ROLE, is a statement of its own,
   and SELECT or DROP in it begins no other */
::method statements private
  use strict arg text, answers
  out = .array~new
  do line over text~changeStr("0d"x, "")~makeArray("0a"x)
    line = self~quoted(line); if line~strip~caselessEquals("GO") then iterate
    new = .array~new; mine = .false
    do part over .TSqlText~split(line, ";")
      p = part~upper
      if wordpos(p~word(1), self~GIVING) > 0 | (p~word(1) = "ALTER" & wordpos(p~word(2), "ROLE SERVER") > 0) then do
        mine = .true; part = part~changeStr("::", " "); do k over .array~of("SELECT", "INSERT", "UPDATE", "DELETE", "DROP"); part = self~hidden(part, k); end
      end
      new~append(part)
    end
    if mine then line = ";" || new~makeString("L", ";") || ";"
    out~append(line)
  end
  return self~statements:super(out~makeString("L", "0a"x), answers)
::method hidden private
  use strict arg text, word
  p = text~caselessPos(word)
  do while p > 0
    text = text~left(p - 1) || "$" || text~substr(p); p = text~caselessPos(word, p + 1 + word~length)
  end
  return text
::method quoted private
  use strict arg line
  from = 1
  do forever
    m = .TSqlText~mask(line); p = m~pos("[", from); if p = 0 then return line
    e = line~pos("]", p); if e = 0 then return line
    n = line~substr(p + 1, e - p - 1)
    if n~pos("\") > 0 then do; line = line~left(p - 1) || "'"n"'" || line~substr(e + 1); from = p + n~length + 2; end
    else from = e + 1
  end
::method perform private
  expose role rights
  use strict arg statement, answers
  up = .TSqlText~mask(statement)~upper; w = up~word(1); w2 = up~word(2)
  if w2 = "LOGIN" | w2 = "USER" | wordpos(w, self~GIVING) > 0 | (w = "ALTER" & wordpos(w2, "ROLE SERVER") > 0) then if wordpos(w, "CREATE DROP ALTER GRANT DENY REVOKE") > 0 then do; self~security(statement, up); return; end
  if w = "SELECT", up~pos("SYS.DM_EXEC_CONNECTIONS") > 0 then do; self~connections(statement, up, answers); return; end
  self~allowed(statement, up, w, w2)
  self~perform:super(statement, answers)
  if w = "DROP" & w2 = "DATABASE" then rights~dropDatabase(statement~word(statement~words))
  if w = "DROP" & w2 = "TABLE" then rights~dropTable(self~database, self~tableName(statement~word(statement~words)))
  if w = "DROP" & w2 = "VIEW" then rights~dropTable(self~database, self~tableName(statement~word(statement~words)))
/* tables and views: capitals -> the name as it is written */
::method things private
  expose role
  use strict arg db = (self~database)
  d = .directory~new; folder = role~house~folder(db); all = role~house~catalog(folder); do k over all~allIndexes; d[k~upper] = all[k]~name; end
  all = self~catalog; if db~caselessEquals(self~database) then do k over all~allIndexes; d[k~upper] = all[k]~name; end
  all = role~house~views(folder); do k over all~allIndexes; d[k~upper] = all[k][1]; end
  return d
/* only the names, each between blanks. Names of variables and of temporary
   tables keep their first letter */
::method bare private
  use strict arg up
  out = ""; do i = 1 to up~length; ch = up~subChar(i); if \.TSqlText~nameChar(ch), pos(ch, "@#") = 0 then ch = " "; out = out || ch; end        /* 1,*FROM is a FROM as well */
  return out~space
/* the tables and views that a statement names after the first word that leads to one */
::method namedIn private
  use strict arg up, things = (self~things)
  words = self~bare(up)~makeArray(" "); on = .false; seen = .set~new; out = .array~new
  do w over words
    if \on then do; on = wordpos(w, "FROM INTO UPDATE JOIN MERGE USING DELETE") > 0; iterate; end
    if things~hasIndex(w), \seen~hasIndex(w) then do; seen~put(w); out~append(things[w]); end
  end
  return out
/* SELECT ... FROM Payroll.dbo.Pay, asked from another database: the rights are
   those of the database that is read. Until 0.1-dev32 nobody asked for them */
::method selectIn
  expose ids rights role
  use strict arg other, statement, answers
  if \rights~admin(ids) then do
    db = role~house~nameOf(other); if \rights~enters(db, ids) then self~fail(916, 14, 'The server principal "'self~user'" is not able to access the database "'db'" under the current security context.')
    do t over self~namedIn(.TSqlText~mask(statement)~upper, self~things(db)); if \rights~may(db, ids, "SELECT", t) then self~fail(229, 14, "The SELECT permission was denied on the object '"t"', database '"db"', schema 'dbo'."); end
  end
  self~selectIn:super(other, statement, answers)
/* The catalogue shows a table only to somebody who has a right to it. The views
   are written as rows of SQL: (database, 'dbo', 'TABLE', ...) or ('TABLE', ...) */
::method hideSystem
  use strict arg name, ddl, rows
  k = 0; if wordpos(name, "SYS_TABLES SYS_VIEWS SYS_OBJECTS") > 0 then k = 1; if name~abbrev("INFORMATION_SCHEMA_") then k = 3
  if k > 0 then do
    seen = .array~new
    do row over rows; t = row; do k; parse var t "'" table "'" t; end; if self~shows(table) then seen~append(row); end
    rows = seen
  end
  /* the columns are written with the number of their table */
  if name = "SYS_COLUMNS" then do
    mine = .set~new; do x over self~things~allItems; if self~shows(x) then mine~put(self~objectNumber(x) + 0); end
    seen = .array~new; do row over rows; parse var row "(" n ","; if mine~hasIndex(n + 0) then seen~append(row); end; rows = seen
  end
  return self~hideSystem:super(name, ddl, rows)
::method procedure private
  use strict arg name, text, answers
  had = answers~items; self~procedure:super(name, text, answers); if wordpos(name, "SP_TABLES SP_COLUMNS") = 0 then return
  do i = had + 1 to answers~items
    a = answers[i]; if a~kind \== "ROWS" then iterate
    seen = .array~new; do row over a~rows; if self~shows(row[3]) then seen~append(row); end; a~rows = seen; a~count = seen~items
  end
::method shows private
  expose ids rights
  use strict arg table
  do way over rights~WAYS~makeArray(" "); if rights~may(self~database, ids, way, table) then return .true; end
  return .false
::method no private; use strict arg way, table; self~fail(229, 14, "The" way "permission was denied on the object '"table"', database '"self~database"', schema 'dbo'.")
/* May these people do this? A statement that changes something needs the right
   to the change at the table that is changed, and SELECT at all others that it
   names. A view is asked itself, and not the tables behind it: all belong to
   dbo, so the chain of owners holds. When nobody can tell which table is meant,
   the right is needed at each that is named */
::method allowed private
  expose ids rights
  use strict arg statement, up, w, w2
  if rights~admin(ids) then return
  db = self~database; target = ""
  if w = "USE" then do
    n = statement~word(2); if self~house~exists(n) then if \rights~enters(n, ids) then self~fail(916, 14, 'The server principal "'self~user'" is not able to access the database "'self~house~nameOf(n)'" under the current security context.')
    return
  end
  if wordpos(w, "CREATE DROP TRUNCATE ALTER") > 0 then do
    if w2 = "DATABASE" then do
      if w = "CREATE" then self~fail(262, 14, "CREATE DATABASE permission denied in database 'master'.")
      self~fail(3701, 11, "Cannot drop the database '"statement~word(statement~words)"', because it does not exist or you do not have permission.")
    end
    if w2 = "TABLE" & up~word(3)~left(1) = "#" & up~pos(",") * (w = "DROP") = 0 then return           /* a temporary table is everybody's own */
    if rights~inRole(db, ids, "db_owner") | rights~inRole(db, ids, "db_ddladmin") then return
    what = "TABLE"; if up~subWord(2, 3)~wordPos("VIEW") > 0 then what = "VIEW"
    if w = "CREATE" then self~fail(262, 14, "CREATE" what "permission denied in database '"db"'.")
    if w = "DROP" then self~fail(3701, 14, "Cannot drop the" what~lower "'"statement~word(statement~words)"', because it does not exist or you do not have permission.")
    self~fail(1088, 16, 'Cannot find the object "'statement~word(3)'" because it does not exist or you do not have permissions.')
  end
  things = self~things; words = self~bare(up)~makeArray(" "); names = self~namedIn(up, things)
  change = wordpos(w, "INSERT UPDATE DELETE MERGE") > 0; into = self~intoOf(up)
  if change then do
    aims = self~targetsOf(up, w, words, things); ways = w; target = ""; if aims~items = 1 then target = aims[1]
    if w = "MERGE" then do; ways = ""; do k over .array~of("INSERT", "UPDATE", "DELETE"); if words~hasItem(k) then ways = ways k; end; end
    do t over aims; do k over ways~makeArray(" "); if k <> "", \rights~may(db, ids, k, t) then self~no(k, t); end; end
    /* to change the rows that fit, one must be able to see them */
    if target <> "", w = "MERGE" | (w <> "INSERT" & (words~hasItem("WHERE") | (w = "UPDATE" & words~hasItem("FROM")))) then if \rights~may(db, ids, "SELECT", target) then self~no("SELECT", target)
  end
  /* OUTPUT ... INTO a table writes there; SELECT ... INTO makes one */
  do x over into
    if things~hasIndex(x) then do; x = things[x]; if \x~caselessEquals(target), \rights~may(db, ids, "INSERT", x) then self~no("INSERT", x); end
    else if \change, wordpos(w, "SELECT WITH") > 0, pos(x~left(1), "@#") = 0 then if \rights~inRole(db, ids, "db_owner"), \rights~inRole(db, ids, "db_ddladmin") then self~fail(262, 14, "CREATE TABLE permission denied in database '"db"'.")
  end
  do t over names; if t~caselessEquals(target) then iterate; if \rights~may(db, ids, "SELECT", t) then self~no("SELECT", t); end
/* the names that follow each INTO */
::method intoOf private
  use strict arg up
  out = .array~new; t = up~translate(" ", "0a0d09"x); u = t~changeStr(")", ") ")~changeStr("(", " ( ")
  do i = 1 to u~words - 1; if u~word(i) = "INTO" then out~append(self~plainName(u~word(i + 1))); end
  return out
::method plainName private
  use strict arg x
  x = x~substr(x~lastPos(".") + 1); return x~translate(" ", '[]";,')~strip
/* The tables that may be changed: none when it is a temporary one or a
   variable. UPDATE s ... FROM Staff s names it by its short name. Where the
   name stands for two, both count; where it stands for none, all that are named */
::method targetsOf private
  use strict arg up, w, words, things
  u = up~translate(" ", "0a0d09"x)~changeStr("(", " ( ")~changeStr(")", " ) ")~space; k = 2
  if u~word(k) = "TOP" then do; if u~word(k + 1) = "(" then do; deep = 0; do k = k + 1 to u~words; if u~word(k) = "(" then deep = deep + 1; if u~word(k) = ")" then do; deep = deep - 1; if deep = 0 then leave; end; end; k = k + 1; end; else k = k + 2; end
  if wordpos(u~word(k), "INTO FROM") > 0 then k = k + 1
  n = self~plainName(u~word(k)); out = .array~new; if n <> "", pos(n~left(1), "@#") > 0 then return out
  known = things~hasIndex(n); if known then out~append(things[n])
  if w = "UPDATE" | w = "DELETE" then do i = 3 to words~items
    if words[i] \== n then iterate; p = words[i - 1]; if p = "AS" then p = words[i - 2]
    if pos(p~left(1), "@#") > 0 then known = .true
    if things~hasIndex(p), \out~hasItem(things[p]) then out~append(things[p])
  end
  if out~items = 0, \known then return self~namedIn(up, things)
  return out
/* CREATE LOGIN and what belongs to it */
::method security private
  expose role ids rights
  use strict arg statement, up
  w = up~word(1); w2 = up~word(2); db = self~database; admin = rights~admin(ids); owner = admin | rights~inRole(db, ids, "db_owner")
  denied = "User does not have permission to perform this action."
  select
    when w2 = "LOGIN" then do
      n = self~nameAt(statement, 3); if \admin then self~fail(15247, 16, denied)
      if w = "DROP" then do; if rights~login(n) == .nil then self~fail(15151, 16, "Cannot drop the login '"n"', because it does not exist or you do not have permission."); rights~dropLogin(n); return; end
      if w = "ALTER" then self~refuse("ALTER LOGIN.")
      if up~wordPos("PASSWORD") > 0 | n~pos("\") = 0 then self~refuse("a login with a password. This server takes Windows accounts only: CREATE LOGIN [DOMAIN\NAME] FROM WINDOWS.")
      if rights~login(n) \== .nil then self~fail(15025, 16, "The server principal '"n"' already exists.")
      id = role~idOf(n); if id = "" then self~fail(15401, 16, "Windows NT user or group '"n"' not found. Check the name again.")
      rights~addLogin(n, id)
    end
    when w2 = "USER" then do
      n = self~nameAt(statement, 3); if \owner then self~fail(15247, 16, denied)
      if w = "DROP" then do; if rights~user(db, n) == .nil then self~fail(15151, 16, "Cannot drop the user '"n"', because it does not exist or you do not have permission."); rights~dropUser(db, n); return; end
      if w = "ALTER" then self~refuse("ALTER USER.")
      if rights~user(db, n) \== .nil then self~fail(15023, 16, "User, group, or role '"n"' already exists in the current database.")
      from = n; at = up~wordPos("LOGIN"); if at > 0 then from = self~nameAt(statement, at + 1)
      l = rights~login(from); if l == .nil then self~fail(15007, 16, "'"from"' is not a valid login or you do not have permission.")
      rights~addUser(db, n, l["id"])
    end
    when w = "ALTER" & w2 = "SERVER" then do                                  /* ALTER SERVER ROLE sysadmin ADD MEMBER x */
      if \statement~word(4)~caselessEquals("sysadmin") then self~refuse("a server role other than sysadmin.")
      on = self~adding(up, 5); n = self~nameAt(statement, 7); l = rights~login(n)
      if \admin then self~fail(15151, 16, "Cannot alter the server role 'sysadmin', because it does not exist or you do not have permission.")
      if l == .nil then self~fail(15151, 16, "Cannot add the server principal '"n"', because it does not exist or you do not have permission.")
      l["admin"] = on
    end
    when w = "ALTER" then do                                                  /* ALTER ROLE db_datareader ADD MEMBER x */
      r = statement~word(3)~lower; if wordpos(r, rights~ROLES) = 0 then self~refuse("the role" r". Here are:" rights~ROLES)
      on = self~adding(up, 4); n = self~nameAt(statement, 6); u = rights~user(db, n)
      if \owner then self~fail(15151, 16, "Cannot alter the role '"r"', because it does not exist or you do not have permission.")
      if u == .nil then self~fail(15151, 16, "Cannot add the principal '"n"', because it does not exist or you do not have permission.")
      if on then u["roles"]~put(r); else u["roles"]~remove(r)
    end
    otherwise do                                                              /* GRANT SELECT, INSERT ON Pay TO x */
      at = up~wordPos("ON"); to = up~wordPos("TO"); if to = 0 then to = up~wordPos("FROM")
      if at < 3 | to < at + 2 then self~refuse(w "without ON a table. Whole databases are given by ALTER ROLE.")
      if up~wordPos("OPTION") > 0 | up~wordPos("SCHEMA") > 0 then self~refuse(w "with this form.")
      t = self~tableName(statement~word(to - 1)); if \self~things~hasIndex(t~upper) | \owner then self~fail(15151, 16, "Cannot find the object '"t"', because it does not exist or you do not have permission.")
      n = self~nameAt(statement, to + 1)
      if n~caselessEquals("public") then id = "public"
      else do; u = rights~user(db, n); if u == .nil then self~fail(15151, 16, "Cannot find the user '"n"', because it does not exist or you do not have permission."); id = u["id"]; end
      what = w; if w = "REVOKE" then what = ""
      do way over up~subWord(2, at - 2)~translate(" ", ",$")~space~makeArray(" ")
        if wordpos(way, rights~WAYS) = 0 then self~refuse(w way". Here are:" rights~WAYS)
        rights~set(db, t, way, id, what)
      end
    end
  end
::method adding private
  use strict arg up, at
  a = up~word(at)~strip("L", "$"); if up~word(at + 1) <> "MEMBER" | wordpos(a, "ADD DROP") = 0 then self~fail(102, 15, "Incorrect syntax near '"a"'."); return a = "ADD"
/* a name of the text, with its quotes away; it may hold blanks */
::method nameAt private
  use strict arg statement, k
  if k > statement~words then self~fail(102, 15, "Incorrect syntax near '"statement~word(statement~words)"'.")
  t = statement~substr(statement~wordIndex(k)); if t~left(1) \== "'" then return t~word(1); parse var t "'" n "'"; return n
/* the one row about this very line */
::method connections private
  expose scheme address
  use strict arg statement, up, answers
  parse value up with "SELECT " list " FROM " .
  if list = "*" then list = "session_id, net_transport, auth_scheme, client_net_address"
  labels = .array~new; row = .array~new
  do c over list~makeArray(",")
    c = c~strip~lower; l = .TSqlLabel~new(c, "NVARCHAR", 40)
    select
      when c = "session_id" then do; l = .TSqlLabel~new(c, "INT"); row~append(self~spid); end
      when c = "net_transport" then row~append("TCP")
      when c = "auth_scheme" then row~append(scheme)
      when c = "client_net_address" then row~append(address)
      otherwise self~refuse("the column" c "of sys.dm_exec_connections.")
    end
    labels~append(l)
  end
  answers~append(.TSqlAnswer~table(labels, .array~of(row)))
/* what the engine cannot know: this server's name, and who is in which group */
::method ground private
  expose role ids rights
  use strict arg text
  text = self~swap(text, "@@servername"~upper, "'"role~computer"'"); text = self~swap(text, "@@servername", "'"role~computer"'")
  do f over .array~of("IS_SRVROLEMEMBER(", "IS_MEMBER(")
    do forever
      up = .TSqlText~mask(text)~upper; p = up~pos(f); if p = 0 then leave
      e = .TSqlText~closing(text, p + f~length - 1); if e = 0 then leave
      n = text~substr(p + f~length, e - p - f~length)~strip~strip("B", "'"); v = "NULL"
      select
        when f~left(5) = "IS_SR" then do; if n~caselessEquals("sysadmin") then v = rights~admin(ids); end
        when n~pos("\") > 0 then do; id = role~idOf(n); if id <> "" then v = wordpos(id, ids) > 0; end
        when wordpos(n~lower, rights~ROLES) > 0 then v = rights~inRole(self~database, ids, n~lower) | (n~lower = "db_owner" & rights~admin(ids))
        otherwise nop
      end
      text = text~left(p - 1) || v || text~substr(e + 1)
    end
  end
  return self~ground:super(text)

/* ------------------------------------------------------------ the client's side */
/* mssqlshim's client over a stream of the virtual network, with a Windows token */
::class AdTdsClient public subclass TdsClient
::constant module_version "0.1-dev49"
::constant module_lastChanged "2026-12-31"
::method init; expose stream token; use strict arg stream, token            /* without the real socket of the class above */
::method close; expose stream; stream~close
::method send private
  expose stream token
  use strict arg type, data
  if type = 16, token \== "" then data = .TdsWire~le(data~length + token~length, 4) || data~substr(5, 21) || "83"x || data~substr(27, 52) || .TdsWire~le(data~length, 2) || .TdsWire~le(token~length, 2) || data~substr(83) || token
  stream~conn~send(.TdsWire~packets(type, data, 4096))
::method message private
  expose stream
  data = ""
  do forever
    head = stream~exactly(8); if head == .nil then raise syntax 93.900 array("TCP Provider: An existing connection was forcibly closed by the remote host.")
    data = data || stream~exactly(c2d(head~substr(3, 2)) - 8); if c2d(head~subChar(2)) // 2 = 1 then return data
  end

/* One connection from a machine of a domain. error: an array of lines, empty
   when all is well */
::class AdSqlLink public
::constant module_version "0.1-dev49"
::constant module_lastChanged "2026-12-31"
::attribute error get
::attribute wire get
::attribute database
::attribute refusals get                     /* what the server itself said to the login: number, message */
::method init; expose client error wire refusals; use strict arg client; error = .array~new; wire = .nil; refusals = .array~new; self~database = "master"
::constant NOTHERE "A network-related or instance-specific error has occurred while establishing a connection to SQL Server. Server is not found or not accessible. Check if instance name is correct and if SQL Server is configured to allow remote connections."
/* user "": by the Windows account of the one who is signed on */
::method open
  expose client error wire refusals
  use strict arg server, database = "", user = "", password = ""
  error = .array~new; refusals = .array~new; net = client~net; name = server~strip; if name~lower~left(4) == "tcp:" then name = name~substr(5)
  parse var name name "," port; if port = "" then port = 1433
  if name~pos("\") > 0 then do; error~append("SQL Server Network Interfaces: Error Locating Server/Instance Specified [xFFFFFFFF]. (Named instances are not modelled.)"); return .false; end
  if wordpos(name~lower, ". (local) localhost") > 0 then name = client~computer
  if name~translate("", "0123456789.")~strip = "" then do; ip = name; host = name; end
  else do
    host = name~lower; if host~pos(".") = 0 then host = host"."client~dnsName
    ip = net~lookup(host); if ip~isA(.String) then do; error = .array~of("Named Pipes Provider: Could not open a connection to SQL Server [53].", "Login timeout expired", self~NOTHERE); return .false; end
    ip = ip[1]
  end
  token = ""; if user = "" then token = .AdNegotiate~token(client, "MSSQLSvc/"host":"port, host, ip)
  s = net~open(ip, port)
  if s~isA(.String) then do
    why = "TCP Provider: A connection attempt failed because the connected party did not properly respond after a period of time."; if s = "REFUSED" then why = "TCP Provider: No connection could be made because the target machine actively refused it."
    error = .array~of(why, "Login timeout expired", self~NOTHERE); return .false
  end
  wire = .AdTdsClient~new(s, token); r = self~ask("LOGIN", user, password, database); if r == .nil then return .false
  if r~ok then do; if r~database <> "" then self~database = r~database; return .true; end
  if r~errors[1]~number = 17806 then error = .array~of("SQL Server Network Interfaces: The target principal name is incorrect.", "Cannot generate SSPI context")
  else do; refusals = r~errors; do e over r~errors; error~append(e~message); end; end
  wire~close; wire = .nil; return .false
/* login, query or execute; .nil when the line broke */
::method ask
  expose wire error
  use strict arg what, ...
  signal on syntax
  if wire == .nil then do; error = .array~of("The connection is closed."); return .nil; end
  return wire~sendWith(what, arg(2, "A"))
syntax:
  error = .array~of("TCP Provider: An existing connection was forcibly closed by the remote host.", "Communication link failure"); wire = .nil; return .nil
::method close; expose wire; if wire \== .nil then wire~close; wire = .nil
/* ------------------------------------------------------------ sqlcmd and Invoke-Sqlcmd */
/* They are on every machine of a domain here; in Windows they are installed
   with the tools of SQL Server. What sqlcmd prints is from general knowledge */
::class AdSqlTools public
::constant module_version "0.1-dev49"
::constant module_lastChanged "2026-12-31"
::method init; expose client table; use strict arg client; table = .directory~new; table["invoke-sqlcmd"] = "query serverinstance database username password inputfile"
::method cmdlets; expose table; return table
::method natives; return "sqlcmd bcp osql"
::method display; return .nil
::method text; return .nil
::constant DRIVER "Sqlcmd: Error: Microsoft ODBC Driver 17 for SQL Server :"
::method fileText private
  use strict arg shell, name
  n = shell~pc~node(shell~pc~norm(name)); if n == .nil then return .nil; if \n~hasIndex("data") then return .nil; return n["data"]
/* the batches between lines with GO */
::method batches class
  use strict arg text
  out = .array~new; now = .array~new
  do l over text~changeStr("0d"x, "")~makeArray("0a"x); if l~strip~caselessEquals("GO") then do; out~append(now~makeString("L", "0a"x)); now = .array~new; end; else now~append(l); end
  out~append(now~makeString("L", "0a"x)); do i = out~items to 1 by -1; if out[i]~space(0) = "" then out~delete(i); end
  return out
::method runNative
  expose client
  use strict arg shell, exe, words
  if exe <> "sqlcmd" then shell~nm("the program" exe)
  o = .directory~new; o["s"] = "."; o["query"] = ""; o["file"] = ""; o["user"] = ""; o["password"] = ""; o["db"] = ""; o["sep"] = " "; o["head"] = .true; trim = .false; stopping = .false; i = 1
  do while i <= words~items
    w = words[i]; k = w~left(2); v = w~substr(3)
    if wordpos(k, "-S -d -Q -q -i -U -P -h -s -w -l") > 0, v = "", i < words~items then do; i = i + 1; v = words[i]; end
    select
      when k == "-S" then o["s"] = v; when k == "-d" then o["db"] = v; when k == "-Q" then o["query"] = v; when k == "-i" then o["file"] = v
      when k == "-U" then o["user"] = v; when k == "-P" then o["password"] = v; when k == "-s" then o["sep"] = v~left(1); when k == "-h" then o["head"] = v <> "-1"
      when w == "-E" | k == "-w" | k == "-l" | w == "-C" then nop; when w == "-W" then trim = .true; when w == "-b" then stopping = .true
      otherwise shell~nm("sqlcmd" w)
    end
    i = i + 1
  end
  if o["query"] = "", o["file"] = "" then shell~nm("sqlcmd without -Q or -i: a prompt of its own")
  text = o["query"]; if o["file"] <> "" then do; text = self~fileText(shell, o["file"]); if text == .nil then do; shell~exitOf(1); return .array~of("Sqlcmd: '"o["file"]"': Invalid filename."); end; end
  link = .AdSqlLink~new(client); out = .array~new
  if \link~open(o["s"], o["db"], o["user"], o["password"]) then do; do e over link~error; out~append(self~DRIVER e"."~strip("T", ".")"."); end; shell~exitOf(1); return out; end
  bad = 0; name = o["s"]; if wordpos(name, ". (local) localhost") > 0 then name = client~computer
  do b over self~class~batches(text)
    r = link~ask("QUERY", b); if r == .nil then do; do e over link~error; out~append(self~DRIVER e"."); end; bad = 1; leave; end
    do m over r~infos; if m~number = 5701 | m~number = 5703 then do; if m~number = 5701 then out~append(m~message); end; else out~append(m~message); end
    k = 0
    do t over r~results; out~appendAll(self~grid(t, o["sep"], o["head"], trim)); out~append(""); out~append("("t["rows"]~items "rows affected)"); k = k + 1; end
    if k = 0 then do n over r~counts; out~append(""); out~append("("n "rows affected)"); end
    do e over r~errors; out~append("Msg" e~number", Level" e~severity", State" e~state", Server" name~upper~makeArray(",")[1]", Line 1"); out~append(e~message); if stopping then bad = 1; end
    if bad then leave
  end
  link~close; shell~exitOf(bad); return out
/* how wide sqlcmd makes a column of this type */
::method width private
  use strict arg c
  select
    when wordpos(c~type, "CHAR VARCHAR NCHAR NVARCHAR") > 0 then do; w = 256; if c~length > 0 then w = min(256, c~length); end
    when c~type = "DECIMAL" then w = c~precision + 2
    otherwise do; k = wordpos(c~type, "INT SMALLINT TINYINT BIGINT BIT MONEY FLOAT DATETIME DATETIME2 DATE TIME UNIQUEIDENTIFIER"); if k = 0 then w = 20; else w = word("11 6 4 20 3 21 24 23 38 16 22 36", k); end
  end
  return max(w, c~name~length)
::method grid private
  use strict arg t, sep, head, trim
  cols = t["columns"]; lines = .array~new; w = .array~new; right = .array~new
  if head then do; r = .array~new; do c over cols; r~append(c~name); end; lines~append(r); end
  do row over t["rows"]; r = .array~new; do i = 1 to cols~items; v = row[i]; if v == .nil then v = "NULL"; r~append(v~string); end; lines~append(r); end
  do i = 1 to cols~items; n = self~width(cols[i]); if trim then do; n = 1; do l over lines; n = max(n, l[i]~length); end; end; w~append(n)
    right~append(wordpos(cols[i]~type, "CHAR VARCHAR NCHAR NVARCHAR DATE DATETIME DATETIME2 TIME UNIQUEIDENTIFIER") = 0); end
  out = .array~new
  do k = 1 to lines~items
    s = .array~new
    do i = 1 to cols~items
      v = lines[k][i]; if trim then s~append(v); else if right[i] & \(head & k = 1) then s~append(v~right(max(w[i], v~length))); else s~append(v~left(max(w[i], v~length)))
    end
    out~append(s~makeString("L", sep))
    if head, k = 1 then do; d = .array~new; do i = 1 to cols~items; n = w[i]; if trim then n = max(1, cols[i]~name~length); d~append(copies("-", n)); end; out~append(d~makeString("L", sep)); end
  end
  return out
/* rows as objects, as PowerShell likes them */
::method run
  expose client
  use strict arg shell, name, b
  q = shell~p(b, "query", 1); f = shell~p(b, "inputfile")
  if q == .nil then do; if f == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Query."); q = self~fileText(shell, shell~str(f)); if q == .nil then shell~perr("Cannot find path '"shell~str(f)"' because it does not exist."); end
  a = .array~new; do n over .array~of("serverinstance", "database", "username", "password"); v = shell~p(b, n); if v == .nil then v = ""; else v = shell~str(v); a~append(v); end
  if a[1] = "" then a[1] = "."
  link = .AdSqlLink~new(client); out = .array~new
  if \link~open(a[1], a[2], a[3], a[4]) then do; e = link~error[link~error~items]; if e~abbrev("Cannot generate") then e = "The target principal name is incorrect.  Cannot generate SSPI context."; shell~perr(e); end
  do t over self~class~batches(shell~str(q))
    r = link~ask("QUERY", t); if r == .nil then shell~perr(link~error[1])
    do x over r~results; do row over x["rows"]
      p = .PsObj~new("custom")
      do i = 1 to x["columns"]~items
        c = x["columns"][i]; v = row[i]; n = c~name; if n = "" then n = "Column"i
        if v == .nil then v = .PsNull; else if c~type = "BIT" then v = psB(v = 1); else if wordpos(c~type, "INT SMALLINT TINYINT BIGINT DECIMAL MONEY FLOAT") > 0 then v = .PsN~new(v)
        p~set(n, v)
      end
      out~append(p)
    end; end
    if r~errors~items > 0 then do; link~close; shell~perr(r~errors[1]~message); end
  end
  link~close; return out

/* ------------------------------------------------------------ the machine */
/* Windows' own view of the service: to switch it is to switch the server */
::class AdSqlSwitch public subclass PsObj
::constant module_version "0.1-dev49"
::constant module_lastChanged "2026-12-31"
::method init; expose owner; use strict arg owner; self~init:super("service"); self~set("Name", "MSSQLSERVER"); self~set("DisplayName", "SQL Server (MSSQLSERVER)"); self~set:super("Status", "Stopped"); self~set("StartType", "Automatic")
::method set
  expose owner
  use strict arg k, v
  if \k~caselessEquals("Status") then do; self~set:super(k, v); return; end
  self~set:super(k, owner~switched(v = "Running"))

::class CageSqlServer public subclass CageAdPc
::constant module_version "0.1-dev49"
::constant module_lastChanged "2026-12-31"
::attribute service get
::method init
  expose service news dark script machine
  use strict arg cage, name, mac, ip, vlan, words
  o = .directory~new; parse var words dom words; rest = words
  do n over .array~of("sysadmin", "account", "password", "script")
    at = rest~lower~wordPos(n); if at = 0 then iterate; if at = rest~words then raise syntax 93.900 array("virtual AD:" name":" n "needs a value")
    o[n] = rest~word(at + 1); rest = rest~delWord(at, 2)
  end
  if rest~caselessPos("Windows") = 0 then do; f = rest~caselessPos("Folder "); w = "Windows Server 2022 with Windows PowerShell 5.1."; if f = 0 then rest = rest w; else rest = rest~left(f - 1) || w rest~substr(f); end
  news = .array~new; dark = .true; script = ""; if o~hasIndex("script") then script = o["script"]
  self~init:super(cage, name, mac, ip, vlan, dom rest); machine = self~machine
  folder = cage~root(name)"-sql"; if SysIsFileDirectory(folder) then call tsqlRemoveTree folder; do i = 1 to folder~length; if folder~subChar(i) == "/" then call SysMkDir folder~left(i - 1); end
  service = .AdSqlService~new(self~client, self~nic, folder)
  if o~hasIndex("account") then do; p = ""; if o~hasIndex("password") then p = o["password"]; service~runAs(o["account"], p); end
  who = "Administrator"; if o~hasIndex("sysadmin") then who = o["sysadmin"]; parse var who "\" n; if n = "" then n = who
  self~sysadmin = service~flat"\"n
  machine~world~services["mssqlserver"] = .AdSqlSwitch~new(self)
  machine~powershell~addModule(.AdScTool~new(self~client, service))
::attribute sysadmin private
::method about; return "SQL Server of a domain"
/* the network stands: the service starts, and the script of the model runs */
::method ready
  expose service dark script machine
  self~ready:super; dark = .false
  id = service~idOf(self~sysadmin); if id = "" then raise syntax 93.900 array("virtual AD: the domain does not know" self~sysadmin", who is to be the sysadmin of" self~nic~name)
  service~rights~addLogin(self~sysadmin, id, .true)
  machine~world~services["mssqlserver"]~set("Status", "Running")
  self~lab~close; if script = "" then return
  s = .stream~new(script); if s~query("exists") = "" then raise syntax 93.900 array("virtual AD: there is no" script)
  text = s~charIn(1, s~chars); s~close
  who = .directory~new; who["name"] = self~sysadmin; who["ids"] = id; who["scheme"] = "NTLM"; who["address"] = "<local machine>"
  t = .AdSqlSession~new(service, who, "master", 50)
  do b over .AdSqlTools~batches(text)
    do a over t~run(b); if a~kind == "ERROR" then raise syntax 93.900 array("virtual AD:" script": Msg" a~fault~number || ":" a~fault~message); end
  end
  t~close
::method switched
  expose service news dark
  use strict arg on
  if dark | \var("service") then return "Stopped"
  if \on then do; service~stop; return "Stopped"; end
  if service~running then service~stop                                      /* Restart-Service */
  why = service~start; if why = "" then return "Running"
  news~append(why); return "Stopped"
::method power
  expose service dark wake
  use strict arg on
  if \on then do; service~crash; dark = .true; self~machine~world~services["mssqlserver"]~set("Status", "Stopped"); self~power:super(on); return; end
  self~power:super(on); wake = .true
/* the last thing when the power comes back: the cable is in again */
::method gatewayIs
  expose dark wake
  use strict arg g
  self~gatewayIs:super(g); if \var("wake") then return
  drop wake; dark = .false; s = self~machine~world~services["mssqlserver"]; if s~get("StartType") = "Automatic" then s~set("Status", "Running"); self~lab~close
::method do
  expose service news
  use strict arg line
  if line~strip~caselessEquals("errorlog") then out = service~log~makeString("L", "0a"x)
  else out = self~do:super(line)
  do n over news; out = out || "0a"x || n; end; news = .array~new
  return out
::method holds; expose service; return self~holds:super || "0a"x || service~string

/* sc.exe: what account a service runs as */
::class AdScTool public
::constant module_version "0.1-dev49"
::constant module_lastChanged "2026-12-31"
::method init; expose client service none; use strict arg client, service; none = .directory~new
::method cmdlets; expose none; return none
::method natives; return "sc"
::method display; return .nil
::method text; return .nil
::method runNative
  expose client service
  use strict arg shell, exe, words
  if words~items < 2 then shell~nm("sc without a verb and the name of a service")
  if \words[2]~caselessEquals("MSSQLSERVER") then shell~nm("sc for the service" words[2])
  verb = words[1]~lower; shell~exitOf(0)
  if verb = "qc" then return .array~of("[SC] QueryServiceConfig SUCCESS", "", "SERVICE_NAME: MSSQLSERVER", "        DISPLAY_NAME       : SQL Server (MSSQLSERVER)", "        SERVICE_START_NAME :" service~runsAs)
  if verb <> "config" then shell~nm("sc" words[1])
  if client~local~rules <> "" then do; shell~exitOf(5); return .array~of("[SC] OpenService FAILED 5:", "", "Access is denied."); end
  who = ""; password = ""; i = 3
  do while i <= words~items
    k = words[i]~lower; v = ""
    if k~right(1) = "=" & i < words~items then do; i = i + 1; v = words[i]; end; else parse value words[i] with k "=" v
    k = k~strip("T", "="); if k = "obj" then who = v; else if k = "password" then password = v; else shell~nm("sc config" k"=")
    i = i + 1
  end
  if who = "" then shell~nm("sc config without obj=")
  /* sc does not try the password: that comes when the service starts */
  if who~caselessPos("nt service\") = 1 then who = ""
  service~runAs(who, password); return .array~of("[SC] ChangeServiceConfig SUCCESS")

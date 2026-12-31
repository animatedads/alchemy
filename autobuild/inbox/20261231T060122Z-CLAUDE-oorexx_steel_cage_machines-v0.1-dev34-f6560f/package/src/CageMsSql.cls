/* CageMsSql.cls -- a SQL Server lookalike on the card of a machine, and its clients (v0.1-dev34).
 * Architecture: Tom Dyer ("an ms SQL server lookalike mode for .net apps ... for both .clr and emulated windows").
 * Coding: Claude (Fable 5.2), 2026-12-31, lane steel-cage-machines.
 * The server is Ganger, Tom Dyer's name for the lookalike ("as in doppelganger", 31 December 2026). Its package is still
 * called mssqlshim: its TdsServer (lane mssql-front; code Claude (Fable 5.2)) is used unchanged: NoSQLServer behind T-SQL and
 * TDS 7.4. Its serve method (a real socket) is not called: each line that a machine opens over the cage's switch gets a
 * CageSocket, and the server's own client method works on it. The client is mssqlshim's TdsClient with its line put on the card.
 *
 *   front = .MsSqlFront~new(machine, folder)          port 1433; folder is a real folder: the databases are kept there
 *   front~server~logins = aDirectory                   name -> password; without it every name is taken (mssqlshim says so)
 *   front~stop
 *   .SqlCmd~install(machine)                           sqlcmd on a Windows, Linux, Apple or AIX machine
 *   .SqlServerModule~install(machine)                  Invoke-Sqlcmd in the PowerShell of a Windows machine
 * In a drawing:   uses CageMsSqlServer.cls   then a line   mssql NAME ip vlan N port P [words]   (that file is beside this one)
 *
 * Needs on the path of ooRexx: mssqlshim (src), NoSQLServer, alchemy_objects, oorexx_crypto, runtime_reference,
 * oorexx_foreign_runtime (rexx), as mssqlshim's own integration.json names them.
 * No real sqlcmd and no SQL Server was beside this: the words and the widths of sqlcmd are from general knowledge.
 */
::requires "CageMachine.cls"
::requires "CageSql.cls"
::requires "TdsServer.cls"
::requires "TdsClient.cls"

/* ------------------------------------------------------------------ the server on a card */
::class MsSqlFront public
::constant module_version "0.1-dev34"
::constant module_lastChanged "2026-12-31"
::attribute server         /* mssqlshim's TdsServer; server~house is the database house, server~logins the accounts */
::attribute port

::method init
  expose machine sockets
  use strict arg machine, folder, port = 1433
  self~port = port
  sockets = .table~new
  self~server = .TdsServer~new(folder, machine~host~ipAddress, port)
  self~server~quiet = .true
  ignore = machine~host~listen(port, self)
  machine~room~addService(self)

::method stop
  expose machine sockets
  ignore = machine~host~unlisten(self~port)
  do s over sockets~allItems; s~peerClosed; end
  machine~room~removeService(self)

/* ---- the listener of the card */
::method onConnect
  expose sockets
  use arg conn
  s = .CageSocket~new
  sockets[conn] = s
  self~server~start("client", s)                   /* the server's own work for one line, on an activity of its own */
  return "ok"

::method onData
  expose sockets
  use arg conn, bytes
  s = sockets~at(conn)
  if s \== .nil then s~feed(bytes)
  return "ok"

::method onPeerClose
  expose sockets
  use arg conn
  s = sockets~at(conn)
  if s \== .nil then s~peerClosed
  return "ok"

::method onClose
  expose sockets
  use arg conn
  s = sockets~at(conn)
  if s \== .nil then do; s~peerClosed; sockets~remove(conn); end
  return "ok"

/* what the server wrote goes onto the switch; called by the activity that owns the switch */
::method pump
  expose machine sockets
  do conn over sockets~allIndexes
    s = sockets[conn]
    bytes = s~takeOut
    if bytes \== "" then ignore = machine~host~tcpSendData(conn, bytes)
    if s~serverClosed, conn~state == "ESTABLISHED" then ignore = machine~host~tcpClose(conn)
  end
  ignore = machine~host~advanceTick

/* ------------------------------------------------------------------ the client's line over the card */
/* mssqlshim's TdsClient speaks; this class gives it a line over the card of a machine in place of a real socket.
   c = .CageTdsClient~new(machine); why = c~connect(target, port)   "" | "unknown" | "refused" | "timeout"
   then login, query, execute, begin, commit, rollback and close, as TdsClient has them. */
::class CageTdsClient public subclass TdsClient
::constant module_version "0.1-dev34"
::constant module_lastChanged "2026-12-31"
::method init
  expose machine conn box
  use strict arg machine
  conn = .nil; box = .nil

::method connect
  expose machine conn box
  use strict arg target, port
  host = machine~host
  ip = host~resolveName(target)
  if ip~left(1) == "%" then return "unknown"
  box = .ByteBox~new
  conn = host~connect("", ip, port, , box)
  if conn~isA(.String) then do; conn = .nil; return "timeout"; end
  do 25 while conn~state == "SYN-SENT"; ignore = host~advanceTick; end
  if conn~state \== "ESTABLISHED" then do
    why = "timeout"; if conn~closeReason == "reset by peer" then why = "refused"
    conn = .nil; return why
  end
  return ""

::method close
  expose machine conn
  if conn == .nil then return
  host = machine~host
  ignore = host~tcpClose(conn)
  do 4; ignore = host~advanceTick; machine~room~pump; end
  conn = .nil

/* the two methods of TdsClient that touch its socket */
::method send
  expose machine conn
  use arg type, data
  if conn == .nil then raise syntax 93.900 array("TdsClient: the line is broken")
  ignore = machine~host~tcpSendData(conn, .TdsWire~packets(type, data, 4096))
  ignore = machine~host~advanceTick

::method exact
  expose machine box
  use arg n
  host = machine~host
  do try = 1 to 6000
    if box~data~length >= n then do
      part = box~data~left(n); box~data = box~data~substr(n + 1)
      return part
    end
    if box~closed then leave
    machine~room~pump
    ignore = host~advanceTick
    if try > 3 then call SysSleep 0.002            /* the server works on its own activity */
  end
  raise syntax 93.900 array("TdsClient: the server closed the line")

/* ------------------------------------------------------------------ sqlcmd */
/* sqlcmd -S server[,port] -U name [-P password] [-d database] -Q "batch" [-h -1] [-W] [-s x] [-b] [-C] [-l n] [-t n]
   One batch (-Q) and out. Not modelled, and said: no -Q (a prompt), -i and -o files, -E and no -U (a login by the Windows
   account: mssqlshim has none), -N (TLS: mssqlshim has none), server\instance. */
::class SqlCmd public
::constant module_version "0.1-dev34"
::constant module_lastChanged "2026-12-31"
::method install class
  use strict arg machine
  machine~addTool("sqlcmd", self~new(machine))
::method init
  expose machine
  use strict arg machine

/* a Windows machine: a program of its PowerShell */
::method runNative
  expose machine
  use strict arg shell, words
  r = self~work(words)
  if r["refused"] \== "" then shell~nm("sqlcmd:" r["refused"])
  shell~exitOf(r["status"])
  t = r["out"]; if t~right(1) == "0a"x then t = t~left(t~length - 1)
  if t == "" then return .array~new
  return t~makeArray("0a"x)

/* a Linux, Apple or AIX machine: a tool of the shell */
::method run
  expose machine
  use strict arg door, exec, argv, io
  words = .array~new
  do i = 2 to argv~items; words~append(argv[i]); end
  r = self~work(words)
  if r["refused"] \== "" then return door~refuse(exec, argv, io)
  io[1]~write(r["out"])
  return r["status"]

/* -> a Directory: refused ("" or what is not modelled), out, status */
::method work
  expose machine
  use strict arg words
  d = .directory~new; d["refused"] = ""; d["out"] = ""; d["status"] = 0
  nl = "0a"x
  server = ""; user = ""; password = ""; database = ""; query = .nil; heads = .true; trim = .false; sep = " "; stopOnError = .false
  i = 1
  do while i <= words~items
    a = words[i]; i = i + 1
    k = a~left(2)
    if a~left(1) \== "-" & a~left(1) \== "/" then do; d["refused"] = "the word" a; return d; end
    if a~left(1) == "/" then k = "-" || a~substr(2, 1)
    if wordpos(k, "-W -b -C -E -N -X -I -r -e") > 0 & a~length = 2 then do
      select case k
        when "-W" then trim = .true
        when "-b" then stopOnError = .true
        when "-E" then do; d["refused"] = "-E, a login by the Windows account (Ganger, the lookalike, has no such login yet; give -U)"; return d; end
        when "-N" then do; d["refused"] = "-N, an encrypted line (Ganger, the lookalike, has no TLS)"; return d; end
        otherwise nop                               /* -C trust the certificate, -X, -I, -r, -e: nothing to do here */
      end
      iterate
    end
    if wordpos(k, "-S -U -P -d -Q -q -h -s -l -t -i -o -H") = 0 then do; d["refused"] = "the option" a; return d; end
    v = a~substr(3)
    if v == "" then do
      if i > words~items then do
        d["out"] = "Sqlcmd: '" || a || "': Missing argument. Enter '-?' for help." || nl; d["status"] = 1; return d
      end
      v = words[i]; i = i + 1
    end
    select case k
      when "-S" then server = v
      when "-U" then user = v
      when "-P" then password = v
      when "-d" then database = v
      when "-Q" then query = v
      when "-h" then do
        if v \== "-1" then do; d["refused"] = "-h" v "(only -h -1, no headers)"; return d; end
        heads = .false
      end
      when "-s" then sep = v
      when "-q" then do; d["refused"] = "-q (it stays at a prompt of sqlcmd)"; return d; end
      when "-i" then do; d["refused"] = "-i, statements from a file"; return d; end
      when "-o" then do; d["refused"] = "-o, the answer to a file (use > of the shell)"; return d; end
      otherwise nop                                 /* -l and -t are times to wait; -H the name of the workstation */
    end
  end
  if query == .nil then do; d["refused"] = "no -Q (a prompt of sqlcmd)"; return d; end
  if user == "" then do; d["refused"] = "no -U, a login by the Windows account (Ganger, the lookalike, has no such login yet)"; return d; end
  if server == "" then do; d["refused"] = "no -S (a SQL Server on this machine itself)"; return d; end
  target = server; port = 1433
  if target~caselessAbbrev("tcp:") then target = target~substr(5)
  if target~pos(",") > 0 then parse var target target "," port
  if target~pos("\") > 0 then do; d["refused"] = "a named instance (" || server || ")"; return d; end
  if \port~datatype("W") then do; d["refused"] = "the port" port; return d; end
  if target~words > 1 then do
    /* -S host,1444 without quotes: PowerShell makes two words of it, and sqlcmd does not know the second */
    d["out"] = "Sqlcmd: '" || target~word(2) || "': Unexpected argument. Enter '-?' for help." || nl; d["status"] = 1; return d
  end
  odbc = "Sqlcmd: Error: Microsoft ODBC Driver 17 for SQL Server : "
  c = .CageTdsClient~new(machine)
  why = c~connect(target, port)
  if why \== "" then do
    first = "TCP Provider: No connection could be made because the target machine actively refused it."
    if why == "unknown" then first = "TCP Provider: No such host is known."
    if why == "timeout" then first = "TCP Provider: A connection attempt failed because the connected party did not properly respond after a period of time, or established connection failed because connected host has failed to respond."
    if machine~kind \== "windows" then do
      first = "TCP Provider: Error code 0x2749"; if why == "unknown" then first = "TCP Provider: Error code 0x2AF9"; if why == "timeout" then first = "TCP Provider: Error code 0x2746"
    end
    d["out"] = odbc || first || nl || "." || nl || odbc || "Login timeout expired." || nl || odbc || "A network-related or instance-specific error has occurred while establishing a connection to SQL Server. Server is not found or not accessible. Check if instance name is correct and if SQL Server is configured to allow remote connections. For more information see SQL Server Books Online.." || nl
    d["status"] = 1; return d
  end
  r = self~ask(c, user, password, database, query)
  if r == .nil then do
    d["out"] = odbc || "TCP Provider: An existing connection was forcibly closed by the remote host." || nl || "." || nl || odbc || "Communication link failure." || nl
    d["status"] = 1; return d
  end
  if \c~loggedIn then do
    t = ""
    do e over r~errors; t = t || odbc || e~message || "." || nl; end
    d["out"] = t; d["status"] = 1; return d
  end
  /* the name of the server in a message is the server's own name, as SQL Server gives it; when the room does not know the
     machine at that address, the name that was typed */
  serverName = target~upper
  there = machine~room~byIp(machine~host~resolveName(target))
  if there \== .nil then serverName = there~host~name~upper
  d["out"] = .SqlCmd~show(r, serverName, heads, trim, sep)
  if stopOnError, \r~ok then d["status"] = 1
  return d

/* login and one batch -> the reply (of the login when that failed), or .nil when the line broke. Only the talk with the
   server is under the trap: a fault in this package's own code must not look like a broken line. */
::method ask
  use strict arg c, user, password, database, query
  signal on syntax name lineLost
  r = c~login(user, password, database, "SQLCMD")
  if r~ok then r = c~query(query)
  c~close
  return r
lineLost:
  if condition("O")~message~pos("TdsClient:") = 0 then raise propagate
  return .nil

/* the answer of a batch as sqlcmd writes it. The order: what the server says first (messages), the tables with their
   "(N rows affected)", the other counts, the errors. mssqlshim's client gives tables, counts and errors as three lists, so a
   count is put under the next table that has as many rows; any other count stands alone. */
::method show class
  use strict arg r, serverName, heads, trim, sep
  nl = "0a"x; t = ""
  do m over r~infos; t = t || m~message || nl; end
  next = 1
  do count over r~counts
    if next <= r~results~items then do
      if r~results[next]["rows"]~items = count then do
        t = t || self~table(r~results[next], heads, trim, sep) || nl || "(" || count "rows affected)" || nl
        next = next + 1; iterate
      end
    end
    t = t || nl || "(" || count "rows affected)" || nl
  end
  do while next <= r~results~items
    t = t || self~table(r~results[next], heads, trim, sep) || nl || "(" || r~results[next]["rows"]~items "rows affected)" || nl
    next = next + 1
  end
  do e over r~errors
    t = t || "Msg" e~number || ", Level" e~severity || ", State" e~state || ", Server" serverName || ", Line 1" || nl || e~message || nl
  end
  return t

/* how wide sqlcmd makes a column of a type, and whether its values stand right */
::method width class
  use strict arg col
  select case col~type
    when "INT" then w = 11
    when "BIGINT" then w = 20
    when "SMALLINT" then w = 6
    when "TINYINT" then w = 3
    when "BIT" then w = 1
    when "DECIMAL" then w = col~precision + 2
    when "MONEY" then w = 21
    when "FLOAT" then w = 24
    when "DATETIME" then w = 23
    when "DATETIME2" then w = 38
    when "DATETIMEOFFSET" then w = 45
    when "DATE" then w = 16
    when "TIME" then w = 16
    when "UNIQUEIDENTIFIER" then w = 36
    otherwise do
      w = col~length; if w < 1 | w > 256 then w = 256
    end
  end
  return max(w, col~name~length)

::method table class
  use strict arg answer, heads, trim, sep
  nl = "0a"x; cols = answer["columns"]; t = ""
  right = "INT BIGINT SMALLINT TINYINT BIT DECIMAL MONEY FLOAT"
  w = .array~new
  do i = 1 to cols~items; w[i] = self~width(cols[i]); end
  if heads then do
    a = ""; b = ""
    do i = 1 to cols~items
      name = cols[i]~name
      if i > 1 then do; a = a || sep; b = b || sep; end
      if trim then do; a = a || name; b = b || copies("-", max(name~length, 1)); end
      else do; a = a || name~left(w[i]); b = b || copies("-", w[i]); end
    end
    t = a || nl || b || nl
  end
  do row over answer["rows"]
    line = ""
    do i = 1 to cols~items
      v = row[i]; if v == .nil then v = "NULL"
      if i > 1 then line = line || sep
      select
        when trim then line = line || v~strip
        when wordpos(cols[i]~type, right) > 0 then line = line || v~right(max(w[i], v~length))
        otherwise line = line || v~left(max(w[i], v~length))
      end
    end
    t = t || line || nl
  end
  return t

/* ------------------------------------------------------------------ Invoke-Sqlcmd */
/* The cmdlet of the PowerShell module SqlServer, on a Windows machine:
     Invoke-Sqlcmd -ServerInstance SRV[,port] -Username u [-Password p] [-Database d] -Query "batch"
   Each row is an object with the columns as properties. An error of SQL Server ends the command as PowerShell's error.
   Not modelled, and said: no -Username (a login by the Windows account), -Credential, -InputFile, -ConnectionString,
   -Variable, -OutputAs, -Encrypt. */
::class SqlServerModule public
::constant module_version "0.1-dev34"
::constant module_lastChanged "2026-12-31"
::method install class
  use strict arg machine
  if machine~kind \== "windows" then raise syntax 93.900 array("SqlServerModule: Invoke-Sqlcmd is put on a Windows machine (its PowerShell)")
  machine~powershell~addModule(self~new(machine))
::method init
  expose machine
  use strict arg machine
::method cmdlets
  expose table
  if var("TABLE") then return table
  table = .directory~new
  table["invoke-sqlcmd"] = "query serverinstance database username password credential inputfile connectionstring variable outputas encrypt trustservercertificate! querytimeout connectiontimeout hostname"
  return table

::method run
  expose machine
  use strict arg shell, name, b
  do k over .array~of("credential", "inputfile", "connectionstring", "variable", "outputas", "encrypt")
    if b["named"]~hasIndex(k) then shell~nm("Invoke-Sqlcmd -" || k)
  end
  q = shell~p(b, "query", 1)
  if q == .nil then shell~nm("Invoke-Sqlcmd without -Query")
  s = b["named"]~at("serverinstance")
  if s == .nil then shell~nm("Invoke-Sqlcmd without -ServerInstance (a SQL Server on this machine itself)")
  u = b["named"]~at("username")
  if u == .nil then shell~nm("Invoke-Sqlcmd without -Username, a login by the Windows account (Ganger, the lookalike, has no such login yet)")
  target = shell~str(s); port = 1433; password = ""; database = ""
  if target~pos(",") > 0 then parse var target target "," port
  if target~pos("\") > 0 then shell~nm("a named instance (" || shell~str(s) || ")")
  v = b["named"]~at("password"); if v \== .nil then password = shell~str(v)
  v = b["named"]~at("database"); if v \== .nil then database = shell~str(v)
  c = .CageTdsClient~new(machine)
  why = c~connect(target, port)
  if why \== "" then shell~perr("Invoke-Sqlcmd: A network-related or instance-specific error occurred while establishing a connection to SQL Server. The server was not found or was not accessible. Verify that the instance name is correct and that SQL Server is configured to allow remote connections. (provider: TCP Provider, error: 0 - No connection could be made because the target machine actively refused it.)")
  r = self~ask(shell, c, shell~str(u), password, database, shell~str(q))
  if \r~ok then do
    e = r~errors[1]
    shell~perr("Invoke-Sqlcmd:" e~message || "0a"x || " Msg" e~number || ", Level" e~severity || ", State" e~state || ", Procedure , Line 1.")
  end
  out = .array~new
  numbers = "INT BIGINT SMALLINT TINYINT DECIMAL MONEY FLOAT"
  do answer over r~results
    cols = answer["columns"]
    do row over answer["rows"]
      o = .PsObj~new("custom")
      do i = 1 to cols~items
        v = row[i]; name = cols[i]~name; if name == "" then name = "Column" || i
        select
          when v == .nil then o~set(name, .PsNull)
          when cols[i]~type == "BIT" then do; if v = 1 then o~set(name, .PsTrue); else o~set(name, .PsFalse); end
          when wordpos(cols[i]~type, numbers) > 0 & v~datatype("N") then o~set(name, .PsN~new(v))
          otherwise o~set(name, v)
        end
      end
      out~append(o)
    end
  end
  return out

/* login and one batch; a line that breaks is PowerShell's error */
::method ask
  use strict arg shell, c, user, password, database, query
  signal on syntax name lost
  r = c~login(user, password, database, "SQLPS")
  if r~ok then r = c~query(query)
  c~close
  return r
lost:
  if condition("O")~message~pos("TdsClient:") = 0 then raise propagate
  shell~perr("Invoke-Sqlcmd: A transport-level error has occurred when receiving results from the server. (provider: TCP Provider, error: 0 - An existing connection was forcibly closed by the remote host.)")

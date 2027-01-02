/* TdsServer.cls - a server that programs written for Microsoft SQL Server can talk to, over TDS 7.4.
 * Part of mssqlshim.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 31 December 2026.
 *
 *   server = .TdsServer~new(root, "127.0.0.1", 1433);  server~serve          -- serve does not return until stop
 *
 * There is no TLS: the server says so at the first step, and a client that insists on encryption ends the line.
 * v0.1-dev4: what a real .NET client needs (found by lane rexxmas-dotnet with System.Data.SqlClient 4.8.6 and
 * Microsoft.Data.SqlClient 5.2.2): the collation at login, fixed types for NOT NULL columns, statements by handle.
 * server~logins is .nil (every name and password is taken) or a Directory of name -> password. */
::requires "socket.cls"
::requires "TdsWire.cls"
::requires "TSqlDialect.cls"

::class TdsServer public
::attribute house get
::attribute logins
::attribute host get
::attribute port get
::attribute quiet
::attribute name                                         /* said in every error and message; "MSSQLSHIM" until it is set */
::method init
  expose house host port logins running listener next quiet name
  use arg root, host = "127.0.0.1", port = 1433
  name = "MSSQLSHIM"
  house = .TSqlHouse~new(root)
  logins = .nil; running = .false; listener = .nil; next = 50; quiet = .false

::method serve unguarded
  expose host port running listener quiet
  l = .Socket~new
  l~setOption("SO_REUSEADDR", 1)
  if l~bind(.InetAddress~new(host, port)) < 0 then raise syntax 93.900 array("mssqlshim: cannot bind" host || ":" || port "errno" l~errno)
  if l~listen(64) < 0 then raise syntax 93.900 array("mssqlshim: cannot listen, errno" l~errno)
  listener = l
  running = .true
  if \quiet then say "Ganger: mssqlshim, a SQL Server lookalike, listens on" host || ":" || port
  do while running
    client = l~accept
    if client == .nil then leave
    if \running then do; client~close; leave; end
    self~start("client", client)
  end
  l~close

::method stop unguarded
  expose running listener host port
  running = .false
  /* wake the accept */
  s = .Socket~new
  ignore = s~connect(.InetAddress~new(host, port))
  s~close

::method spid
  expose next
  next += 1
  return next

::method client unguarded
  use arg socket
  c = .TdsConnection~new(self, socket)
  c~run

::class TdsConnection
::method init
  expose server socket session packet spid descriptor prepared handles home renewed
  home = "master"; renewed = .false
  use arg server, socket
  session = .nil; packet = 4096; spid = server~spid; descriptor = 0; prepared = .directory~new; handles = 0

::method run
  expose socket session
  self~loop
  if session \== .nil then session~close
  socket~close

::method loop
  expose socket session home renewed prepared descriptor
  signal on syntax
  do forever
    m = self~message
    if m == .nil then return
    type = m[1]; data = m[2]
    /* RESETCONNECTION: the client took this line from its pool; the message that carries it runs on a line like new (v0.1-dev23) */
    if m[3] > 0 & session \== .nil then do; session~reset(home, m[3] = 2); prepared = .directory~new; if m[3] = 1 then descriptor = 0; renewed = .true; end
    select
      when type = 18 then self~prelogin(data)
      when type = 16 then do
        if \self~login(data) then return
      end
      when session == .nil then return
      when type = 1 then self~sqlBatch(data)
      when type = 3 then self~rpc(data)
      when type = 14 then self~transactionManager(data)
      when type = 6 then self~send(self~done(32, 0, 0))                /* attention: acknowledged */
      otherwise self~send(self~error(.TSqlFault~new(50000, 16, "Not supported by this server: the TDS message type" type || ".")) || self~done(2, 0, 0))
    end
  end
syntax:
  return                                                 /* a broken line or a message that cannot be read: the line ends */

/* Is there something to read, or is the client gone?  A batch is running then: a client sends only its wish to stop (v0.1-dev24). */
::method wanted
  expose socket
  if \socket~hasMethod("select") then return .false
  n = socket~select(.array~of(socket), .array~new, .array~new, 0); return n \== 0

/* One whole message: (type, data).  .nil when the line is closed. */
::method message
  expose socket
  data = .MutableBuffer~new; fresh = .nil
  do forever
    head = self~exact(8)
    if head == .nil then return .nil
    type = head~subChar(1)~c2d
    last = head~subChar(2)~c2d // 2 = 1
    if fresh == .nil then do; bits = head~subChar(2)~c2d; fresh = 0; if bits % 8 // 2 = 1 then fresh = 1; else if bits % 16 // 2 = 1 then fresh = 2; end      /* 2: an open transaction stays */
    len = head~subChar(3)~c2d * 256 + head~subChar(4)~c2d
    if len < 8 then return .nil
    if len > 8 then do
      body = self~exact(len - 8)
      if body == .nil then return .nil
      data~append(body)
    end
    if last then return .array~of(type, data~string, fresh)
  end

::method exact
  expose socket
  use arg n
  got = .MutableBuffer~new
  do while got~length < n
    part = socket~recv(n - got~length)
    if part == .nil then return .nil
    if part~length = 0 then return .nil
    got~append(part)
  end
  return got~string

::method send
  expose socket packet renewed
  use arg tokens, type = 4
  if renewed then do; renewed = .false; tokens = "E30300120000"~x2c || tokens; end        /* ENVCHANGE 18: done */
  bytes = .TdsWire~packets(type, tokens, packet)
  at = 1
  do while at <= bytes~length
    n = socket~send(bytes~substr(at))
    if n <= 0 then raise syntax 93.900 array("TDS: the line is broken")
    at += n
  end

/* ---- the first step: what both sides can do ---- */
::method prelogin
  use arg data
  /* VERSION 15.0.2000.5, ENCRYPTION 2 (not supported), INSTOPT 0, THREADID none, MARS 0 */
  options = .array~of(.array~of(0, "0F0007D00000"~x2c), .array~of(1, "02"~x2c), .array~of(2, "00"~x2c), .array~of(3, ""), .array~of(4, "00"~x2c))
  head = ""; body = ""
  offset = options~items * 5 + 1
  do o over options
    head ||= d2c(o[1]) || d2c(offset % 256) || d2c(offset // 256) || d2c(o[2]~length % 256) || d2c(o[2]~length // 256)
    body ||= o[2]
    offset += o[2]~length
  end
  self~send(head || "FF"~x2c || body)

/* ---- LOGIN7 ---- */
::method login
  expose home server session packet spid
  use arg data
  r = .TdsReader~new(data)
  total = r~number(4); tds = r~number(4); wanted = r~number(4)
  r~bytes(24)
  fields = .directory~new
  do name over .array~of("host", "user", "password", "app", "server", "unused", "library", "language", "database")
    offset = r~number(2); count = r~number(2)
    fields[name] = data~substr(offset + 1, count * 2)
  end
  user = .TdsWire~utf8(fields["user"])
  database = .TdsWire~utf8(fields["database"])
  password = ""
  do i = 1 to fields["password"]~length
    b = bitxor(fields["password"]~subChar(i), "A5"~x2c)~c2d
    password ||= d2c((b // 16) * 16 + b % 16)
  end
  password = .TdsWire~utf8(password)
  /* A Windows login: the flag fIntSecurity is set and no name stands beside it.  This server is in no domain, so it
     trusts no token: refused, as SQL Server refuses it (v0.1-dev16; before, it was let in as sa).  A subclass that
     has looked at the token itself calls this method with the name of the person put into the message. */
  if bitand(data~subChar(26), "80"x) == "80"x & user == "" then do
    self~send(self~error(.TSqlFault~new(18452, 14, "Login failed. The login is from an untrusted domain and cannot be used with Integrated authentication.")) || self~done(2, 0, 0))
    return .false
  end
  known = server~logins
  if known \== .nil then do
    if \known~hasIndex(user) then okay = .false
    else okay = known[user] == password
    if \okay then do
      self~send(self~error(.TSqlFault~new(18456, 14, "Login failed for user '" || user || "'.")) || self~done(2, 0, 0))
      return .false
    end
  end
  if user == "" then user = "sa"
  if database \== "" then if \server~house~exists(database) then do
    self~send(self~error(.TSqlFault~new(4060, 11, 'Cannot open database "' || database || '" requested by the login. The login failed.')) || self~error(.TSqlFault~new(18456, 14, "Login failed for user '" || user || "'.")) || self~done(2, 0, 0))
    return .false
  end
  if database == "" then database = "master"
  session = .TSqlSession~new(server~house, user, database); home = session~database; session~watcher = self
  session~spid = spid
  session~host = .TdsWire~utf8(fields["host"])
  if wanted >= 512 & wanted <= 32767 then packet = min(wanted, 8000)
  out = self~envChange(1, session~database, "master")
  out ||= self~envBytes(7, .TdsWire~collation, "")       /* the collation: Microsoft's client needs it before it can send a text parameter (REQ-00017501) */
  out ||= self~info(5701, "Changed database context to '" || session~database || "'.")
  out ||= self~envChange(2, "us_english", "")
  out ||= self~info(5703, "Changed language setting to us_english.")
  out ||= self~envChange(4, packet, 4096)
  name = .TdsWire~bVarchar("Microsoft SQL Server")
  ack = "01"~x2c || "74000004"~x2c || name || "0F0007D0"~x2c
  out ||= "AD"~x2c || .TdsWire~le(ack~length, 2) || ack
  out ||= self~done(0, 0, 0)
  self~send(out)
  return .true

/* ---- tokens ---- */
::method envChange
  use arg type, new, old
  body = d2c(type) || .TdsWire~bVarchar(new) || .TdsWire~bVarchar(old)
  return "E3"~x2c || .TdsWire~le(body~length, 2) || body

::method envBytes
  use arg type, new, old
  body = d2c(type) || d2c(new~length) || new || d2c(old~length) || old
  return "E3"~x2c || .TdsWire~le(body~length, 2) || body

::method error
  use arg fault, token = "AA"
  body = .TdsWire~le(fault~number, 4) || d2c(fault~state) || d2c(fault~class) || .TdsWire~usVarchar(fault~message) || .TdsWire~bVarchar(self~serverName) || .TdsWire~bVarchar("") || .TdsWire~le(fault~line, 4)
  return x2c(token) || .TdsWire~le(body~length, 2) || body

/* The name of the server in an error and in the login answer.  A cage gives its machine's name: server~name = "SQL1". */
::method serverName
  expose server
  return server~name

::method info
  use arg number, message
  return self~error(.TSqlFault~new(number, 0, message), "AB")

::method done
  use arg status, command, count, token = "FD"
  return x2c(token) || .TdsWire~le(status, 2) || .TdsWire~le(command, 2) || .TdsWire~le(count, 8)

/* The answers of a batch as tokens.  final is the token of the last DONE: FD for a batch, FE inside a procedure. */
::method tokens
  use arg answers, inProc = .false
  out = .MutableBuffer~new
  failed = .false
  doneToken = "FD"; if inProc then doneToken = "FF"
  n = answers~items
  do i = 1 to n
    a = answers[i]
    more = 1                                             /* in a batch every DONE but the last says: more comes */
    if i = n & \inProc then more = 0
    select
      when a~kind == "ROWS" then do
        out~append("81"~x2c || .TdsWire~le(a~columns~items, 2))
        fixed = .array~new(a~columns~items)
        do c = 1 to a~columns~items
          l = a~columns[c]
          nullable = l~nullable
          if \nullable then do row over a~rows           /* a NOT NULL column can still come as NULL, out of an outer join */
            if row[c] == .nil then do; nullable = .true; leave; end
          end
          fixed[c] = \nullable & .TdsWire~hasFixed(l~type)
          flags = 8; if nullable then flags += 1
          if l~identity then flags = 16 + nullable
          out~append(.TdsWire~le(0, 4) || .TdsWire~le(flags, 2) || .TdsWire~typeInfo(l, fixed[c]) || .TdsWire~bVarchar(l~name))
        end
        do row over a~rows
          out~append("D1"~x2c)
          do c = 1 to a~columns~items
            out~append(.TdsWire~value(a~columns[c], row[c], fixed[c]))
          end
        end
        if a~count == .nil then out~append(self~done(more, 193, 0, doneToken))       /* SET NOCOUNT ON */
        else out~append(self~done(16 + more, 193, a~rows~items, doneToken))
      end
      when a~kind == "DONE" then do
        command = 0
        if a~word == "INSERT" then command = 195; else if a~word == "UPDATE" then command = 197; else if a~word == "DELETE" then command = 196; else if a~word == "SELECT" then command = 193
        if a~count == .nil then out~append(self~done(more, command, 0, doneToken))
        else out~append(self~done(16 + more, command, a~count, doneToken))
      end
      when a~kind == "ERROR" then do
        out~append(self~error(a~fault))
        failed = .true
        out~append(self~done(2 + more, 0, 0, doneToken))
      end
      otherwise out~append(self~error(a~fault, "AB"))
    end
  end
  if n = 0 & \inProc then out~append(self~done(0, 0, 0))
  else if \inProc then do
    last = answers[n]
    if last~kind == "INFO" then out~append(self~done(0, 0, 0))
  end
  return out~string

/* ---- a batch of SQL ---- */
::method allHeaders
  use arg r
  total = r~number(4)
  if total >= 4 then r~bytes(total - 4)

::method sqlBatch
  expose session
  use arg data
  r = .TdsReader~new(data)
  self~allHeaders(r)
  text = .TdsWire~utf8(r~rest)
  before = session~database
  answers = session~run(text)
  out = self~tokens(answers)
  if session~database \== before then out = self~envChange(1, session~database, before) || out
  self~send(out)

/* ---- a call of a procedure.  sp_executesql is the one that programs use for every statement with parameters. ---- */
::method rpc
  expose session
  use arg data
  r = .TdsReader~new(data)
  self~allHeaders(r)
  n = r~number(2)
  if n = 65535 then do
    id = r~number(2)
    name = "#" || id
    if id = 10 then name = "sp_executesql"
    else if id = 11 then name = "sp_prepare"
    else if id = 12 then name = "sp_execute"
    else if id = 13 then name = "sp_prepexec"
    else if id = 15 then name = "sp_unprepare"
  end
  else name = .TdsWire~utf8(r~bytes(n * 2))
  r~bytes(2)
  values = .array~new; names = .array~new
  problem = self~readParameters(r, names, values)
  if problem \== "" then do                              /* the message is read whole: the line can go on (v0.1-dev15) */
    self~send(self~error(.TSqlFault~new(50000, 16, "Not supported by this server:" problem)) || self~done(2, 0, 0, "FE"))
    return
  end
  lower = name~lower
  if wordPos(lower, "sp_prepare sp_prepexec sp_execute sp_unprepare") > 0 then do
    self~byHandle(lower, names, values)
    return
  end
  /* a system procedure called by its name (CommandType.StoredProcedure), v0.1-dev10 */
  bare = lower~substr(lower~lastPos(".") + 1)
  if .TSqlProcedures~known(bare) then do
    parameters = .directory~new
    items = .array~new
    do i = 1 to values~items
      given = "@__p" || i
      parameters[given] = values[i]
      if names[i] == "" then items~append(given)
      else items~append(names[i] "=" given)
    end
    self~answerProcedure(session~run("EXEC" bare items~makeString("L", ", "), parameters))
    return
  end
  if lower \== "sp_executesql" then do
    self~send(self~error(.TSqlFault~new(2812, 16, "Could not find stored procedure '" || name || "'.")) || self~done(2, 0, 0, "FE"))
    return
  end
  if values~items = 0 then do
    self~send(self~error(.TSqlFault~new(201, 16, "Procedure or function 'sp_executesql' expects parameter '@statement', which was not supplied.")) || self~done(2, 0, 0, "FE"))
    return
  end
  text = values[1]~value
  if text == .nil then text = ""
  declarations = ""
  if values~items >= 2 then if values[2]~value \== .nil then declarations = values[2]~value
  parameters = self~bind(declarations, text, names, values, 3)
  if parameters~isA(.TSqlFault) then self~send(self~error(parameters) || "79"~x2c || .TdsWire~le(0, 4) || self~done(2, 0, 0, "FE"))
  else self~answerProcedure(session~run(text, parameters, .true))

/* The parameters of a call.  Gives "" or the reason why one of them cannot be taken. */
::method readParameters private
  use arg r, names, values
  signal on syntax
  do while r~more
    pname = r~bVarchar
    status = r~byte
    t = r~typeInfo
    v = r~value(t)
    if t~type == "VARBINARY" & v \== .nil then return "a parameter with bytes (VARBINARY, IMAGE):" pname
    names~append(pname)
    if status % 2 // 2 = 1 then values~append(.nil)      /* "use the default": what a client sends for a value it was not given */
    else values~append(.TSqlTyped~new(v, wordPos(t~type, "NVARCHAR VARCHAR DATETIME DATETIME2 DATETIMEOFFSET DATE TIME UNIQUEIDENTIFIER") > 0))
  end
  return ""
syntax:
  why = condition("O")~additional
  if why \== .nil then if why~items > 0 then return "a parameter of this call:" why[1]~string
  return "a parameter of this call."

/* The values of a call put to the names and types of "@a int, @b nvarchar(20)".  A Directory, or fault 8178. */
::method bind private
  use arg declarations, text, names, values, first
  parameters = .directory~new
  declared = .array~new
  types = .directory~new
  if declarations~strip \== "" then do d over .TSqlText~split(declarations)
    if d = "" then iterate
    declared~append(d~word(1))
    types[d~word(1)~upper] = d~subWord(2)
  end
  do i = first to values~items
    pname = names[i]
    if pname == "" then pname = declared[i - first + 1]
    if pname == .nil then iterate
    v = values[i]
    if v == .nil then iterate
    if types~hasIndex(pname~upper) then v~declare(types[pname~upper])
    parameters[pname~upper] = v
  end
  do pname over declared
    if parameters~hasIndex(pname~upper) | types[pname~upper]~pos("=") > 0 then iterate
    return .TSqlFault~new(8178, 16, "The parameterized query '" || ("(" || declarations || ")" || text)~left(64)~strip("T") || "' expects the parameter '" || pname || "', which was not supplied.")
  end
  return parameters

::method answerProcedure private
  use arg answers
  out = self~tokens(answers, .true)
  failed = .false
  do a over answers; if a~kind == "ERROR" then failed = .true; end
  out ||= "79"~x2c || .TdsWire~le(0, 4)
  status = 0; if failed then status = 2
  out ||= self~done(status, 0, 0, "FE")
  self~send(out)

/* ---- prepared statements by handle: what SqlCommand.Prepare, ODBC and JDBC send ----
   sp_prepare  (handle OUTPUT, declarations, statement)            keeps the statement, gives the handle
   sp_prepexec (handle OUTPUT, declarations, statement, values...) the same, and runs it
   sp_execute  (handle, values...)                                 runs it again
   sp_unprepare (handle)                                           forgets it                                     */
::method byHandle
  expose session prepared handles
  use arg name, names, values
  tail = "79"~x2c || .TdsWire~le(0, 4)
  select
    when name == "sp_unprepare" then do
      if values~items > 0 then prepared~remove(values[1]~value)
      self~send(tail || self~done(0, 0, 0, "FE"))
      return
    end
    when name == "sp_prepare" | name == "sp_prepexec" then do
      if values~items < 3 then do
        self~send(self~error(.TSqlFault~new(201, 16, "Procedure or function '" || name || "' expects parameter '@stmt', which was not supplied.")) || self~done(2, 0, 0, "FE"))
        return
      end
      handles += 1
      handle = handles
      declarations = ""
      if values[2]~value \== .nil then declarations = values[2]~value
      prepared[handle] = .array~of(values[3]~value, declarations)
      back = "AC"~x2c || .TdsWire~le(0, 2) || .TdsWire~bVarchar("") || "01"~x2c || .TdsWire~le(0, 4) || .TdsWire~le(0, 2) || "2604"~x2c || "04"~x2c || .TdsWire~le(handle, 4)
      if name == "sp_prepare" then do
        self~send(back || tail || self~done(0, 0, 0, "FE"))
        return
      end
      first = 4
    end
    otherwise do
      handle = .nil
      if values~items > 0 then handle = values[1]~value
      if handle == .nil | \prepared~hasIndex(handle) then do
        self~send(self~error(.TSqlFault~new(8179, 16, "Could not find prepared statement with handle" handle || ".")) || self~done(2, 0, 0, "FE"))
        return
      end
      back = ""
      first = 2
    end
  end
  text = prepared[handle][1]
  parameters = self~bind(prepared[handle][2], text, names, values, first)
  if parameters~isA(.TSqlFault) then answers = .array~of(.TSqlAnswer~error(parameters))
  else answers = session~run(text, parameters, .true)
  failed = .false
  do a over answers; if a~kind == "ERROR" then failed = .true; end
  status = 0; if failed then status = 2
  self~send(self~tokens(answers, .true) || back || tail || self~done(status, 0, 0, "FE"))

/* ---- the transaction requests of a client: begin 5, commit 7, rollback 8 ---- */
::method transactionManager
  expose session descriptor
  use arg data
  r = .TdsReader~new(data)
  self~allHeaders(r)
  kind = r~number(2)
  select
    when kind = 5 then do
      answers = session~transaction("BEGIN TRANSACTION")
      if answers~items = 0 then do
        descriptor += 1
        self~send(self~envBytes(8, .TdsWire~le(descriptor, 8), "") || self~done(0, 0, 0))
        return
      end
    end
    when kind = 7 then do
      answers = session~transaction("COMMIT")
      if answers~items = 0 then do
        self~send(self~envBytes(9, "", .TdsWire~le(descriptor, 8)) || self~done(0, 0, 0))
        return
      end
    end
    when kind = 8 then do
      answers = session~transaction("ROLLBACK")
      if answers~items = 0 then do
        self~send(self~envBytes(10, "", .TdsWire~le(descriptor, 8)) || self~done(0, 0, 0))
        return
      end
    end
    otherwise answers = .array~of(.TSqlAnswer~error(.TSqlFault~new(50000, 16, "Not supported by this server: the transaction request" kind || ".")))
  end
  self~send(self~tokens(answers))

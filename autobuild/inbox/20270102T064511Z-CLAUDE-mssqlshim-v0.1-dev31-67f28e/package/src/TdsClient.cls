/* TdsClient.cls - a small client for TDS 7.4: enough to log in, send SQL, call sp_executesql and run a transaction.
 * Part of mssqlshim.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 31 December 2026.
 * It is here for the tests of the package, and for a program in ooRexx that wants to talk to a SQL Server or to
 * this lookalike (the sqlcmd of a machine in a Steel Cage, a SqlConnection of the .NET chip).  No TLS.
 *
 *   c = .TdsClient~new("127.0.0.1", 1433);  c~login("sa", "secret", "Shop")
 *   r = c~query("SELECT Id, Name FROM Orders")        -- a TdsReply: results (each: columns, rows), errors and infos (number, severity, state, message), counts
 *   r = c~execute("SELECT Name FROM Orders WHERE Id = @id", .array~of(.array~of("@id", "INT", 2)))
 *   c~begin; c~commit; c~rollback; c~close */
::requires "socket.cls"
::requires "TdsWire.cls"

::class TdsReply public
::attribute results
::attribute errors
::attribute infos
::attribute counts
::attribute database
::attribute returnStatus
::attribute returnValues
::attribute collation
::attribute events                                       /* all of it in the order it came: Directories with kind TABLE, COUNT, ERROR or INFO, and item (v0.1-dev6) */
::method event
  expose events
  use arg kind, item
  e = .directory~new; e~kind = kind; e~item = item
  events~append(e)
::method init
  expose results errors infos counts database returnStatus returnValues collation events
  events = .array~new
  results = .array~new; errors = .array~new; infos = .array~new; counts = .array~new; database = ""; returnStatus = .nil; returnValues = .array~new; collation = .nil
::method ok
  expose errors
  return errors~items = 0
::method rows
  expose results
  if results~items = 0 then return .array~new
  return results[1]["rows"]
::method value
  r = self~rows
  if r~items = 0 then return .nil
  return r[1][1]

::class TdsClient public
::attribute loggedIn get
::method init
  expose socket packet loggedIn host port
  use arg host = "127.0.0.1", port = 1433
  packet = 4096; loggedIn = .false
  if \host~isA(.String) then do                          /* a line that is open already: any object with send, recv and close (v0.1-dev6) */
    socket = host; host = ""; port = 0
    return
  end
  socket = .Socket~new
  if socket~connect(.InetAddress~new(host, port)) < 0 then raise syntax 93.900 array("TdsClient: cannot connect to" host || ":" || port)

::method close
  expose socket
  socket~close

::method login
  expose loggedIn
  /* windows: only the flag of a Windows login is sent, with no name and no token; it is for testing that a server refuses it */
  use arg user, password = "", database = "", app = "ooRexx TdsClient", windows = .false
  if windows then do; user = ""; password = ""; end
  flags = "E0030000"x; if windows then flags = "E0830000"x
  /* PRELOGIN: version, encryption off, instance, thread, MARS off */
  options = .array~of(.array~of(0, "0000000000000000"~x2c~left(6)), .array~of(1, "02"~x2c), .array~of(2, "00"~x2c), .array~of(3, "00000000"~x2c), .array~of(4, "00"~x2c))
  head = ""; body = ""
  offset = options~items * 5 + 1
  do o over options
    head ||= d2c(o[1]) || d2c(offset % 256) || d2c(offset // 256) || d2c(o[2]~length % 256) || d2c(o[2]~length // 256)
    body ||= o[2]
    offset += o[2]~length
  end
  self~send(18, head || "FF"~x2c || body)
  answer = self~message
  /* LOGIN7 */
  hidden = ""
  p16 = .TdsWire~utf16(password)
  do i = 1 to p16~length
    b = p16~subChar(i)~c2d
    b = (b // 16) * 16 + b % 16
    hidden ||= bitxor(d2c(b), "A5"~x2c)
  end
  texts = .array~of(.TdsWire~utf16("ooRexx"), .TdsWire~utf16(user), hidden, .TdsWire~utf16(app), .TdsWire~utf16("server"), "", .TdsWire~utf16("ooRexx"), "", .TdsWire~utf16(database))
  fixed = 36 + 9 * 4 + 6 + 4 * 4 + 4                     /* the fixed part, the nine pairs, the client id, four more pairs, the long SSPI length */
  pairs = ""; data = ""
  at = fixed
  do t over texts
    pairs ||= .TdsWire~le(at, 2) || .TdsWire~le(t~length % 2, 2)
    data ||= t
    at += t~length
  end
  pairs ||= "000000000000"~x2c                           /* client id */
  do 4; pairs ||= .TdsWire~le(at, 2) || .TdsWire~le(0, 2); end
  pairs ||= .TdsWire~le(0, 4)
  head = "04000074"~x2c || .TdsWire~le(4096, 4) || .TdsWire~le(7, 4) || .TdsWire~le(1, 4) || .TdsWire~le(0, 4) || flags || .TdsWire~le(0, 4) || .TdsWire~le(1033, 4)
  body = head || pairs || data
  self~send(16, .TdsWire~le(body~length + 4, 4) || body)
  reply = self~reply
  loggedIn = reply~ok
  return reply

::method query
  use arg text
  self~send(1, self~headers || .TdsWire~utf16(text))
  return self~reply

/* sp_executesql.  parameters: an array of (name, type, value); the types INT BIGINT SMALLINT BIT FLOAT NVARCHAR TEXT NTEXT IMAGE DECIMAL.
   The value .TdsClient (the class itself) says: no value given, as a .NET parameter whose Value was never set. */
::method execute
  use arg text, parameters = (.array~new)
  body = self~headers || "FFFF0A000000"~x2c
  body ||= self~parameter("", "NVARCHAR", text)
  declared = .array~new
  do p over parameters
    type = p[2]~upper
    if type == "NVARCHAR" then declared~append(p[1] "nvarchar(4000)")
    else if type == "DECIMAL" then declared~append(p[1] "decimal(38,10)")
    else declared~append(p[1] type~lower)
  end
  if parameters~items > 0 then do
    body ||= self~parameter("", "NVARCHAR", declared~makeString("L", ", "))
    do p over parameters
      body ||= self~parameter(p[1], p[2]~upper, p[3])
    end
  end
  self~send(3, body)
  return self~reply

/* A stored procedure by its name, with parameters as execute takes them; a name "" gives one by position. */
::method call
  use arg name, parameters = (.array~new)
  body = self~headers || .TdsWire~le(name~length, 2) || .TdsWire~utf16(name) || "0000"~x2c
  do p over parameters
    body ||= self~parameter(p[1], p[2]~upper, p[3])
  end
  self~send(3, body)
  return self~reply

/* Statements by handle (what SqlCommand.Prepare sends).  prepare gives the handle; run uses it; forget ends it. */
::method prepare
  use arg text, parameters = (.array~new), andRun = .true
  body = self~headers || "FFFF"~x2c
  if andRun then body ||= "0D00"~x2c; else body ||= "0B00"~x2c
  body ||= "0000"~x2c
  body ||= .TdsWire~bVarchar("@handle") || "01"~x2c || "2604"~x2c || "00"~x2c
  declared = .array~new
  do p over parameters
    type = p[2]~upper
    if type == "NVARCHAR" then declared~append(p[1] "nvarchar(4000)")
    else if type == "DECIMAL" then declared~append(p[1] "decimal(38,10)")
    else declared~append(p[1] type~lower)
  end
  body ||= self~parameter("", "NVARCHAR", declared~makeString("L", ", "))
  body ||= self~parameter("", "NVARCHAR", text)
  if andRun then do p over parameters
    body ||= self~parameter(p[1], p[2]~upper, p[3])
  end
  self~send(3, body)
  return self~reply

::method run
  use arg handle, parameters = (.array~new)
  body = self~headers || "FFFF0C000000"~x2c || self~parameter("", "INT", handle)
  do p over parameters
    body ||= self~parameter(p[1], p[2]~upper, p[3])
  end
  self~send(3, body)
  return self~reply

::method forget
  use arg handle
  self~send(3, self~headers || "FFFF0F000000"~x2c || self~parameter("", "INT", handle))
  return self~reply

::method parameter
  use arg name, type, value
  out = .TdsWire~bVarchar(name) || "00"~x2c
  if value == .TdsClient then return .TdsWire~bVarchar(name) || "02"~x2c || "E7401F"~x2c || .TdsWire~collation || "FFFF"~x2c
  select
    when type == "TEXT" | type == "NTEXT" then do        /* as SqlDbType.Text and NText send it */
      bytes = "FFFFFFFF"x
      if value \== .nil then do
        if type == "TEXT" then u = .TdsWire~ansi(value); else u = .TdsWire~utf16(value)
        bytes = .TdsWire~le(u~length, 4) || u
      end
      code = "23"x; if type == "NTEXT" then code = "63"x
      out ||= code || "FFFFFF7F"x || .TdsWire~collation || bytes
    end
    when type == "IMAGE" then out ||= "22"x || "FFFFFF7F"x || .TdsWire~le(value~length, 4) || value
    when type == "SMALLINT" then do
      out ||= "2602"~x2c
      if value == .nil then out ||= "00"~x2c; else out ||= "02"~x2c || .TdsWire~le(value, 2)
    end
    when type == "FLOAT" then do
      out ||= "6D08"~x2c
      if value == .nil then out ||= "00"~x2c; else out ||= "08"~x2c || .TdsWire~double(value)
    end
    when type == "INT" then do
      out ||= "2604"~x2c
      if value == .nil then out ||= "00"~x2c; else out ||= "04"~x2c || .TdsWire~le(value, 4)
    end
    when type == "BIGINT" then do
      out ||= "2608"~x2c
      if value == .nil then out ||= "00"~x2c; else out ||= "08"~x2c || .TdsWire~le(value, 8)
    end
    when type == "BIT" then do
      out ||= "6801"~x2c
      if value == .nil then out ||= "00"~x2c; else out ||= "01"~x2c || d2c(value)
    end
    when type == "DECIMAL" then do
      numeric digits 40
      out ||= "6C11260A"~x2c
      if value == .nil then out ||= "00"~x2c
      else do
        positive = "01"~x2c; if value < 0 then positive = "00"~x2c
        out ||= "11"~x2c || positive || .TdsWire~le(trunc(abs(value) * 10 ** 10), 16)
      end
    end
    otherwise do
      out ||= "E7401F"~x2c || .TdsWire~collation
      if value == .nil then out ||= "FFFF"~x2c
      else do
        u = .TdsWire~utf16(value)
        out ||= .TdsWire~le(u~length, 2) || u
      end
    end
  end
  return out

::method begin
  self~send(14, self~headers || "0500"~x2c || "00"~x2c || "00"~x2c)
  return self~reply
::method commit
  self~send(14, self~headers || "0700"~x2c || "00"~x2c || "00"~x2c)
  return self~reply
::method rollback
  self~send(14, self~headers || "0800"~x2c || "00"~x2c || "00"~x2c)
  return self~reply

::method headers
  expose descriptor
  if descriptor == "DESCRIPTOR" then descriptor = .TdsWire~le(0, 8)
  /* ALL_HEADERS with the transaction descriptor header */
  return .TdsWire~le(22, 4) || .TdsWire~le(18, 4) || .TdsWire~le(2, 2) || descriptor || .TdsWire~le(1, 4)

/* The next message says that this line was taken from a pool: the server makes it as new. */
::method fromPool
  expose fresh
  fresh = .true

::method send
  expose socket packet fresh
  use arg type, data
  bytes = .TdsWire~packets(type, data, packet)
  if var("FRESH") then if fresh then do; bytes = bytes~overlay(d2c(bytes~subChar(2)~c2d + 8), 2); fresh = .false; end
  at = 1
  do while at <= bytes~length
    n = socket~send(bytes~substr(at))
    if n <= 0 then raise syntax 93.900 array("TdsClient: the line is broken")
    at += n
  end

::method message
  expose socket
  data = .MutableBuffer~new
  do forever
    head = self~exact(8)
    last = head~subChar(2)~c2d // 2 = 1
    len = head~subChar(3)~c2d * 256 + head~subChar(4)~c2d
    if len > 8 then data~append(self~exact(len - 8))
    if last then return data~string
  end

::method exact
  expose socket
  use arg n
  got = .MutableBuffer~new
  do while got~length < n
    part = socket~recv(n - got~length)
    if part == .nil then raise syntax 93.900 array("TdsClient: the server closed the line")
    if part~length = 0 then raise syntax 93.900 array("TdsClient: the server closed the line")
    got~append(part)
  end
  return got~string

/* The tokens of an answer. */
::method reply
  expose packet descriptor
  raw = self~message
  if value("TDS_DEBUG", , "ENVIRONMENT") \== "" then say "TDS <" c2x(raw)
  r = .TdsReader~new(raw)
  reply = .TdsReply~new
  columns = .nil; current = .nil
  do while r~more
    token = r~byte
    select
      when token = 129 then do                           /* COLMETADATA */
        n = r~number(2)
        columns = .array~new
        do n
          r~bytes(4); flags = r~number(2)
          t = r~typeInfo
          t~name = r~bVarchar
          t~nullable = flags // 2 = 1
          t~identity = flags % 16 // 2 = 1
          columns~append(t)
        end
        current = .directory~new
        current["columns"] = columns; current["rows"] = .array~new
        reply~results~append(current)
        reply~event("TABLE", current)
      end
      when token = 209 then do                           /* ROW */
        row = .array~new(columns~items)
        do i = 1 to columns~items
          row[i] = r~value(columns[i])
        end
        current["rows"]~append(row)
      end
      when token = 253 | token = 254 | token = 255 then do          /* DONE, DONEPROC, DONEINPROC */
        status = r~number(2); r~bytes(2); count = r~number(8)
        if status % 16 // 2 = 1 then do; reply~counts~append(count); reply~event("COUNT", count); end
      end
      when token = 170 | token = 171 then do             /* ERROR, INFO */
        r~bytes(2)
        f = .directory~new
        f~number = r~number(4); f~state = r~byte; f~severity = r~byte
        f~message = r~usVarchar
        f~server = r~bVarchar; f~procedure = r~bVarchar; f~line = r~number(4)
        if token = 170 then do; reply~errors~append(f); reply~event("ERROR", f); end
        else do; reply~infos~append(f); reply~event("INFO", f); end
      end
      when token = 227 then do                           /* ENVCHANGE */
        len = r~number(2)
        body = .TdsReader~new(r~bytes(len))
        kind = body~byte
        if kind = 1 then reply~database = body~bVarchar
        else if kind = 4 then do; size = body~bVarchar; if datatype(size, "W") then packet = size; end
        else if kind = 7 then do; n = body~byte; reply~collation = body~bytes(n); end
        else if kind = 8 then do; n = body~byte; descriptor = body~bytes(n); end
        else if kind = 9 | kind = 10 then descriptor = .TdsWire~le(0, 8)
      end
      when token = 173 then do; len = r~number(2); r~bytes(len); end           /* LOGINACK */
      when token = 121 then reply~returnStatus = r~integer(4)
      when token = 172 then do                           /* RETURNVALUE: an OUTPUT parameter */
        r~bytes(2); r~bVarchar; r~bytes(1); r~bytes(4); r~bytes(2)
        t = r~typeInfo
        reply~returnValues~append(r~value(t))
      end
      otherwise raise syntax 93.900 array("TdsClient: a token that is not known: 0x" || d2x(token, 2))
    end
  end
  return reply

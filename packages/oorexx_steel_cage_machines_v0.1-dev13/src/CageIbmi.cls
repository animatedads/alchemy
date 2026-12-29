/* CageIbmi.cls -- a client for DB2 on IBM i on a machine: isql of unixODBC with
 * a driver for IBM i, through the machine's own card.
 * Architecture: Tom Dyer (step 3 of his target for Steel Cage, the DB2 half:
 *   a connection from a virtual PC to the database of AlchemyOS4).
 * Coding: Claude (Fable 5.2), 2026-12-29.
 *
 * Why isql and not db2. The command db2 of IBM speaks DRDA (port 446), which
 * AlchemyOS4 does not serve. AlchemyOS4 serves the host servers of IBM i, the
 * ones that IBM's JDBC driver jt400 and IBM's ODBC driver for IBM i talk to:
 * the database server is on port 8471. On Linux and on a Mac the command line
 * of that ODBC driver is isql of unixODBC. So that is what is here.
 *
 * The layout of the messages is the one that AlchemyOS4's database server
 * reads (As400Host.cls and As400HostDatabase.cls, Claude (Opus 5.6), who read
 * it from what jt400 of JTOpen expects). No code of either is here. This is a
 * client of that server; it was not tried against a real IBM i.
 *
 *   .IbmiOdbc~install(machine)        puts isql and the driver on a machine
 *   then on the machine:  ~/.odbc.ini or /etc/odbc.ini with a section
 *       [SHOP]
 *       Driver = IBM i Access ODBC Driver
 *       System = 10.0.20.40
 *   and  echo "select * from stock" | isql -b SHOP QSECOFR password
 *
 * The password does not go over the line: the client sends a proof of it
 * (SHA-1 with the seeds of both ends), as IBM's clients do at password level 2.
 * Needs on the path of ooRexx: oorexx_crypto_auth (CryptoAuth.cls) for SHA-1.
 */
::requires "CageMachine.cls"
::requires "CryptoAuth.cls"
::options digits 40

/* ------------------------------------------------------------------ install */
::class IbmiOdbc public
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-29"
::constant driver "IBM i Access ODBC Driver"
::method install class
  use strict arg machine
  if machine~kind == "windows" then raise syntax 93.900 array("IbmiOdbc: isql is for a Linux machine or a Mac")
  nl = "0a"x
  machine~world~file("/etc/odbcinst.ini", "[" || self~driver || "]" || nl || "Description=IBM i Access for Linux ODBC Driver" || nl || "Driver=/opt/ibm/iaccess/lib64/libcwbodbc.so" || nl || "Threading=0" || nl, "0644")
  machine~addTool("isql", self~new(machine))

::method init
  expose machine
  use strict arg machine

/* isql -b [-dX] [-c] [-v] DSN [user [password]]; the statements are the lines of standard input */
::method run
  expose machine
  use strict arg door, exec, argv, io
  batch = .false; delimiter = ""; names = .false; words = .array~new
  do i = 2 to argv~items
    a = argv[i]
    select
      when a == "-b" then batch = .true
      when a == "-v" then nop
      when a == "-c" then names = .true
      when a~left(2) == "-d" & a~length = 3 then delimiter = a~substr(3)
      when a~left(1) == "-" then return door~refuse(exec, argv, io)
      otherwise words~append(a)
    end
  end
  /* without -b isql writes a prompt for each line; that is not modelled */
  if \batch | words~items < 1 | words~items > 3 then return door~refuse(exec, argv, io)
  nl = "0a"x; w = exec~world
  dsn = self~source(w, words[1])
  if dsn == .nil then do
    io[2]~write("[IM002][unixODBC][Driver Manager]Data source name not found and no default driver specified" || nl || "[ISQL]ERROR: Could not SQLConnect" || nl); return 1
  end
  if dsn["driver"] \== self~class~driver then return door~refuse(exec, argv, io)       /* another driver is another protocol */
  user = dsn["userid"]; if words~items > 1 then user = words[2]
  password = dsn["password"]; if words~items > 2 then password = words[3]
  port = dsn["port"]          /* none: the client asks the port mapper of the system (449), as IBM's driver does */
  c = .IbmiClient~new(machine)
  if \c~connect(dsn["system"], port, user, password) then do
    io[2]~write("[" || c~state || "][unixODBC][IBM][System i Access ODBC Driver]" || c~error || nl || "[ISQL]ERROR: Could not SQLConnect" || nl); return 1
  end
  status = 0
  do line over door~machine~world~class~package~findClass("ShellCommand")~new~lines(io["in"])
    sql = line~strip~strip("T", ";"); if sql == "" then iterate
    r = c~query(sql)
    select case r["kind"]
      when "error" then do
        io[2]~write("[" || c~state || "][unixODBC][IBM][System i Access ODBC Driver][DB2 for i5/OS]" || c~error || nl || "[ISQL]ERROR: Could not SQLExecute" || nl); status = 1
        if c~lost then leave
      end
      when "rows" then io[1]~write(self~show(r, delimiter, names))
      otherwise io[1]~write("SQLRowCount returns" r["changed"] || nl)
    end
  end
  c~close
  return status

/* the section of a data source: ~/.odbc.ini first, then /etc/odbc.ini -> Directory (keys in lower case) or .nil */
::method source private
  use strict arg w, name
  do file over .array~of(w~env["HOME"] || "/.odbc.ini", "/etc/odbc.ini")
    n = w~node(file); if n == .nil then iterate
    d = .nil
    do line over n["data"]~makeArray("0a"x)
      line = line~strip
      if line~left(1) == "[" then do
        if d \== .nil then leave
        if line~strip("B", "[")~strip("T", "]")~strip == name then do; d = .directory~new; do k over .array~of("driver", "system", "userid", "password", "port"); d[k] = ""; end; end
        iterate
      end
      if d == .nil | line == "" | line~left(1) == "#" | line~left(1) == ";" then iterate
      parse var line key "=" value
      key = key~strip~lower; if key == "uid" then key = "userid"; if key == "pwd" then key = "password"
      d[key] = value~strip
    end
    if d \== .nil then return d
  end
  return .nil

::method show private
  use strict arg r, delimiter, names
  nl = "0a"x; t = ""; cols = r["names"]~items
  if delimiter \== "" then do
    if names then t = r["names"]~makeString("L", delimiter) || nl
    do row over r["rows"]
      line = ""; do i = 1 to cols; v = row[i]; if v == .nil then v = ""; if i > 1 then line = line || delimiter; line = line || v; end
      t = t || line || nl
    end
    return t
  end
  w = .array~new
  do i = 1 to cols; w[i] = max(r["names"][i]~length, r["widths"][i]); end
  rule = "+"; do i = 1 to cols; rule = rule || copies("-", w[i] + 1) || "+"; end
  line = "|"; do i = 1 to cols; line = line || " " || r["names"][i]~left(w[i]) || "|"; end
  t = rule || nl || line || nl || rule || nl
  do row over r["rows"]
    line = "|"; do i = 1 to cols; v = row[i]; if v == .nil then v = ""; line = line || " " || v~left(w[i]) || "|"; end
    t = t || line || nl
  end
  return t || rule || nl || "SQLRowCount returns -1" || nl || r["rows"]~items "rows fetched" || nl

/* ------------------------------------------------------------------ the database host server, as a client speaks to it */
::class IbmiClient public
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-29"
::attribute error          /* the text of the last refusal */
::attribute state          /* its SQLSTATE */
::attribute lost           /* the connection is gone */

::method init
  expose machine conn box correlation
  use strict arg machine
  conn = .nil; box = .nil; correlation = 0; self~error = ""; self~state = "00000"; self~lost = .false

::method connect
  expose machine conn box
  use strict arg target, port, user, password
  host = machine~host
  if target == "" then return self~refusal("08001", "Communication link failure. comm rc=8001 - CWBCO1003 - Sockets error, function  returned 0")
  ip = host~resolveName(target)
  if ip~left(1) == "%" then return self~refusal("08001", "Communication link failure. comm rc=8001 - CWBCO1011 - Remote host name" target "not found")
  if port == "" then do
    /* the port mapper: the name of the service out, "+" and the port back, or "-" */
    if \self~open(ip, 449) then return .false
    ignore = host~tcpSendData(conn, "as-database")
    do try = 1 to 400 while box~data~length < 5 & \box~closed; ignore = host~advanceTick; machine~room~pump; end
    answer = box~data; ignore = self~close
    if answer~left(1) \== "+" | answer~length < 5 then return self~refusal("08001", "Communication link failure. comm rc=8001 - CWBCO1049 - The IBM i server application  is not started, or the connection was blocked by a firewall")
    port = answer~substr(2, 4)~c2d
  end
  if \self~open(ip, port) then return .false
  mine = ""; do 8; mine = mine || d2c(random(0, 255)); end        /* the seed of the client: any 8 bytes */
  r = self~ask("7001", mine, "")
  if r == .nil then return self~gone
  theirs = r~substr(25, 8)
  name = self~wide(user~upper~left(10))
  token = .SHA1~new(name || self~wide(password))~digest~x2c
  proof = .SHA1~new(token || theirs || mine || name || "0000000000000001"x)~digest~x2c
  r = self~ask("7002", "0201"x, self~lp("1105", proof) || self~lp("1104", self~ebcdic(user~upper~left(10))))
  if r == .nil then return self~gone
  if r~substr(21, 4) \== "00000000"x then do
    ignore = self~close
    return self~refusal("28000", "Communication link failure. comm rc=8002 - CWBSY0002 - Password for user" user~upper "on system" target~upper "is not correct")
  end
  return .true

/* a connection to a port of the system -> .true, or .false with the refusal of the driver */
::method open private
  expose machine conn box
  use strict arg ip, port
  host = machine~host
  box = .ByteBox~new
  conn = host~connect("", ip, port, , box)
  refused = .false
  if conn~isA(.String) then conn = .nil
  else do
    do 25 while conn~state == "SYN-SENT"; ignore = host~advanceTick; end
    if conn~state \== "ESTABLISHED" then do; refused = (conn~closeReason == "reset by peer"); conn = .nil; end
  end
  if conn \== .nil then return .true
  if refused then return self~refusal("08001", "Communication link failure. comm rc=8001 - CWBCO1049 - The IBM i server application  is not started, or the connection was blocked by a firewall")
  return self~refusal("08001", "Communication link failure. comm rc=10060 - CWBCO1048 - A firewall blockage or time-out occurred trying to connect to the IBM i")

/* one statement -> Directory: kind "rows" (names, widths, rows) | "done" (changed) | "error" */
::method query
  use strict arg sql
  d = .directory~new
  /* 180E: prepare, open and fetch in one; what is no query is run, and says how many rows it changed */
  template = "E2000000"x || copies("00"x, 10) || "0001"x || "0000"x || "0000"x
  text = self~lp("3831", "04B8"x || d2c(sql~length, 4) || sql)            /* CCSID 1208: UTF-8 */
  rows = .array~new; format = .nil
  r = self~ask("180E", template, text || self~lp("380C", d2c(2000, 4)), "E004")
  do forever
    if r == .nil then do; ignore = self~gone; d["kind"] = "error"; return d; end
    class = r~substr(35, 2)~c2d; code = r~substr(37, 4)~c2d(4); p = self~parameters(r, 41)
    if class \= 0 & \(class = 1 & code = 100) then do
      id = ""; if p~hasIndex("3801") then id = self~ascii(p["3801"]~substr(3))
      t = ""; if p~hasIndex("3802") then t = self~narrow(p["3802"]~substr(5))
      self~state = "HY000"; if p~hasIndex("3807") then self~state = self~ascii(p["3807"]~right(5))
      self~error = id "-" t; d["kind"] = "error"; return d
    end
    if p~hasIndex("3812"), p["3812"] \== "" then format = self~formatOf(p["3812"])
    if format == .nil then do
      d["kind"] = "done"; d["changed"] = 0
      if p~hasIndex("3807") then d["changed"] = p["3807"]~substr(105, 4)~c2d          /* the third count of the SQLCA */
      return d
    end
    got = 0; if p~hasIndex("380E") then got = self~rowsOf(format, p["380E"], rows)
    if (class = 1 & code = 100) | got < 2000 then leave
    r = self~ask("180B", template, self~lp("380C", d2c(2000, 4)), "E004")
  end
  ignore = self~ask("180A", "80000000"x || copies("00"x, 10) || "0001"x || "0000"x || "0000"x, "", "E004")
  d["kind"] = "rows"; d["names"] = format["names"]; d["widths"] = format["widths"]; d["rows"] = rows
  return d

::method close
  expose machine conn
  if conn == .nil then return .false
  host = machine~host
  if conn~state == "ESTABLISHED" then ignore = host~tcpClose(conn)
  do 4; ignore = host~advanceTick; machine~room~pump; end
  conn = .nil
  return .false

/* ---- the wire */
/* a message out, and its answer back (or .nil) */
::method ask private
  expose machine conn box correlation
  use strict arg function, template, parameters, server = "E004"
  correlation = correlation + 1
  m = d2c(20 + template~length + parameters~length, 4) || "0000"x || server~x2c || "00000000"x || d2c(correlation, 4) || d2c(template~length, 2) || function~x2c || template || parameters
  host = machine~host
  ignore = host~tcpSendData(conn, m)
  do try = 1 to 400
    ignore = host~advanceTick; machine~room~pump
    if box~data~length >= 4 then do
      n = box~data~left(4)~c2d
      if box~data~length >= n then do; r = box~data~left(n); box~data = box~data~substr(n + 1); return r; end
    end
    if box~closed | conn~state \== "ESTABLISHED" then return .nil
  end
  return .nil

::method gone private
  self~lost = .true
  return self~refusal("08S01", "Communication link failure. comm rc=10054 - CWBCO1047 - The IBM i server application  disconnected the connection")

::method refusal private
  use strict arg state, text
  self~state = state; self~error = text
  return .false

/* the parameters of an answer from a position -> Directory: code point in hex -> data */
::method parameters private
  use strict arg r, at
  d = .directory~new
  do while at + 5 <= r~length
    n = r~substr(at, 4)~c2d; if n < 6 | at + n - 1 > r~length then leave
    d[r~substr(at + 4, 2)~c2x] = r~substr(at + 6, n - 6); at = at + n
  end
  return d

/* the description of the columns -> Directory: names, widths, fields (Array of type, bytes, scale, precision, ccsid) */
::method formatOf private
  use strict arg f
  n = f~substr(5, 4)~c2d; fields = .array~new; names = .array~new; widths = .array~new
  at = 17
  do n
    type = f~substr(at + 2, 2)~c2d; long = f~substr(at + 4, 4)~c2d; scale = f~substr(at + 8, 2)~c2d; precision = f~substr(at + 10, 2)~c2d; ccsid = f~substr(at + 12, 2)~c2d
    fields~append(.array~of(type, long, scale, precision, ccsid)); at = at + 48
    select case type % 2 * 2
      when 448 then widths~append(long - 2)
      when 452 then widths~append(long)
      when 392 then widths~append(26)
      when 484, 488 then widths~append(precision + 2)
      when 500 then widths~append(6)
      when 492 then widths~append(20)
      otherwise widths~append(11)
    end
  end
  do n
    l = f~substr(at, 4)~c2d; names~append(self~ascii(f~substr(at + 8, l - 8))~strip); at = at + l
  end
  d = .directory~new; d["names"] = names; d["widths"] = widths; d["fields"] = fields
  return d

/* rows as data -> appended to rows as Arrays of text (or .nil); returns how many */
::method rowsOf private
  use strict arg format, x, rows
  count = x~substr(5, 4)~c2d; cols = x~substr(9, 2)~c2d; ind = x~substr(11, 2)~c2d; size = x~substr(17, 4)~c2d
  nulls = 21; data = 21 + count * cols * ind
  do r = 0 to count - 1
    row = .array~new(cols); at = data + r * size
    do i = 1 to cols
      f = format["fields"][i]; b = x~substr(at, f[2]); at = at + f[2]
      if ind > 0, x~substr(nulls + (r * cols + i - 1) * ind, ind)~c2d(ind) < 0 then do; row[i] = .nil; iterate; end
      select case f[1] % 2 * 2
        when 448 then row[i] = b~substr(3, b~left(2)~c2d)
        when 452 then row[i] = b
        when 392 then row[i] = self~ascii(b)
        when 484 then do; h = b~c2x; v = h~left(h~length - 1); row[i] = self~decimal(v, f[3], h~right(1) == "D"); end
        when 488 then do; h = b~c2x; v = ""; do k = 2 to h~length by 2; v = v || h~subChar(k); end; row[i] = self~decimal(v, f[3], h~substr(h~length - 1, 1) == "D"); end
        otherwise row[i] = b~c2d(f[2])
      end
    end
    rows~append(row)
  end
  return count

/* digits and a scale -> the number as text, with all its decimals */
::method decimal private
  use strict arg digits, scale, negative
  digits = digits~strip("L", "0"); if digits~length <= scale then digits = digits~right(scale + 1, "0")
  t = digits; if scale > 0 then t = digits~left(digits~length - scale) || "." || digits~right(scale)
  if negative then t = "-" || t
  return t

::method lp private
  use strict arg cp, data
  return d2c(data~length + 6, 4) || cp~x2c || data

::method wide private                      /* plain text -> two bytes a character */
  use strict arg t
  out = ""; do i = 1 to t~length; out = out || "00"x || t~subChar(i); end
  return out

::method narrow private                    /* two bytes a character -> plain text; what is no plain letter is "?" */
  use strict arg b
  out = ""
  do i = 1 to b~length - 1 by 2
    if b~subChar(i) == "00"x then out = out || b~subChar(i + 1); else out = out || "?"
  end
  return out

/* code page 37, the printable part */
::method table private
  return "405A7F7B5B6C507D4D5D5C4E6B604B61F0F1F2F3F4F5F6F7F8F97A5E4C7E6E6F7CC1C2C3C4C5C6C7C8C9D1D2D3D4D5D6D7D8D9E2E3E4E5E6E7E8E9BAE0BBB06D79818283848586878889919293949596979899A2A3A4A5A6A7A8A9C04FD0A1"~x2c
::method ebcdic private
  use strict arg t
  return t~translate(self~table, xrange("20"x, "7E"x), "6F"x)
::method ascii private
  use strict arg b
  return b~translate(xrange("20"x, "7E"x) || " ", self~table || "00"x, "?")

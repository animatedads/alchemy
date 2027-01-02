/* CageSql.cls -- a database client on a machine, through the machine's own card.
 * Architecture: Tom Dyer (step 3 of his target for Steel Cage: from a virtual PC
 *   a connection to a NoSQLServer that pretends to be MySQL; "nosql provides
 *   its own fronts as mysql etc", 28 December 2026).
 * Coding: Claude (Fable 5.2), 2026-12-29.
 *
 * This file needs nothing but the switch. It holds:
 *   CageSocket     what a server of the estate gets in place of a real socket:
 *                  send, recv, close. The bytes go over the virtual switch.
 *   ByteBox        the owner of the client's end of a connection
 *   MySqlClient    the MySQL classic protocol as a client speaks it: connect,
 *                  query, close. It is the protocol of the mysql command.
 * The server end is in CageMySql.cls, which needs msqlshim and NoSQLServer.
 *
 * Threads. A server of the estate reads its socket in a loop, so it runs on
 * its own activity and waits in CageSocket~recv. Only the activity that typed
 * the command touches the switch: it carries the bytes both ways (room~pump).
 */

/* ------------------------------------------------------------------ the socket a server gets */
::class CageSocket public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-29"
::attribute clientCapabilities unguarded     /* msqlshim reads it from what it calls a socket in three places */

::method init
  expose inbound outbound closed busy
  inbound = ""; outbound = ""; closed = .false; busy = .false
  self~clientCapabilities = 0

/* the server: up to n bytes; waits for them. "" when the other end closed */
::method recv
  expose inbound closed busy
  use strict arg n
  busy = .false
  guard on when inbound \== "" | closed
  if inbound == "" then return ""
  part = inbound~left(min(n, inbound~length)); inbound = inbound~substr(part~length + 1)
  busy = .true
  return part

/* the server: bytes for the client -> how many were taken */
::method send
  expose outbound
  use strict arg bytes
  outbound = outbound || bytes
  return bytes~length

::method close
  expose closed serverClosed
  closed = .true; serverClosed = .true
  return 0

/* the switch side: bytes arrived from the client */
::method feed
  expose inbound busy
  use strict arg bytes
  inbound = inbound || bytes; busy = .true

/* The server waits for the client on an activity of its own, and such an activity keeps the whole process alive. When somebody
   leaves a connection open and the main program ends ("quit" at a cage), nobody would close it: the process would hang. So the
   end of the main program is watched, and the line is closed then. The main program is known by the outermost frame of the
   stack; on an activity that a server has started there is none, and nothing is watched. (since v0.1-dev57) */
::method watchMain
  frames = .context~stackFrames; last = frames[frames~items]
  if last~type \== "PROGRAM" then return
  if \last~hasMethod("CONTEXT") then return
  self~start("untilMainEnds", last~context)
::method untilMainEnds unguarded
  use strict arg main
  signal on syntax name ended
  do until self~isClosed; call SysSleep 0.1; ignore = main~executable; end
  return
ended:
  self~peerClosed
::method isClosed
  expose closed
  return closed

/* has the server read all that came, and does it wait for more? Then what it had to say has been written. */
::method idle
  expose inbound closed busy
  return closed | (inbound == "" & \busy)

/* the switch side: what the server has written since the last call */
::method takeOut
  expose outbound
  t = outbound; outbound = ""
  return t

::method peerClosed
  expose closed
  closed = .true

::method serverClosed
  expose serverClosed
  return var("SERVERCLOSED")

/* ------------------------------------------------------------------ the client's end */
::class ByteBox public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-29"
::attribute data
::attribute closed
::method init
  self~data = ""; self~closed = .false
::method onConnect; return "ok"
::method onData
  use arg conn, bytes
  self~data = self~data || bytes
  return "ok"
::method onPeerClose; self~closed = .true; return "ok"
::method onClose; self~closed = .true; return "ok"

/* ------------------------------------------------------------------ MySQL, as a client speaks it */
/* Classic protocol 4.1, text results, no TLS, no compression. The password is
   sent as an empty answer: NoSQLServer's MySQL front has no accounts and does
   not check it (msqlshim says so itself). */
::class MySqlClient public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-29"
::attribute error          /* "" or the ERROR line of the mysql command, without the new line */
::attribute serverVersion

::method init
  expose machine conn box
  use strict arg machine
  conn = .nil; box = .nil; self~error = ""; self~serverVersion = ""

/* -> .true when the session is open */
::method connect
  expose machine conn box
  use strict arg target, port, user, database
  host = machine~host
  ip = host~resolveName(target)
  if ip~left(1) == "%" then do; self~error = "ERROR 2005 (HY000): Unknown MySQL server host '" || target || "' (-2)"; return .false; end
  box = .ByteBox~new
  conn = host~connect("", ip, port, , box)
  refused = .false
  if conn~isA(.String) then conn = .nil
  else do
    do 25 while conn~state == "SYN-SENT"; ignore = host~advanceTick; end
    if conn~state \== "ESTABLISHED" then do; refused = (conn~closeReason == "reset by peer"); conn = .nil; end
  end
  if conn == .nil then do
    code = 110; if refused then code = 111
    self~error = "ERROR 2003 (HY000): Can't connect to MySQL server on '" || target || ":" || port || "' (" || code || ")"
    return .false
  end
  p = self~packet
  if p == .nil then return self~lost("reading initial communication packet")
  if p~left(1) == "FF"x then return self~failed(p, "")
  parse value p~substr(2) with version "00"x .
  self~serverVersion = version
  caps = 1 + 512 + 8192 + 32768 + 524288            /* long password, protocol 4.1, transactions, secure connection, plugin auth */
  if database \== "" then caps = caps + 8
  r = self~le(caps, 4) || self~le(16777216, 4) || d2c(45) || copies("00"x, 23) || user || "00"x || "00"x
  if database \== "" then r = r || database || "00"x
  r = r || "mysql_native_password" || "00"x
  self~put(1, r)
  p = self~packet
  if p == .nil then return self~lost("reading authorization packet")
  if p~left(1) == "FF"x then return self~failed(p, "")
  return .true

/* one statement -> a Directory: kind "ok" (affected) | "rows" (names, rows; a value is a String or .nil) | "error" */
::method query
  use strict arg sql, line = 1
  d = .directory~new
  self~put(0, "03"x || sql)
  p = self~packet
  if p == .nil then do; ignore = self~lost("during query"); d["kind"] = "error"; return d; end
  if p~left(1) == "FF"x then do; ignore = self~failed(p, " at line" line); d["kind"] = "error"; return d; end
  if p~left(1) == "00"x then do
    pos = 2; d["kind"] = "ok"; d["affected"] = self~lenenc(p, pos)[1]
    return d
  end
  count = self~lenenc(p, 1)[1]; names = .array~new; rows = .array~new
  do count
    c = self~packet; if c == .nil then do; ignore = self~lost("during query"); d["kind"] = "error"; return d; end
    pos = 1
    do f = 1 to 5                                  /* catalog, schema, table, org_table, name */
      v = self~lenstr(c, pos); pos = v[2]
    end
    names~append(v[1])
  end
  p = self~packet                                  /* the EOF after the columns */
  do forever
    p = self~packet
    if p == .nil then do; ignore = self~lost("during query"); d["kind"] = "error"; return d; end
    if p~left(1) == "FE"x & p~length < 9 then leave
    if p~left(1) == "FF"x then do; ignore = self~failed(p, " at line" line); d["kind"] = "error"; return d; end
    row = .array~new; pos = 1
    do i = 1 to count
      if p~substr(pos, 1) == "FB"x then do; row[i] = .nil; pos = pos + 1; end
      else do; v = self~lenstr(p, pos); row[i] = v[1]; pos = v[2]; end
    end
    rows~append(row)
  end
  d["kind"] = "rows"; d["names"] = names; d["rows"] = rows
  return d

::method close
  expose machine conn
  if conn == .nil then return
  self~put(0, "01"x)
  host = machine~host
  ignore = host~tcpClose(conn)
  do 4; ignore = host~advanceTick; machine~room~pump; end
  conn = .nil

/* ---- the wire */
::method put
  expose machine conn
  use strict arg sequence, payload
  ignore = machine~host~tcpSendData(conn, self~le(payload~length, 3) || d2c(sequence) || payload)
  ignore = machine~host~advanceTick

/* the payload of the next packet, or .nil when none came */
::method packet
  expose machine box
  host = machine~host
  do try = 1 to 4000
    if box~data~length >= 4 then do
      n = c2d(box~data~left(3)~reverse)
      if box~data~length >= n + 4 then do
        p = box~data~substr(5, n); box~data = box~data~substr(n + 5)
        return p
      end
    end
    if box~closed then return .nil
    machine~room~pump
    ignore = host~advanceTick
    if try > 3 then call SysSleep 0.002          /* the server works on its own activity */
  end
  return .nil

::method lost
  use strict arg where
  self~error = "ERROR 2013 (HY000): Lost connection to MySQL server at '" || where || "', system error: 0"
  if where == "during query" then self~error = "ERROR 2013 (HY000): Lost connection to MySQL server during query"
  return .false

::method failed
  use strict arg p, where
  code = c2d(p~substr(2, 2)~reverse); state = "HY000"; text = p~substr(4)
  if text~left(1) == "#" then do; state = text~substr(2, 5); text = text~substr(7); end
  self~error = "ERROR" code "(" || state || ")" || where || ":" text
  return .false

::method le
  use strict arg n, bytes
  return d2c(n, bytes)~reverse

/* a length-encoded integer at pos -> (value, next pos) */
::method lenenc
  use strict arg p, pos
  b = c2d(p~substr(pos, 1))
  select
    when b < 251 then return .array~of(b, pos + 1)
    when b = 252 then return .array~of(c2d(p~substr(pos + 1, 2)~reverse), pos + 3)
    when b = 253 then return .array~of(c2d(p~substr(pos + 1, 3)~reverse), pos + 4)
    otherwise return .array~of(c2d(p~substr(pos + 1, 8)~reverse), pos + 9)
  end

::method lenstr
  use strict arg p, pos
  v = self~lenenc(p, pos)
  return .array~of(p~substr(v[2], v[1]), v[2] + v[1])

/* ------------------------------------------------------------------ the mysql command */
/* mysql -h HOST [-P port] [-u user] [-pPASSWORD] [-D database | database] [-N] [-t] [-B] -e "statements"
   run(machine, words after the name, the user of the shell) -> a Directory: refused (the form is not modelled), out, err, status.
   The output is that of mysql when its output is not a terminal (columns parted by tabs), and with -t the table with lines. */
::class MySqlCommand public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-29"
::method refusal class
  d = .directory~new; d["refused"] = .true; d["out"] = ""; d["err"] = ""; d["status"] = 126
  return d
::method result class
  use strict arg out, err, status
  d = .directory~new; d["refused"] = .false; d["out"] = out; d["err"] = err; d["status"] = status
  return d
::method run class
  use strict arg machine, argv, user
  target = ""; port = 3306; database = ""; sql = .nil; names = .true; table = .false
  i = 1
  do while i <= argv~items
    a = argv[i]; i = i + 1
    select
      when a == "-h" | a == "-P" | a == "-u" | a == "-D" | a == "-e" then do
        if i > argv~items then return self~result("", "mysql: [ERROR] mysql: option '" || a || "' requires an argument." || "0a"x, 1)
        v = argv[i]; i = i + 1
        select case a
          when "-h" then target = v
          when "-P" then port = v
          when "-u" then user = v
          when "-D" then database = v
          otherwise sql = v
        end
      end
      when a~left(7) == "--host=" then target = a~substr(8)
      when a~left(7) == "--port=" then port = a~substr(8)
      when a~left(7) == "--user=" then user = a~substr(8)
      when a~left(11) == "--database=" then database = a~substr(12)
      when a~left(10) == "--execute=" then sql = a~substr(11)
      when a~left(11) == "--password=" then nop
      when a~left(2) == "-p" & a~length > 2 then nop
      when a~left(2) == "-h" & a~length > 2 then target = a~substr(3)
      when a~left(2) == "-u" & a~length > 2 then user = a~substr(3)
      when a~left(2) == "-P" & a~length > 2 then port = a~substr(3)
      when a == "-N" | a == "--skip-column-names" then names = .false
      when a == "-t" | a == "--table" then table = .true
      when a == "-B" | a == "--batch" then table = .false
      when a~left(1) == "-" then return self~refusal
      when database == "" then database = a
      otherwise return self~refusal
    end
  end
  /* without -e mysql reads statements from the terminal; without -h it wants a server on this machine */
  if sql == .nil | target == "" | \datatype(port, "W") then return self~refusal
  c = .MySqlClient~new(machine)
  if \c~connect(target, port, user, database) then return self~result("", c~error || "0a"x, 1)
  status = 0; out = ""; err = ""
  do s over self~statements(sql)
    r = c~query(s, 1)
    if r["kind"] == "error" then do; err = c~error || "0a"x; status = 1; leave; end
    if r["kind"] == "rows" then out = out || self~sqlText(r, names, table)
  end
  c~close
  return self~result(out, err, status)


/* statements parted by ; outside quotes */
::method statements class
  use strict arg text
  list = .array~new; s = ""; q = ""
  do i = 1 to text~length
    ch = text~substr(i, 1)
    if q \== "" then do; if ch == q then q = ""; s = s || ch; iterate; end
    if ch == "'" | ch == '"' | ch == "`" then do; q = ch; s = s || ch; iterate; end
    if ch == ";" then do; if s~strip \== "" then list~append(s~strip); s = ""; iterate; end
    s = s || ch
  end
  if s~strip \== "" then list~append(s~strip)
  return list

::method sqlText class
  use strict arg r, names, table
  nl = "0a"x; t = ""; cols = r["names"]~items
  if \table then do
    if names then t = r["names"]~makeString("L", "09"x) || nl
    do row over r["rows"]
      line = ""
      do i = 1 to cols
        v = row[i]; if v == .nil then v = "NULL"
        else v = v~changeStr("\", "\\")~changeStr("09"x, "\t")~changeStr(nl, "\n")
        if i > 1 then line = line || "09"x
        line = line || v
      end
      t = t || line || nl
    end
    return t
  end
  if r["rows"]~items = 0 then return ""
  w = .array~new
  do i = 1 to cols
    w[i] = 0; if names then w[i] = r["names"][i]~length
    do row over r["rows"]; v = row[i]; if v == .nil then v = "NULL"; w[i] = max(w[i], v~length); end
  end
  rule = "+"; do i = 1 to cols; rule = rule || copies("-", w[i] + 2) || "+"; end
  t = rule || nl
  if names then do
    line = "|"; do i = 1 to cols; line = line || " " || r["names"][i]~left(w[i]) || " |"; end
    t = rule || nl || line || nl || rule || nl
  end
  do row over r["rows"]
    line = "|"
    do i = 1 to cols
      v = row[i]; if v == .nil then v = "NULL"
      if datatype(v, "N") then line = line || " " || v~right(w[i]) || " |"; else line = line || " " || v~left(w[i]) || " |"
    end
    t = t || line || nl
  end
  return t || rule || nl


/* mysql on a Windows machine: it is not there until it is put there.
     .MySqlForWindows~install(machine)
   Then mysql.exe is a program of the machine's PowerShell: mysql -h 10.0.20.30 -e "select 1" */
::class MySqlForWindows public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-29"
::method install class
  use strict arg machine
  if machine~kind \== "windows" then raise syntax 93.900 array("MySqlForWindows: a Linux machine and a Mac with a card have mysql already")
  machine~addTool("mysql", self~new(machine))
::method init
  expose machine
  use strict arg machine
::method runNative
  expose machine
  use strict arg shell, words
  r = .MySqlCommand~run(machine, words, "ODBC")            /* the user that mysql.exe takes on Windows when none is given */
  if r["refused"] then shell~nm("mysql" words~makeString("L", " "))
  shell~exitOf(r["status"])
  return (r["out"] || r["err"])~makeArray("0a"x)

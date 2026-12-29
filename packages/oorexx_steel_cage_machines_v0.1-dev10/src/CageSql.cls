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
::constant module_version "0.1-dev10"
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
::constant module_version "0.1-dev10"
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
::constant module_version "0.1-dev10"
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
::method put private
  expose machine conn
  use strict arg sequence, payload
  ignore = machine~host~tcpSendData(conn, self~le(payload~length, 3) || d2c(sequence) || payload)
  ignore = machine~host~advanceTick

/* the payload of the next packet, or .nil when none came */
::method packet private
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

::method lost private
  use strict arg where
  self~error = "ERROR 2013 (HY000): Lost connection to MySQL server at '" || where || "', system error: 0"
  if where == "during query" then self~error = "ERROR 2013 (HY000): Lost connection to MySQL server during query"
  return .false

::method failed private
  use strict arg p, where
  code = c2d(p~substr(2, 2)~reverse); state = "HY000"; text = p~substr(4)
  if text~left(1) == "#" then do; state = text~substr(2, 5); text = text~substr(7); end
  self~error = "ERROR" code "(" || state || ")" || where || ":" text
  return .false

::method le private
  use strict arg n, bytes
  return d2c(n, bytes)~reverse

/* a length-encoded integer at pos -> (value, next pos) */
::method lenenc private
  use strict arg p, pos
  b = c2d(p~substr(pos, 1))
  select
    when b < 251 then return .array~of(b, pos + 1)
    when b = 252 then return .array~of(c2d(p~substr(pos + 1, 2)~reverse), pos + 3)
    when b = 253 then return .array~of(c2d(p~substr(pos + 1, 3)~reverse), pos + 4)
    otherwise return .array~of(c2d(p~substr(pos + 1, 8)~reverse), pos + 9)
  end

::method lenstr private
  use strict arg p, pos
  v = self~lenenc(p, pos)
  return .array~of(p~substr(v[2], v[1]), v[2] + v[1])

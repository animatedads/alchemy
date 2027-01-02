/* CageMySql.cls -- NoSQLServer's own MySQL front on the card of a machine.
 * Architecture: Tom Dyer ("nosql provides its own fronts as mysql etc": no
 *   database server is written for the cage).
 * Coding: Claude (Fable 5.2), 2026-12-29. The front itself is msqlshim's
 *   MySQLWireServer, unchanged; its serve method (a real socket) is not called.
 *
 *   front = .MySqlFront~new(machine, folder)        port 3306
 *   front = .MySqlFront~new(machine, folder, 3307)
 *   front~stop
 * folder is a real folder: NoSQLServer keeps the database there.
 * Needs on the path of ooRexx: msqlshim (its package folder, for
 * src/MySQLDeflate.cls, and its src), NoSQLServer, alchemy_objects, oorexx_crypto.
 */
::requires "CageMachine.cls"
::requires "MySQLWireServer.cls"

::class MySqlFront public
::constant module_version "0.1-dev66"
::constant module_lastChanged "2026-12-29"
::attribute server         /* msqlshim's MySQLWireServer; server~engine is the database */
::attribute port

::method init
  expose machine sockets
  use strict arg machine, folder, port = 3306
  self~port = port
  sockets = .table~new
  self~server = .MySQLWireServer~new(folder, machine~host~ipAddress, port)
  self~server~running = .true
  ignore = machine~host~listen(port, self)
  machine~room~addService(self)

::method stop
  expose machine sockets
  ignore = machine~host~unlisten(self~port)
  do s over sockets~allItems; s~peerClosed; end
  self~server~running = .false
  machine~room~removeService(self)

/* ---- the listener of the card */
::method onConnect
  expose sockets
  use arg conn
  s = .CageSocket~new
  sockets[conn] = s; s~watchMain
  self~server~start("serveClient", s)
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

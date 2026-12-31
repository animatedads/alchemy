/* CageOs4.cls -- the database host server of an AlchemyOS4 on the card of a machine.
 * Architecture: Tom Dyer. Coding: Claude (Fable 5.2), 2026-12-29.
 * The server is AlchemyOS4's own As400DatabaseServer (Claude (Opus 5.6)), unchanged.
 * It is given what its own test gives it: a peer with a pipe in place of a socket.
 * A message that arrives on the card goes into the pipe, the server hears it, and
 * what it wrote goes back over the switch. No thread and no real socket.
 *
 *   front = .Os4DatabaseFront~new(machine, system, password)       port 8471
 *   front~stop
 * system is an As400System. password is the one that this front lets users in
 * with: a server of IBM i is given a proof of the password, and can compare it
 * only with a password that it knows (As400Host.cls says why).
 *
 * This is for a room made in ooRexx. In a Steel Cage the AlchemyOS4 is the
 * cage's own (kind as400), on the cage's own card; this class is not used there.
 */
::requires "CageMachine.cls"
::requires "As400System.cls"
::requires "As400HostDatabase.cls"

::class Os4DatabaseFront public
::constant module_version "0.1-dev48"
::constant module_lastChanged "2026-12-29"
::attribute server
::attribute port

::method init
  expose machine peers
  use strict arg machine, system, password, port = 8471
  self~port = port; peers = .table~new
  self~server = .As400DatabaseServer~new(system, .Os4Doorman~new(password), port)
  ignore = machine~host~listen(port, self)
  /* the port mapper of this card: it knows the one service that this front serves */
  ignore = machine~host~listen(449, .Os4MapperFront~new(machine, port))

::method stop
  expose machine peers
  ignore = machine~host~unlisten(self~port); ignore = machine~host~unlisten(449)
  do conn over peers~allIndexes; self~onClose(conn); end

::method onConnect
  expose machine peers
  use arg conn
  p = .As400HostPeer~new(.Os4Pipe~new, machine~host~ipAddress, "a machine of the cage")
  p~device = "DATABASE"
  self~server~peers~append(p); peers[conn] = p
  return "ok"

::method onData
  expose machine peers
  use arg conn, bytes
  p = peers~at(conn); if p == .nil then return "ok"
  p~socket~in = p~socket~in || bytes; p~socket~out = ""
  self~server~hear(p, p~socket)
  if p~socket~out \== "" then ignore = machine~host~tcpSendData(conn, p~socket~out)
  if \self~server~peers~hasItem(p) then do                  /* the server let it go */
    peers~remove(conn); if conn~state == "ESTABLISHED" then ignore = machine~host~tcpClose(conn)
  end
  return "ok"

::method onPeerClose
  use arg conn
  return self~onClose(conn)

::method onClose
  expose peers
  use arg conn
  p = peers~at(conn); if p == .nil then return "ok"
  peers~remove(conn)
  if self~server~peers~hasItem(p) then self~server~drop(p, "it hung up")
  return "ok"

/* the port mapper beside the front: "as-database" -> "+" and the port in four bytes; every other name -> "-" and four zero bytes,
   which is what AlchemyOS4's own port mapper answers */
::class Os4MapperFront public
::constant module_version "0.1-dev48"
::constant module_lastChanged "2026-12-29"
::method init
  expose machine port
  use strict arg machine, port
::method onConnect; return "ok"
::method onData
  expose machine port
  use arg conn, bytes
  if bytes~strip~strip("T", "00"x) == "as-database" then ignore = machine~host~tcpSendData(conn, "+" || d2c(port, 4))
  else ignore = machine~host~tcpSendData(conn, "-" || "00000000"x)
  return "ok"
::method onPeerClose; return "ok"
::method onClose; return "ok"

/* a socket without a network, as the test of the host servers has it */
::class Os4Pipe public
::attribute in
::attribute out
::method init; self~in = ""; self~out = ""
::method select; return 1
::method recv; b = self~in; self~in = ""; return b
::method send; use arg b; self~out = self~out || b; return b~length
::method close; return 0

/* who is let in: any profile of the system that can sign on, with the password of this front */
::class Os4Doorman public
::method init
  expose password
  use strict arg password
::method string; return "the front of the cage"
::method secretOf
  expose password
  return password
::method check
  expose password
  use arg user, given
  return given == password

/* A laboratory of AlchemyOS4 (As400Lab: its own switch, its systems, its real host servers) beside a room of machines.
   The servers of the laboratory do their work in turns; this gives them a turn whenever a client of the room waits.
     .Os4LabTurns~join(room, lab)
   A card of a machine is plugged into lab~switch like into any switch. */
::class Os4LabTurns public
::constant module_version "0.1-dev48"
::constant module_lastChanged "2026-12-29"
::method join class
  use strict arg room, lab
  t = self~new(lab); room~addService(t)
  return t
::method init
  expose lab
  use strict arg lab
::method pump
  expose lab
  ignore = lab~turn(0.001)

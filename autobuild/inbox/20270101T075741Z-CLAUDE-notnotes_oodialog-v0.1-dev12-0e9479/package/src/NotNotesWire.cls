/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesWire.cls: two devices exchange their copies over a network.  One   */
/* waits, the other calls it by its address.  Loaded when first asked for: a  */
/* web page has no sockets (see .NotNotesWires in NotNotesCopy.cls).          */
/*                                                                            */
/* Each message is its length, a line end, and its bytes.                     */
/*   waiting  -> notNotes wire 1, a challenge                                 */
/*   calling  -> EXCHANGE or JOIN, a challenge, the proof of both             */
/*   waiting  -> its proof, or NO                                             */
/*   waiting  -> its copy                                                     */
/*   calling  -> its copy            (EXCHANGE only)                          */
/*   waiting  -> what it took from it (EXCHANGE only)                         */
/* A proof is an HMAC with the sharing code, so the code is never sent and    */
/* nobody without it is given or can give a copy.  The copies are encrypted   */
/* and sealed themselves (NotNotesCopy), so the wire need not be.             */

::class NotNotesWire public
::constant GREETING "notNotes wire 1"
::constant LONGEST  33554432          -- bytes in one message
::constant PATIENCE 180               -- seconds: a phone hashes slowly

::method port class unguarded
  given = value("NOTNOTES_PORT", , "ENVIRONMENT")~strip
  if given~datatype("W") then return given
  return 47114

/* This device's address on its network.  A datagram socket is pointed at an */
/* address of the documentation range; nothing is sent, only the way there    */
/* is looked up.                                                              */
::method address class unguarded
  signal on syntax name none
  probe = .Socket~new("AF_INET", "SOCK_DGRAM")
  found = "127.0.0.1"
  if probe~connect(.InetAddress~new("192.0.2.1", 9)) \= -1 then do
    here = probe~getSockName
    if here \== .nil then found = here~address
  end
  probe~close
  return found
none:
  return "127.0.0.1"

::method init
  expose socket buffer
  use strict arg socket
  buffer = ""

::method sendMessage
  expose socket
  use strict arg text
  text = text~length || "0a"x || text
  do while text \== ""
    sent = socket~send(text~left(min(text~length, 65536)))
    if \sent~datatype("W") | sent <= 0 then raise syntax 93.900 array ("The other device is gone.")
    text = text~substr(sent + 1)
  end
::method receiveMessage
  expose socket buffer
  numeric digits 20
  do while buffer~pos("0a"x) = 0
    if buffer~length > 12 then raise syntax 93.900 array ("The other side does not speak notNotes.")
    self~more
  end
  parse var buffer size "0a"x buffer
  if \size~datatype("W") | size < 0 | size > self~LONGEST then raise syntax 93.900 array ("The other side does not speak notNotes.")
  parts = .mutableBuffer~new(buffer)
  do while parts~length < size
    buffer = ""
    self~more
    parts~append(buffer)
  end
  whole = parts~string
  buffer = whole~substr(size + 1)
  return whole~left(size)
::method more private
  expose socket buffer
  ready = .array~of(socket)
  if socket~select(ready, .array~new, .array~new, self~PATIENCE) \== 1 then raise syntax 93.900 array ("The other device does not answer.")
  got = socket~recv(65536)
  if got == .nil then raise syntax 93.900 array ("The other device is gone.")
  if got == "" then raise syntax 93.900 array ("The other device ended it.")
  buffer = buffer || got
::method close
  expose socket
  signal on any name gone
  socket~close
gone:

::method challenge class unguarded
  random = .NotNotesKeys~best~random(16)
  if random == "" then raise syntax 93.900 array ("This device gave no random numbers.")
  return random

/* ---- the side that calls ---------------------------------------------------- */
/* prover: an object with prove(text), such as the desk or a NotNotesJoin.    */
/* Answers the open wire once each side knows that the other has the code.    */
::method call class unguarded
  use strict arg address, wish, prover
  parse value address~strip with host ":" port
  if port == "" then port = self~port
  if \port~datatype("W") then raise syntax 93.900 array ("An address looks like 192.168.1.20")
  socket = .Socket~new
  signal on syntax name noAddress
  place = .InetAddress~new(host, port)
  signal off syntax
  if socket~connect(place) = -1 then do
    socket~close
    raise syntax 93.900 array ("No device is waiting at" host || ". Press Wait there first.")
  end
  wire = self~new(socket)
  signal on syntax name ended
  parse value wire~receiveMessage with greeting "0a"x theirs
  if greeting \== self~GREETING then raise syntax 93.900 array ("The other side does not speak notNotes, or another version of it.")
  mine = self~challenge
  wire~sendMessage(wish || "0a"x || mine || "0a"x || prover~prove("calling" wish theirs mine))
  proof = wire~receiveMessage
  if proof == "NO" then raise syntax 93.900 array ("The other device has another sharing code.")
  if \.CryptoUtils~secureEquals(proof, prover~prove("waiting" wish theirs mine)) then raise syntax 93.900 array ("The other device could not show that it has the code.")
  return wire
noAddress:
  socket~close
  raise syntax 93.900 array ("There is no device named" host || ".")
ended:
  why = condition("O")
  wire~close
  raise syntax 93.900 array (.NotNotesWire~reasonIn(why))

/* Both ways: take the other's copy, give mine.  A .NotNotesReplicated.       */
::method exchange class unguarded
  use strict arg address, desk, nodeId
  wire = self~call(address, "EXCHANGE", desk)
  signal on syntax name ended
  taken = desk~takeCopyText(nodeId, wire~receiveMessage)
  if taken == .nil then raise syntax 93.900 array (desk~reason)
  mine = desk~giveCopyText(nodeId)
  if mine == "" then raise syntax 93.900 array (desk~reason)
  wire~sendMessage(mine)
  answer = wire~receiveMessage
  wire~close
  if answer~word(1) \== "TOOK" then raise syntax 93.900 array ("The other device did not take this copy:" answer)
  return taken
ended:
  why = condition("O")
  wire~close
  raise syntax 93.900 array (.NotNotesWire~reasonIn(why))

/* A new device: only the copy.                                               */
::method fetch class unguarded
  use strict arg address, prover
  wire = self~call(address, "JOIN", prover)
  signal on syntax name ended
  text = wire~receiveMessage
  wire~close
  return text
ended:
  why = condition("O")
  wire~close
  raise syntax 93.900 array (.NotNotesWire~reasonIn(why))

::method reasonIn class unguarded
  use strict arg why
  if why~code == 93.900 & why~additional \== .nil then return why~additional[1]
  notNotesLogger()~warn("the wire: rc" why~rc "line" why~position why~errorText)
  return "It could not be done:" why~errorText

/* ---- the side that waits: one exchange, or until stop ---------------------- */
::class NotNotesWaiting public
::method init
  expose desk nodeId stopped said taken done
  use strict arg desk, nodeId
  stopped = .false
  done = .false
  said = ""
  taken = .nil
::attribute said get unguarded
::attribute taken get unguarded     -- the .NotNotesReplicated, .nil after a JOIN or nothing
::attribute done get unguarded
::method stop unguarded
  expose stopped
  stopped = .true

/* Waits and serves; answers when it is over.  Call it in an activity of its own. */
::method serve unguarded
  expose desk nodeId stopped said taken done
  signal on syntax name failed
  server = .Socket~new
  server~setOption("SO_REUSEADDR", 1)
  if server~bind(.InetAddress~new("INADDR_ANY", .NotNotesWire~port)) = -1 | server~listen(1) = -1 then
    raise syntax 93.900 array ("The port" .NotNotesWire~port "is in use on this device.")
  refused = 0
  do until stopped | done
    ready = .array~of(server)
    if server~select(ready, .array~new, .array~new, 1) \== 1 then iterate
    socket = server~accept
    if socket == .nil then iterate
    if \self~one(.NotNotesWire~new(socket)) then do
      refused += 1
      if refused >= 5 then raise syntax 93.900 array ("Five callers did not have the code. Waiting has ended.")
    end
  end
  server~close
  done = .true
  return
failed:
  said = .NotNotesWire~reasonIn(condition("O"))
  if server~isA(.Socket) then server~close
  done = .true

/* One caller.  .false: it did not have the code, or was not notNotes.        */
::method one private unguarded
  expose desk nodeId said taken done
  use strict arg wire
  known = .false
  signal on syntax name ended
  mine = .NotNotesWire~challenge
  wire~sendMessage(.NotNotesWire~GREETING || "0a"x || mine)
  parse value wire~receiveMessage with wish "0a"x theirs "0a"x proof
  if wish \== "EXCHANGE" & wish \== "JOIN" then raise syntax 93.900 array ("It asked for something else.")
  if \.CryptoUtils~secureEquals(proof, desk~prove("calling" wish mine theirs)) then do
    wire~sendMessage("NO")
    wire~close
    said = "A caller did not have the code."
    return .false
  end
  known = .true
  wire~sendMessage(desk~prove("waiting" wish mine theirs))
  said = "The other device is here..."
  copy = desk~giveCopyText(nodeId)
  if copy == "" then raise syntax 93.900 array (desk~reason)
  wire~sendMessage(copy)
  if wish == "JOIN" then said = "The other device has its copy."
  else do
    got = desk~takeCopyText(nodeId, wire~receiveMessage)
    if got == .nil then do
      wire~sendMessage(desk~reason)
      raise syntax 93.900 array (desk~reason)
    end
    wire~sendMessage("TOOK" got~summary)
    taken = got
    said = got~summary
  end
  wire~close
  done = .true
  return .true
ended:
  why = condition("O")
  wire~close
  said = .NotNotesWire~reasonIn(why)
  return known                        -- and go on waiting: it may call again
::method module_version
  return "0.1-dev12"
::method module_lastChanged
  return "2026-12-31"

::requires "socket.cls"
::requires "NotNotesCopy.cls"

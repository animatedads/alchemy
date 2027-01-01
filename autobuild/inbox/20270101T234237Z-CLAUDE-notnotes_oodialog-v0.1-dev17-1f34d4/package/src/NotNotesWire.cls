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
/*   waiting  -> notNotes wire 3, a challenge                                 */
/*   calling  -> EXCHANGE or JOIN, a challenge, the proof of both, its badge  */
/*   waiting  -> its proof, or NO; or a server's CANCELLED or LAPSED, proved  */
/* The badge names the key for a server, which has one for each person; a     */
/* device that waits has one code and does not read it.                       */
/*   JOIN:     waiting  -> its whole copy                                     */
/*   EXCHANGE: waiting  -> a list of what it has; calling -> the same         */
/*             waiting  -> how many copies come, then each; calling answers   */
/*             each with TOOK, or why not; then the other way round           */
/*             (TOOK and a sentence: a server took all but some documents)    */
/*             waiting  -> its list as it is now; calling -> the same         */
/* A copy holds only documents that the other's list lacks or has in another  */
/* revision, and is taken before the next one is sent.  When the line breaks, */
/* what was taken stays, and the next list does not ask for it again.         */
/* A proof is an HMAC with the sharing code, so the code is never sent and    */
/* nobody without it is given or can give a copy.  The copies are encrypted   */
/* and sealed themselves (NotNotesCopy), so the wire need not be.             */

::class NotNotesWire public
::constant GREETING "notNotes wire 3"
::constant LONGEST  67108864          -- bytes in one message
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
/* most: bytes; seconds: for the whole message, 0 as long as something comes. */
::method receiveMessage
  expose socket buffer until
  use strict arg most = (self~LONGEST), seconds = 0
  numeric digits 20
  until = 0
  if seconds > 0 then until = .DateTime~new~fullDate + seconds * 1000000
  do while buffer~pos("0a"x) = 0
    if buffer~length > 12 then raise syntax 93.900 array ("The other side does not speak notNotes.")
    self~more
  end
  parse var buffer size "0a"x buffer
  if \size~datatype("W") | size < 0 | size > most then raise syntax 93.900 array ("The other side does not speak notNotes.")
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
  expose socket buffer until
  numeric digits 20
  ready = .array~of(socket)
  patience = self~PATIENCE
  if until > 0 then patience = max(1, (until - .DateTime~new~fullDate) % 1000000)
  if until > 0 then if .DateTime~new~fullDate > until then raise syntax 93.900 array ("The other side is too slow.")
  if socket~select(ready, .array~new, .array~new, patience) \== 1 then raise syntax 93.900 array ("The other device does not answer.")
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
  wire~sendMessage(wish || "0a"x || mine || "0a"x || prover~prove("calling" wish theirs mine) || "0a"x || prover~badge)
  proof = wire~receiveMessage
  do word over .array~of("CANCELLED", "LAPSED")
    if .CryptoUtils~secureEquals(proof, prover~prove(word wish theirs mine)) then raise syntax 93.900 array (self~saidNo(word))
  end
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

/* A server that knows this key, and serves it no more.                       */
::method saidNo class unguarded
  use strict arg word
  if word == "LAPSED" then return "The office's subscription has ended. Everything stays on this device."
  return "The office has ended the key of this device. Everything stays on this device."
/* Both ways, and only what each lacks.  Each part is taken and answered      */
/* before the next one is sent, so what arrived stays when the line breaks.   */
/* A .NotNotesReplicated.  progress: an object with the message said, or .nil.*/
::method exchange class unguarded
  use strict arg address, desk, nodeId, progress = .nil
  wire = self~call(address, "EXCHANGE", desk)
  signal on syntax name ended
  tally = .NotNotesTally~new(desk, nodeId, progress)
  theirs = wire~receiveMessage
  wire~sendMessage(tally~inventory)
  tally~take(wire)
  tally~give(wire, theirs)
  /* what it has now: then nothing is left to send                            */
  tally~noteSent(wire~receiveMessage)
  wire~sendMessage(tally~inventory)
  wire~close
  return tally~result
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

/* ---- one exchange, on either side ------------------------------------------ */
::class NotNotesTally public
::method init
  expose desk nodeId progress came went conflicts other remark
  use strict arg desk, nodeId, progress
  remark = ""
  came = 0
  went = 0
  conflicts = .array~new
  other = "the other device"
::method inventory
  expose desk nodeId
  list = desk~inventory(nodeId)
  if list == "" then raise syntax 93.900 array (desk~reason)
  return list
/* A number, then so many copies; an answer after each.                       */
::method take
  expose desk nodeId progress came conflicts other
  use strict arg wire
  count = wire~receiveMessage
  if \count~datatype("W") then raise syntax 93.900 array (count)
  do part = 1 to count
    self~tell("Receiving" part "of" count)
    got = desk~takeCopyText(nodeId, wire~receiveMessage)
    if got == .nil then do
      wire~sendMessage(desk~reason)
      raise syntax 93.900 array (desk~reason)
    end
    wire~sendMessage(("TOOK" got~remark)~strip)
    other = got~firstId
    if other == nodeId then other = got~secondId
    came += got~changed
    do documentId over got~conflicts
      if \conflicts~hasItem(documentId) then conflicts~append(documentId)
    end
  end
::method give
  expose desk nodeId went remark
  use strict arg wire, theirs
  parts = desk~partsFor(nodeId, theirs)
  if parts == .nil then do
    wire~sendMessage(desk~reason)
    raise syntax 93.900 array (desk~reason)
  end
  wire~sendMessage(parts~items)
  do part = 1 to parts~items
    self~tell("Sending" part "of" parts~items)
    wire~sendMessage(parts[part])
    answer = wire~receiveMessage
    parse var answer word why
    if word == "TOOK" then do
      if why \== "" then remark = why
      went += 1
      iterate
    end
    raise syntax 93.900 array ("The other device did not take it:" answer)
  end
::method noteSent
  expose desk
  use strict arg theirs
  desk~noteSent(theirs)
::method tell private
  expose progress
  use strict arg text
  if progress \== .nil then progress~said = text
::method result
  expose nodeId came went conflicts other remark
  text = nodeId "<->" other || ":" came "came"
  if went = 0 & came = 0 & conflicts~items = 0 then text = nodeId "has what the other device has"
  else if went > 0 then text = text || ", ours went"
  if conflicts~items > 0 then text = text || "," conflicts~items "in conflict"
  if remark \== "" then text = text || "." remark
  return .NotNotesReplicated~new(nodeId, other, text, conflicts, came, remark)
::method module_version
  return "0.1-dev17"
::method module_lastChanged
  return "2027-01-01"

/* ---- sending by itself ------------------------------------------------------ */
/* In an activity of its own, as long as its person is signed in.  It tries   */
/* when something is not sent yet, and every five minutes for what is new at  */
/* the office.  Without coverage it tries again after 15 seconds, then after  */
/* twice as long each time, at most five minutes.                             */
::class NotNotesPost public
::method init
  expose desk nodeId address stopped said came conflicts last tries wait barred remark
  use strict arg desk, nodeId, address, wait = 15
  remark = ""
  barred = ""
  desk = desk~twin
  stopped = .false
  said = ""
  came = 0
  conflicts = .array~new
  last = ""
  tries = 0
::attribute said unguarded          -- what goes on, for a tally
::attribute tries get unguarded
::method stop unguarded
  expose stopped
  stopped = .true
/* How many documents came since this was asked last.                        */
::method news unguarded
  expose came
  count = came
  came = 0
  return count
::method conflicts unguarded
  expose conflicts
  found = conflicts
  conflicts = .array~new
  return found
/* One line for a person.                                                    */
::method state unguarded
  expose desk nodeId last barred remark
  if barred \== "" then return barred
  waiting = desk~unsent(nodeId)
  if waiting = 0 & last \== "" then return "The office has everything (" || last || ")."
  if waiting = 0 then return "Nothing to send."
  text = waiting "documents are not sent yet."
  if waiting = 1 then text = "1 document is not sent yet."
  if remark == "" then return text
  return text remark
::method start unguarded
  expose stopped
  reply
  self~work
::method work unguarded
  expose desk nodeId stopped wait tries
  pause = wait
  quiet = 300
  do until stopped
    if desk~who == .nil then leave
    if desk~unsent(nodeId) > 0 | quiet >= 300 then do
      /* what a server will not take is not offered again every moment        */
      good = self~once
      if good then good = desk~unsent(nodeId) = 0
      if good then do
        pause = wait
        quiet = 0
      end
      else do
        do pause while \stopped
          call SysSleep 1
        end
        pause = min(300, pause * 2)
        iterate
      end
    end
    do 3 while \stopped
      call SysSleep 1
    end
    quiet += 3
  end
::method once unguarded              -- .true when it was done
  expose desk nodeId address came conflicts last tries barred remark
  tries += 1
  signal on syntax name notNow
  got = .NotNotesWire~exchange(address, desk, nodeId, self)
  came += got~changed
  remark = got~remark
  conflicts~appendAll(got~conflicts)
  last = .DateTime~new~isoDate~substr(12, 5)
  barred = ""
  return .true
notNow:
  why = .NotNotesWire~reasonIn(condition("O"))
  barred = ""
  if why == .NotNotesWire~saidNo("LAPSED") | why == .NotNotesWire~saidNo("CANCELLED") then barred = why
  notNotesLogger()~info("not sent now:" why)
  return .false
::method module_version
  return "0.1-dev17"
::method module_lastChanged
  return "2027-01-01"

/* ---- the side that waits: one exchange, or until stop ---------------------- */
::class NotNotesWaiting public
::method init
  expose desk nodeId stopped said taken done always
  use strict arg desk, nodeId
  always = .false
  stopped = .false
  done = .false
  said = ""
  taken = .nil
::attribute said unguarded
::attribute taken get unguarded     -- the .NotNotesReplicated, .nil after a JOIN or nothing
::attribute done get unguarded
::attribute always unguarded        -- .true: an office; it stays for the next one
::method stop unguarded
  expose stopped
  stopped = .true

/* Waits and serves; answers when it is over.  Call it in an activity of its own. */
::method serve unguarded
  expose desk nodeId stopped said taken done always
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
      if refused >= 5 & always then do      -- an office does not leave for strangers: it makes them wait
        call SysSleep 30
        refused = 0
      end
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
/* A server finds these by the badge.                                         */
::method deskFor unguarded           -- .nil: nobody has that key
  expose desk
  use strict arg badge
  return desk
::method nodeFor unguarded
  expose nodeId
  use strict arg ours
  return nodeId
::method barred unguarded            -- "", CANCELLED or LAPSED
  use strict arg ours
  return ""
::method one unguarded
  expose said taken done always
  use strict arg wire
  known = .false
  signal on syntax name ended
  mine = .NotNotesWire~challenge
  wire~sendMessage(.NotNotesWire~GREETING || "0a"x || mine)
  parse value wire~receiveMessage(1000, 30) with wish "0a"x theirs "0a"x proof "0a"x badge
  if wish \== "EXCHANGE" & wish \== "JOIN" then raise syntax 93.900 array ("It asked for something else.")
  ours = self~deskFor(badge)
  good = .false
  if ours \== .nil then good = .CryptoUtils~secureEquals(proof, ours~prove("calling" wish mine theirs))
  if \good then do
    wire~sendMessage("NO")
    wire~close
    said = "A caller did not have the code."
    return .false
  end
  known = .true
  word = self~barred(ours)
  if word \== "" then do
    wire~sendMessage(ours~prove(word wish mine theirs))
    wire~close
    said = "A caller's key:" word
    return .true
  end
  nodeId = self~nodeFor(ours)
  wire~sendMessage(ours~prove("waiting" wish mine theirs))
  said = "The other device is here..."
  if wish == "JOIN" then do
    copy = ours~giveCopyText(nodeId)
    if copy == "" then raise syntax 93.900 array (ours~reason)
    wire~sendMessage(copy)
    said = "The other device has its copy."
  end
  else do
    tally = .NotNotesTally~new(ours, nodeId, self)
    wire~sendMessage(tally~inventory)
    theirs = wire~receiveMessage
    tally~give(wire, theirs)
    tally~take(wire)
    wire~sendMessage(tally~inventory)
    tally~noteSent(wire~receiveMessage)
    taken = tally~result
    said = taken~summary
  end
  wire~close
  done = \always
  return .true
ended:
  why = condition("O")
  wire~close
  said = .NotNotesWire~reasonIn(why)
  return known                        -- and go on waiting: it may call again
::method module_version
  return "0.1-dev17"
::method module_lastChanged
  return "2026-12-31"

::requires "socket.cls"
::requires "NotNotesCopy.cls"
::requires "NotNotesSignIn.cls"

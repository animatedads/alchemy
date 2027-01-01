/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesCopy.cls: what one device gives another.                           */

/* ---- what this device is among those that share an application ----------- */
/* The file APPLICATION.device: origin, the sharing code, the names of the    */
/* nodes here.  The origin is made once, on the first device, and goes with   */
/* every copy: two applications that were made apart never mix, though their  */
/* documents have the same numbers.  The code is what a joining device types, */
/* and the key that seals the copies.                                         */
::class NotNotesDevice public
::constant LETTERS "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"        -- 32, without I, O, 0 and 1

::method init
  expose file origin code nodes
  use strict arg file, nodes
  origin = ""
  code = ""
  stream = .stream~new(file)
  if stream~query("exists") == "" then return
  do line over stream~arrayIn
    parse var line word rest
    select case word
      when "origin" then origin = rest~strip
      when "code" then code = rest~strip
      when "nodes" then nodes = rest~makeArray(" ")
      otherwise nop
    end
  end
  stream~close
::attribute origin get
::attribute code get
::attribute nodes get
::method canShare
  expose origin code
  return origin \== "" & code \== ""

::method start                       -- the first device
  expose origin code nodes
  random = .NotNotesKeys~best~random(36)
  if random~length \= 72 then return .false
  self~keep(random~left(32), self~codeFrom(random~substr(33)), nodes)
  return .true
::method keep
  expose file origin code nodes
  use strict arg origin, code, nodes
  stream = .stream~new(file)
  stream~open("write replace")
  stream~lineOut("origin" origin)
  stream~lineOut("code" code)
  stream~lineOut("nodes" nodes~makeString("L", " "))
  stream~close

/* 20 letters, five random bits each: 100 bits.                               */
::method codeFrom private
  use strict arg hex
  code = ""
  do i = 1 to 20
    code ||= self~LETTERS~subChar(hex~substr(2 * i - 1, 2)~x2d // 32 + 1)
    if i // 4 = 0 & i < 20 then code ||= "-"
  end
  return code
/* A code as somebody typed it: small letters, blanks and hyphens do not matter */
::method tidyCode class
  use strict arg typed
  letters = typed~upper~changeStr(" ", "")~changeStr("-", "")
  if letters~length \= 20 then return ""
  if letters~verify(self~LETTERS) > 0 then return ""
  return letters~substr(1, 4)"-"letters~substr(5, 4)"-"letters~substr(9, 4)"-"letters~substr(13, 4)"-"letters~substr(17, 4)
/* "Tom's laptop" -> TOMS-LAPTOP-7F3A: two devices do not get one name.      */
::method nodeNameFrom class
  use strict arg typed
  name = ""
  do letter over typed~strip~upper~makeArray("")
    if letter~datatype("A") then name ||= letter
    else if letter == " " | letter == "-" then if name~right(1) \== "-" then name ||= "-"
  end
  name = name~strip("B", "-")~left(min(12, name~strip("B", "-")~length))~strip("T", "-")
  if name == "" then return ""
  random = .NotNotesKeys~best~random(2)
  if random == "" then return ""
  return name || "-" || random
::method module_version
  return "0.1-dev12"
::method module_lastChanged
  return "2026-12-31"

/* ---- the copy: four lines and a body ---------------------------------------- */
/*   notNotes copy 2 / ORIGIN / NONCE / SEAL / the body, in Base64 lines      */
/* The body is JSON, encrypted with ChaCha20 (RFC 8439); SEAL is HMAC-SHA256  */
/* of origin, nonce and the encrypted body.  Both keys are made from the      */
/* sharing code, which has 100 random bits.  A copy that was changed, or made */
/* by somebody without the code, is refused before it is opened.              */
/* (0.1-dev9 and dev10 wrote "copy 1", which was not encrypted.)              */
::class NotNotesCopy public
::constant FIRST_LINE "notNotes copy 2"
::constant END_LINE   "0a"x
::attribute origin get
::attribute node get
::attribute title get
::attribute made get
::attribute person get
::attribute design get               -- a .NotNotesDesign
::attribute state get                -- what AlchemyNotNotesNode exports

::method init
  expose origin node title made person design state
  use strict arg origin, node, person, design, state, made = (.DateTime~new~isoDate)
  title = design~title

::method hmac class                  -- HMAC-SHA256, 64 hexadecimal digits
  use strict arg key, text
  keys = .NotNotesKeys~best
  key = key~left(64, "00"x)
  inner = keys~sha256(bitxor(key, copies("36"x, 64)) || text)
  return keys~sha256(bitxor(key, copies("5c"x, 64)) || inner~x2c)~lower
::method seal class
  use strict arg origin, nonce, sealed, code
  return self~hmac(self~hmac(code, "notNotes seal" origin)~x2c, origin || self~END_LINE || nonce || self~END_LINE || sealed)
::method cipher class                -- the same both ways
  use strict arg origin, nonce, text, code
  return .NotNotesKeys~best~cipher(text, self~hmac(code, "notNotes encrypt" origin), nonce)

::method toText
  expose origin node made person design state
  use strict arg code
  body = .directory~new
  body["node"] = node
  body["made"] = made
  body["person"] = person
  body["design"] = design~toText
  body["state"] = state
  nonce = .NotNotesKeys~best~random(12)
  if nonce == "" then raise syntax 93.900 array ("This device gave no random numbers; no copy was made.")
  sealed = self~class~cipher(origin, nonce, .json~new~toJSON(body), code)
  lines = .array~of(self~class~FIRST_LINE, origin, nonce, self~class~seal(origin, nonce, sealed, code))
  letters = sealed~encodeBase64
  do i = 1 to letters~length by 76
    lines~append(letters~substr(i, min(76, letters~length - i + 1)))
  end
  return lines~makeString("L", self~class~END_LINE) || self~class~END_LINE
::method write
  use strict arg file, code
  stream = .stream~new(file)
  stream~open("write replace")
  stream~charOut(self~toText(code))
  stream~close

/* The copy in a file; else a text that says why not.                         */
::method read class
  use strict arg file, code
  if file~strip == "" then return "Name the file of the copy."
  stream = .stream~new(file)
  if stream~query("exists") == "" then return "There is no such file."
  signal on notReady name unreadable
  stream~open("read")
  text = stream~charIn(1, stream~chars)
  stream~close
  return self~fromText(text, code)
unreadable:
  return "This file could not be read."
::method fromText class
  use strict arg text, code
  signal on syntax name notACopy
  parse value text~changeStr("0d"x, "") with first (self~END_LINE) origin (self~END_LINE) nonce (self~END_LINE) seal (self~END_LINE) letters
  if first == "notNotes copy 1" then return "This copy was made by an earlier notNotes. Make it again with this one."
  if first \== self~FIRST_LINE then return "This is not a copy of notNotes."
  sealed = letters~changeStr(self~END_LINE, "")~space(0)~decodeBase64
  if \.CryptoUtils~secureEquals(self~seal(origin, nonce, sealed, code), seal~strip) then return "The code does not fit this copy, or the copy was changed."
  found = .json~new~fromJSON(self~cipher(origin, nonce, sealed, code))
  state = found["state"]
  do document over state["documents"]
    /* notNotes makes no scripts, so a copy that has one was not made by it  */
    if document["scriptHandlers"]~items > 0 then return "This copy has a script in it, and is refused."
  end
  design = .NotNotesDesign~fromText(found["design"])
  wrong = design~problems
  if wrong~items > 0 then return "The design in this copy cannot be used:" wrong[1]
  return self~new(origin, found["node"], found["person"], design, state, found["made"])
notACopy:
  notNotesLogger()~warn("a copy could not be read: line" sigl condition("C") condition("D"))
  return "This could not be read as a copy of notNotes."
::method module_version
  return "0.1-dev12"
::method module_lastChanged
  return "2026-12-31"

/* ---- are there sockets here? ------------------------------------------------ */
/* NotNotesWire.cls needs the rxsock library: a desktop and the Android app   */
/* have it, a web page has not.                                               */
::class NotNotesWires public
::method best class                  -- the class NotNotesWire, or .nil
  return self~classNamed("NOTNOTESWIRE")
::method classNamed class
  use strict arg name
  found = .local~at("NOTNOTES.WIRE")
  if found == .nil then do
    found = .directory~new
    signal on syntax name none
    loaded = .context~package~loadPackage("NotNotesWire.cls")
    loaded~publicClasses~at("NOTNOTESWIRE")~address            -- a page has the class and no library
    probe = loaded~importedClasses~at("SOCKET")~new
    probe~close
    found = loaded~publicClasses
  end
none:
  .local["NOTNOTES.WIRE"] = found
  return found~at(name)
/* What somebody typed: a file, or the address of a device?                   */
::method isAddress class
  use strict arg typed
  if self~best == .nil then return .false
  if typed~strip == "" | typed~pos("/") + typed~pos("\") > 0 then return .false
  if typed~lower~endsWith(".notnotes-copy") then return .false
  return stream(typed, "c", "query exists") == ""
::method module_version class
  return "0.1-dev12"
::method module_lastChanged class
  return "2026-12-31"

/* ---- another device begins with a copy ------------------------------------- */
/* Made and checked first; keep writes the files, once somebody who may has   */
/* signed in.                                                                 */
::class NotNotesJoin public
::method init
  expose copy code node reason
  use strict arg file, typedCode, deviceName
  copy = .nil
  code = .NotNotesDevice~tidyCode(typedCode)
  node = .NotNotesDevice~nodeNameFrom(deviceName)
  reason = ""
  if code == "" then reason = "The code has 20 letters and digits, in five groups of four."
  else if node == "" then reason = "Name this device, with letters or digits."
  if reason \== "" then return
  if .NotNotesWires~isAddress(file) then copy = self~fetched(file)
  else copy = .NotNotesCopy~read(file, code)
  if copy~isA(.String) then do
    reason = copy
    copy = .nil
  end
::attribute copy get
::attribute node get
::attribute reason get
::method prove                       -- to the device that is called
  expose code
  use strict arg text
  return .NotNotesCopy~hmac(code, "notNotes wire" text)
::method fetched private             -- from a device that waits
  expose code
  use strict arg address
  signal on syntax name failed
  return .NotNotesCopy~fromText(.NotNotesWires~best~fetch(address, self), code)
failed:
  return .NotNotesWires~best~reasonIn(condition("O"))
::method keep
  expose copy code node
  use strict arg dataDirectory
  stem = dataDirectory || "/" || copy~design~fileKey
  state = copy~state
  state["nodeId"] = node
  state["nextDocumentNumber"] = 0                 -- the numbers of a new name start again
  state["nextExternalNumber"] = 0
  self~write(stem || ".design.json", copy~design~toText)
  self~write(stem || "." || node || ".notnotes.json", .json~new~toJSON(state))
  .NotNotesDevice~new(stem || ".device", .array~of(node))~keep(copy~origin, code, .array~of(node))
::method write private
  use strict arg file, text
  stream = .stream~new(file)
  stream~open("write replace")
  stream~charOut(text)
  stream~close
::method module_version
  return "0.1-dev12"
::method module_lastChanged
  return "2026-12-31"

::requires "NotNotesKeys.cls"
::requires "NotNotesDesign.cls"
::requires "NotNotesLog.cls"
::requires "crypto.cls"
::requires "json.cls"

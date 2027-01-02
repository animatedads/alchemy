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
  self~keep(random~left(32), self~class~codeFrom(random~substr(33)), nodes)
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

/* A code by itself, for a server's key; "" without random numbers.           */
::method newCode class
  random = .NotNotesKeys~best~random(20)
  if random~length \= 40 then return ""
  return self~codeFrom(random)
/* 20 letters, five random bits each: 100 bits.                               */
::method codeFrom class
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
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- the copy: four lines and a body ---------------------------------------- */
/*   notNotes copy 2 / ORIGIN / NONCE / SEAL / the body, in Base64 lines      */
/* The body is JSON, encrypted with ChaCha20 (RFC 8439); SEAL is HMAC-SHA256  */
/* of origin, nonce and the encrypted body.  Both keys are made from the      */
/* sharing code, which has 100 random bits.  A copy that was changed, or made */
/* by somebody without the code, is refused before it is opened.              */
/* (0.1-dev9 and dev10 wrote "copy 1", which was not encrypted.)              */
/* When documents have files, the first line is "notNotes copy 3", and after  */
/* the body come a line with - and the files, in Base64 lines: packed as id   */
/* and bytes, encrypted with HMAC-SHA256 in counter mode, because ChaCha20    */
/* written in ooRexx takes 8 seconds for 1 MB and this takes 1.  The seal is  */
/* made with a key of its own and is over both parts.                         */
/* "notNotes copy 4" is as copy 3, and the body is encrypted like the files:  */
/* what a desktop or the Android app writes (0.1-dev19).  2000 documents took */
/* a minute and a half with ChaCha20 and take a few seconds with this.  A web */
/* page has no native SHA-256, goes on writing 2 and 3, and reads all three.  */
::class NotNotesCopy public
::constant FIRST_LINE "notNotes copy 2"
::constant FILES_LINE "notNotes copy 3"
::constant FAST_LINE  "notNotes copy 4"
::constant MOST_FILES 41943040       -- bytes of all files in one copy
::constant END_LINE   "0a"x
::attribute origin get
::attribute node get
::attribute title get
::attribute made get
::attribute person get
::attribute design get               -- a .NotNotesDesign
::attribute state get                -- what AlchemyNotNotesNode exports
::attribute rights                   -- from a server: KEY, the person, and what the key may; else ""

::method init
  expose origin node title made person design state rights
  use strict arg origin, node, person, design, state, made = (.DateTime~new~isoDate)
  rights = ""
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
::method sealBoth class
  use strict arg origin, nonce, sealed, files, code
  return self~hmac(self~hmac(code, "notNotes seal 3" origin)~x2c, origin || self~END_LINE || nonce || self~END_LINE || sealed~length || self~END_LINE || sealed || files)
/* Another key for each use, so nothing fits where it was not made for.       */
::method sealFast class
  use strict arg origin, nonce, sealed, files, code
  return self~hmac(self~hmac(code, "notNotes seal 4" origin)~x2c, origin || self~END_LINE || nonce || self~END_LINE || sealed~length || self~END_LINE || sealed || files)
::method fastCipher class
  use strict arg origin, nonce, text, code, what = "body"
  return .NotNotesKeys~best~streamCipher(text, self~hmac(code, "notNotes" what origin), nonce)
::method fileCipher class            -- the same both ways
  use strict arg origin, nonce, text, code
  return .NotNotesKeys~best~streamCipher(text, self~hmac(code, "notNotes files" origin), nonce)
/* The ids of the attached files that an exported document points at.         */
::method linksIn class
  use strict arg document
  found = .array~new
  do field over document["fields"]
    value = field["value"]
    if value~isA(.Directory) then if value["kind"] == "EXTERNAL_LINK" then found~append(value["externalId"])
  end
  return found
/* Which attached files do the documents of an exported state point at?       */
::method pointedAt class
  use strict arg state
  found = .set~new
  do document over state["documents"]
    do externalId over self~linksIn(document)
      found~put(externalId)
    end
  end
  return found
::method lines private class
  use strict arg bytes
  letters = bytes~encodeBase64
  lines = .array~new
  do i = 1 to letters~length by 76
    lines~append(letters~substr(i, min(76, letters~length - i + 1)))
  end
  return lines~makeString("L", self~END_LINE) || self~END_LINE
::method cipher class                -- the same both ways
  use strict arg origin, nonce, text, code
  return .NotNotesKeys~best~cipher(text, self~hmac(code, "notNotes encrypt" origin), nonce)

::method toText
  expose origin node made person design state rights
  use strict arg code
  body = .directory~new
  body["node"] = node
  body["made"] = made
  body["person"] = person
  if rights \== "" then body["rights"] = rights
  body["design"] = design~toText
  files = self~filesApart
  body["state"] = state
  nonce = .NotNotesKeys~best~random(12)
  if nonce == "" then raise syntax 93.900 array ("This device gave no random numbers; no copy was made.")
  end = self~class~END_LINE
  if .NotNotesKeys~best~isStrong then do
    sealed = self~class~fastCipher(origin, nonce, .json~new~toJSON(body), code)
    if files \== "" then files = self~class~fileCipher(origin, nonce, files, code)
    return self~class~FAST_LINE || end || origin || end || nonce || end || self~class~sealFast(origin, nonce, sealed, files, code) || end || self~class~lines(sealed) || "-" || end || self~class~lines(files)
  end
  sealed = self~class~cipher(origin, nonce, .json~new~toJSON(body), code)
  if files == "" then return self~class~FIRST_LINE || end || origin || end || nonce || end || self~class~seal(origin, nonce, sealed, code) || end || self~class~lines(sealed)
  files = self~class~fileCipher(origin, nonce, files, code)
  return self~class~FILES_LINE || end || origin || end || nonce || end || self~class~sealBoth(origin, nonce, sealed, files, code) || end || self~class~lines(sealed) || "-" || end || self~class~lines(files)

/* The bytes of the files out of the state: packed, or "" when there are none.*/
/* Files that no document has any more are left out of the copy.              */
/* A short text for the other device alone, in one line: nonce, seal, and     */
/* the encrypted text in hexadecimal digits.                                  */
::method wrap class
  use strict arg origin, text, code
  nonce = .NotNotesKeys~best~random(12)
  if nonce == "" then raise syntax 93.900 array ("This device gave no random numbers.")
  sealed = self~fastCipher(origin, nonce, "short" || self~END_LINE || text, code, "list")
  return nonce self~seal(origin, nonce, sealed, code) sealed~c2x
::method unwrap class                -- .nil when it is not good
  use strict arg origin, line, code
  parse var line nonce seal sealed .
  if \sealed~datatype("X") then return .nil
  sealed = sealed~x2c
  if \.CryptoUtils~secureEquals(self~seal(origin, nonce, sealed, code), seal) then return .nil
  parse value self~fastCipher(origin, nonce, sealed, code, "list") with first (self~END_LINE) text
  if first \== "short" then return .nil
  return text
::method filesApart private
  expose state
  pointed = self~class~pointedAt(state)
  kept = .array~new
  packed = .array~new
  total = 0
  do external over state["externals"]
    if \pointed~hasIndex(external["externalId"]) then iterate
    kept~append(external)
    if external["contentHex"] == .nil then iterate
    bytes = external["contentHex"]~x2c
    external["contentHex"] = .nil
    total += bytes~length
    packed~append(external["externalId"])
    packed~append(bytes)
  end
  state["externals"] = kept
  if total > self~class~MOST_FILES then raise syntax 93.900 array ("The files in these documents are too much for one copy: more than" self~class~MOST_FILES % 1048576 "MB.")
  return .NotNotesPack~of(packed)
/* And back.  "": done; else what is wrong.                                   */
::method filesBack private class
  use strict arg state, packed
  given = .directory~new
  texts = .NotNotesPack~items(packed)
  do i = 1 to texts~items by 2
    given[texts[i]] = texts[i + 1]
  end
  do external over state["externals"]
    externalId = external["externalId"]
    /* the id names a file on this device                                     */
    if externalId~verify(xrange("ALNUM") || "-/") > 0 then return "This copy has a file with a name that is refused."
    if given~hasIndex(externalId) then external["contentHex"] = given[externalId]~c2x
  end
  return ""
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
  if \.array~of(self~FIRST_LINE, self~FILES_LINE, self~FAST_LINE)~hasItem(first) then return "This is not a copy of notNotes."
  files = ""
  if first \== self~FIRST_LINE then do
    between = self~END_LINE || "-" || self~END_LINE
    parse var letters letters (between) files
    files = files~changeStr(self~END_LINE, "")~space(0)~decodeBase64
  end
  sealed = letters~changeStr(self~END_LINE, "")~space(0)~decodeBase64
  if first == self~FAST_LINE then right = self~sealFast(origin, nonce, sealed, files, code)
  else if first == self~FILES_LINE then right = self~sealBoth(origin, nonce, sealed, files, code)
  else right = self~seal(origin, nonce, sealed, code)
  if \.CryptoUtils~secureEquals(right, seal~strip) then return "The code does not fit this copy, or the copy was changed."
  if first == self~FAST_LINE then body = self~fastCipher(origin, nonce, sealed, code)
  else body = self~cipher(origin, nonce, sealed, code)
  found = .json~new~fromJSON(body)
  state = found["state"]
  if files \== "" then files = self~fileCipher(origin, nonce, files, code)
  wrong = self~filesBack(state, files)
  if wrong \== "" then return wrong
  do document over state["documents"]
    /* notNotes makes no scripts, so a copy that has one was not made by it  */
    if document["scriptHandlers"]~items > 0 then return "This copy has a script in it, and is refused."
  end
  design = .NotNotesDesign~fromText(found["design"])
  wrong = design~problems
  if wrong~items > 0 then return "The design in this copy cannot be used:" wrong[1]
  copy = self~new(origin, found["node"], found["person"], design, state, found["made"])
  if found~hasIndex("rights") then copy~rights = found["rights"]
  return copy
notACopy:
  notNotesLogger()~warn("a copy could not be read: line" sigl condition("C") condition("D"))
  return "This could not be read as a copy of notNotes."
::method module_version
  return "0.1-dev19"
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
  return "0.1-dev19"
::method module_lastChanged class
  return "2026-12-31"

/* ---- another device begins with a copy ------------------------------------- */
/* Made and checked first; keep writes the files, once somebody who may has   */
/* signed in.                                                                 */
::class NotNotesJoin public
::method init
  expose copy code node reason address
  use strict arg file, typedCode, deviceName
  address = ""
  copy = .nil
  code = .NotNotesDevice~tidyCode(typedCode)
  node = .NotNotesDevice~nodeNameFrom(deviceName)
  reason = ""
  if code == "" then reason = "The code has 20 letters and digits, in five groups of four."
  else if node == "" then reason = "Name this device, with letters or digits."
  if reason \== "" then return
  if .NotNotesWires~isAddress(file) then do
    copy = self~fetched(file)
    address = file~strip
  end
  else copy = .NotNotesCopy~read(file, code)
  if copy~isA(.String) then do
    reason = copy
    copy = .nil
  end
::attribute copy get
::attribute node get
::attribute reason get
::attribute address get             -- "" when it began with a file
::method prove                       -- to the device that is called
  expose code
  use strict arg text
  return .NotNotesCopy~hmac(code, "notNotes wire" text)
::method badge                       -- whose code it is, for a server
  return self~prove("badge")~left(16)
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
  if copy~rights \== "" then self~write(stem || ".rights", copy~rights || "0a"x)
::method write private
  use strict arg file, text
  stream = .stream~new(file)
  stream~open("write replace")
  stream~charOut(text)
  stream~close
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

::requires "NotNotesKeys.cls"
::requires "NotNotesJournal.cls"
::requires "NotNotesDesign.cls"
::requires "NotNotesLog.cls"
::requires "crypto.cls"
::requires "json.cls"

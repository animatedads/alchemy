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
  return "0.1-dev10"
::method module_lastChanged
  return "2026-12-31"

/* ---- the copy: a file of three lines and a body ---------------------------- */
/*   notNotes copy 1 / ORIGIN / SEAL / the body, JSON                         */
/* SEAL is HMAC-SHA256 of the origin and the body with the sharing code: a    */
/* copy that was changed, or made by somebody without the code, is refused.   */
/* The body can be read by anybody who has the file.                          */
::class NotNotesCopy public
::constant FIRST_LINE "notNotes copy 1"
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

::method seal class
  use strict arg origin, body, code
  keys = .NotNotesKeys~best
  key = code~left(64, "00"x)
  inner = keys~sha256(bitxor(key, copies("36"x, 64)) || origin || self~END_LINE || body)
  return keys~sha256(bitxor(key, copies("5c"x, 64)) || inner~x2c)~lower

::method write
  expose origin node made person design state
  use strict arg file, code
  body = .directory~new
  body["node"] = node
  body["made"] = made
  body["person"] = person
  body["design"] = design~toText
  body["state"] = state
  text = .json~new~toJSON(body)
  stream = .stream~new(file)
  stream~open("write replace")
  stream~charOut(self~class~FIRST_LINE || self~class~END_LINE || origin || self~class~END_LINE)
  stream~charOut(self~class~seal(origin, text, code) || self~class~END_LINE || text)
  stream~close

/* The copy in a file; else a text that says why not.                         */
::method read class
  use strict arg file, code
  if file~strip == "" then return "Name the file of the copy."
  stream = .stream~new(file)
  if stream~query("exists") == "" then return "There is no such file."
  signal on syntax name notACopy
  signal on notReady name notACopy
  stream~open("read")
  text = stream~charIn(1, stream~chars)
  stream~close
  parse var text first (self~END_LINE) origin (self~END_LINE) seal (self~END_LINE) body
  if first \== self~FIRST_LINE then return "This file is not a copy of notNotes."
  if \.CryptoUtils~secureEquals(self~seal(origin, body, code), seal) then return "The code does not fit this copy, or the copy was changed."
  found = .json~new~fromJSON(body)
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
  notNotesLogger()~warn("the copy" file "could not be read: line" sigl condition("C") condition("D"))
  return "This file could not be read as a copy of notNotes."
::method module_version
  return "0.1-dev10"
::method module_lastChanged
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
  copy = .NotNotesCopy~read(file, code)
  if copy~isA(.String) then do
    reason = copy
    copy = .nil
  end
::attribute copy get
::attribute node get
::attribute reason get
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
  return "0.1-dev10"
::method module_lastChanged
  return "2026-12-31"

::requires "NotNotesKeys.cls"
::requires "NotNotesDesign.cls"
::requires "NotNotesLog.cls"
::requires "crypto.cls"
::requires "json.cls"

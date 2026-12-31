/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesJournal.cls: what was done, by whom, one line each, in one file    */
/* that is only added to.  Each line carries the SHA-256 of itself and of the */
/* line before, so a line changed, taken out or moved is found by check.      */
/* Limit: whoever can write the file can cut lines off its end, or make the   */
/* whole of it again.  The hash finds accidents and simple changes; it is not */
/* a signature.                                                               */

/* ---- several texts as one, exactly (the guard passes texts only) --------- */
::class NotNotesPack public
::method of class                   -- an Array of strings -> one string
  use strict arg texts
  packed = .mutableBuffer~new
  do text over texts
    packed~append(text~length, ":", text)
  end
  return packed~string
::method items class                -- and back
  use strict arg packed
  texts = .array~new
  at = 1
  do while at <= packed~length
    colon = packed~pos(":", at)
    if colon = 0 then raise syntax 93.900 array ("not a packed text")
    size = packed~substr(at, colon - at)
    if \size~datatype("W") then raise syntax 93.900 array ("not a packed text")
    if colon + size > packed~length then raise syntax 93.900 array ("a packed text is cut short")
    texts~append(packed~substr(colon + 1, size))
    at = colon + 1 + size
  end
  return texts
::method module_version class
  return "0.1-dev10"
::method module_lastChanged class
  return "2026-12-31"

::class NotNotesEntry public
::method init
  expose number time person action nodeId documentId revision details
  use strict arg number, time, person, action, nodeId, documentId, revision, details
::attribute number get
::attribute time get
::attribute person get
::attribute action get              -- CREATED CHANGED APPROVED REJECTED REFERRED REPLICATED DESIGNED SIGNEDIN SIGNEDOUT REFUSED ...
::attribute nodeId get
::attribute documentId get
::attribute revision get
::attribute details get             -- an Array of texts, such as "Status: Active -> On hold"
::method module_version
  return "0.1-dev10"
::method module_lastChanged
  return "2026-12-31"

::class NotNotesJournal public
::constant START "notNotes journal 1"
::method init
  expose file last number
  use strict arg file
  last = self~START
  number = 0
  stream = .stream~new(file)
  if stream~query("exists") == "" then return
  stream~open("read")
  do while stream~lines > 0
    line = stream~lineIn
    if line~strip == "" then iterate
    last = line~word(line~words)
    number += 1
  end
  stream~close
::attribute number get

::method add
  expose file last number
  use strict arg person, action, nodeId = "", documentId = "", revision = "", details = (.array~new)
  number += 1
  parts = .array~of(number, .DateTime~new~isoDate, person, action, nodeId, documentId, revision)
  parts~appendAll(details)
  body = .NotNotesPack~of(parts)~encodeBase64
  last = .NotNotesKeys~best~sha256(last body)
  stream = .stream~new(file)
  stream~open("write append")
  stream~lineOut(body last)
  stream~close
  return number

/* The entries, newest first; of one document when it is named.               */
::method entries
  expose file
  use strict arg documentId = "", most = 500
  found = .array~new
  stream = .stream~new(file)
  if stream~query("exists") == "" then return found
  lines = stream~arrayIn
  stream~close
  do i = lines~items to 1 by -1
    if found~items >= most then leave
    entry = self~read(lines[i])
    if entry == .nil then iterate
    if documentId \== "" then if entry~documentId \== documentId then iterate
    found~append(entry)
  end
  return found
::method read private
  use strict arg line
  signal on syntax name notALine
  texts = .NotNotesPack~items(line~word(1)~decodeBase64)
  if texts~items < 7 then return .nil
  details = texts~section(8)
  return .NotNotesEntry~new(texts[1], texts[2], texts[3], texts[4], texts[5], texts[6], texts[7], details)
notALine:
  return .nil

/* 0: every line is as it was written; else the number of the first that is not */
::method check
  expose file
  before = self~START
  keys = .NotNotesKeys~best
  stream = .stream~new(file)
  if stream~query("exists") == "" then return 0
  lines = stream~arrayIn
  stream~close
  number = 0
  do line over lines
    if line~strip == "" then iterate
    number += 1
    if line~words \= 2 then return number
    parse var line body digest
    if keys~sha256(before body) \== digest then return number
    before = digest
  end
  return 0
::method module_version
  return "0.1-dev10"
::method module_lastChanged
  return "2026-12-31"

::requires "NotNotesKeys.cls"

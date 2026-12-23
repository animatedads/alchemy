/* CmTeachSpace.cls -- Cornerman Teach under the Cornerman core: one tenant's lessons and journal kept in the
 * plugin context's own stores (CmPluginContext~store), in place of Teach's files.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 21 Dec 2026. Package oorexx_cornerman_teach v0.1-dev3.
 * Expectations TC04, TC09 (REQ-00013731). Stores declared in cornerman.plugin.json: lessons, journal (ZONED).
 * A lesson is plain JSON here: the core's export reads stores verbatim, and at-rest encryption of ZONED stores
 * is the core's (plugin design 2.10, G2; draft, not in core dev23). Nothing here calls the file system.     */
::options digits 20

::class CmTeachCtxSpace public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-21"
::attribute ctx get

::method init
  expose ctx lessons journal
  use strict arg ctx
  lessons = ctx~store("lessons")
  journal = ctx~store("journal")
  if lessons == .nil | journal == .nil then raise syntax 88.900 array("teach: the context gave no lessons or journal store")

::method get
  expose lessons
  use strict arg id
  return lessons~get(id)

::method put
  expose lessons
  use strict arg id, text
  if \lessons~put(id, text) then raise syntax 88.900 array("teach: the lesson store refused" id)

::method remove
  /* .true when a lesson was there */
  expose lessons
  use strict arg id
  had = lessons~get(id) \== .nil
  if had then x = lessons~remove(id)
  return had

::method ids
  expose lessons
  out = .Array~new
  do e over lessons~entries
    out~append(e["key"])
  end
  return out

::method journalLines
  /* in order: the key is the line's sequence number, zero-padded */
  expose journal
  out = .Array~new
  do e over journal~entries
    out~append(e["value"])
  end
  return out

::method journalAppend
  expose journal
  use strict arg seq, line
  if \journal~put(seq~right(12, "0"), line) then raise syntax 88.900 array("teach: the journal store refused line" seq)

::method event
  /* a Record event: the core keeps the digest of the text, never the text */
  expose ctx
  use strict arg type, text
  return ctx~record(type, text)

::method log
  expose ctx
  use strict arg text
  return ctx~log(text)

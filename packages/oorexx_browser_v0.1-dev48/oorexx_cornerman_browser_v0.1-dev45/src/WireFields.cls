/* WireFields.cls - names and values as one text, both ways, for the door between
   a µMI and its MI. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec
   2026, lane cornerman-browser. A value may hold any bytes. The text comes from a
   machine that has met hostile pages, so reading is strict.
   For each field: length of the name, a blank, length of the value, a colon,
   the name, the value.                                                     */
::class WireFields public
::constant module_version "0.1-dev41"
::constant module_lastChanged "2027-01-02"
::method pack class
  use strict arg fields
  out = .MutableBuffer~new
  do k over fields~allIndexes~sort
    v = fields[k]
    if v~identityHash == .nil~identityHash then v = ""
    v = v~string
    out~append(k~length v~length || ":" || k || v)
  end
  return out~string
/* a directory, or an error is raised */
::method unpack class
  use strict arg text, most = 40
  out = .directory~new
  at = 1
  do while at <= text~length
    stop = text~pos(":", at)
    if stop = 0 | stop - at > 24 then return self~bad("no lengths")
    parse value text~substr(at, stop - at) with nk nv more
    if \nk~datatype("W") | \nv~datatype("W") | more \== "" then return self~bad("bad lengths")
    if nk < 1 | nk > 64 | nv < 0 then return self~bad("bad lengths")
    if stop + nk + nv > text~length then return self~bad("it ends too early")
    k = text~substr(stop + 1, nk)
    if out~hasIndex(k) then return self~bad("a name comes twice")
    out[k] = text~substr(stop + 1 + nk, nv)
    if out~items > most then return self~bad("too many fields")
    at = stop + 1 + nk + nv
  end
  return out
::method bad class private
  use strict arg why
  raised = .array~of("the fields cannot be read:" why)
  raise syntax 93.900 additional (raised)

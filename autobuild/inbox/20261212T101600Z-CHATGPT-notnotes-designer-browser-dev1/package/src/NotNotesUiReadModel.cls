/* Read-only UI projection over a trusted, bounded NOTNOTES.READ client facade.
 * Architecture: Tom Dyer. Implementation: ChatGPT, 12 December 2026.
 * The UI does not see live documents, credentials or the SecurityManager. */
::class NotNotesUiReadModel public
::attribute state get
::attribute total get

::method init
  expose client entries current state total
  use strict arg client
  if client==.nil then raise syntax 93.900 array("A host-owned read-only client facade is required")
  entries=.Array~new
  current=.nil
  state="DISCONNECTED"
  total=0

::method entries
  expose entries
  out=.Array~new
  do row over entries
    out~append(row~copy)
  end
  return out

::method current
  expose current
  if current==.nil then return .nil
  return current~copy

::method refresh
  expose client entries current state total
  use strict arg start=0, count=50
  if \datatype(start,"W") | \datatype(count,"W") then return self~refuse("BAD_RANGE")
  if start<0 | count<1 | count>100 then return self~refuse("BAD_RANGE")
  reply=client~list(start,count)
  if reply==.nil then return self~refuse("NO_REPLY")
  if \reply~isA(.Directory) then return self~refuse("BAD_REPLY")
  if reply["ok"]\==.true then return self~refuse("DENIED")
  value=reply["value"]
  if value==.nil then return self~refuse("BAD_REPLY")
  if \value~isA(.Directory) then return self~refuse("BAD_REPLY")
  if value["CONTRACT"]\=="MININOTES.SEMANTIC_COLLECTION/1" then return self~refuse("BAD_CONTRACT")
  sourceRows=value["ROWS"]
  if sourceRows==.nil then return self~refuse("BAD_ROWS")
  if \sourceRows~isA(.Array) then return self~refuse("BAD_ROWS")
  if sourceRows~items>count then return self~refuse("BAD_ROWS")
  if \datatype(value["TOTAL"],"W") then return self~refuse("BAD_TOTAL")
  clean=.Array~new
  do sourceRow over sourceRows
    if sourceRow==.nil then return self~refuse("BAD_ROW")
    if \sourceRow~isA(.Directory) then return self~refuse("BAD_ROW")
    if \sourceRow~hasIndex("KEY") | \sourceRow~hasIndex("IDENTITY") then return self~refuse("BAD_ROW")
    if sourceRow["KEY"]=="" | sourceRow["IDENTITY"]=="" then return self~refuse("BAD_ROW")
    row=.Directory~new
    do field over .Array~of("KEY","IDENTITY","REVISION","TITLE","STATUS","FORM")
      if sourceRow~hasIndex(field) then row[field]=sourceRow[field]
    end
    clean~append(row)
  end
  entries=clean
  current=.nil
  total=value["TOTAL"]
  state="READY"
  return .true

::method choose
  expose client entries current state
  use strict arg key, identity
  current=.nil
  selected=.false
  do row over entries
    if row["KEY"]==key & row["IDENTITY"]==identity then selected=.true
  end
  if \selected then do
    state="NO_SELECTION"
    return .false
  end
  reply=client~read(key)
  if reply==.nil then return self~refuse("NO_REPLY")
  if \reply~isA(.Directory) then return self~refuse("BAD_REPLY")
  if reply["ok"]\==.true then return self~refuse("DENIED")
  value=reply["value"]
  if value==.nil then return self~refuse("BAD_DOCUMENT")
  if \value~isA(.Directory) then return self~refuse("BAD_DOCUMENT")
  if value["KEY"]\==key | value["IDENTITY"]\==identity then return self~refuse("IDENTITY_MISMATCH")
  out=.Directory~new
  do field over .Array~of("KEY","IDENTITY","FORM","TITLE","STATUS")
    if value~hasIndex(field) then out[field]=value[field]
  end
  current=out
  state="READY"
  return .true

::method refuse private
  expose entries current state total
  use strict arg reason
  entries=.Array~new
  current=.nil
  total=0
  state=reason
  return .false

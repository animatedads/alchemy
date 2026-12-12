/* Native tests for the renderer-neutral NotNotes read-only UI model. */
fails=0; checks=0
port=.TestReadPort~new
ui=.NotNotesUiReadModel~new(port)
call check "initially no documents", ui~entries~items=0 & ui~state=="DISCONNECTED"
call check "bounded authenticated list", ui~refresh(0,2)
call check "document rows", ui~entries~items=2 & ui~total=2
call check "document identity retained", ui~entries[1]["IDENTITY"]=="ID-1"
call check "no client-injected extra key", \ui~entries[1]~hasIndex("TOKEN")
copy=ui~entries; copy[1]["TITLE"]="Tampered"
call check "projection copy cannot change model", ui~entries[1]["TITLE"]=="First"
call check "choose by key and identity", ui~choose("NK-1","ID-1")
doc=ui~current
call check "detail projection whitelisted", doc["TITLE"]=="First" & \doc~hasIndex("TOKEN")
call check "reject wrong identity before backend", \ui~choose("NK-1","ID-HACK")
call check "wrong identity clears details", ui~current==.nil & ui~state=="NO_SELECTION"
call check "invalid window refused", \ui~refresh(0,101) & ui~state=="BAD_RANGE"
call check "invalid window has no stale rows", ui~entries~items=0
call check "recover from invalid range", ui~refresh(0,2)
port~deny=.true
call check "role revoked on next read", \ui~choose("NK-1","ID-1")
call check "revocation clears all prior projected data", ui~current==.nil & ui~entries~items==0 & ui~state=="DENIED"
port~deny=.false
port~malformed=.true
call check "malformed server collection refused", \ui~refresh(0,2) & ui~state=="BAD_CONTRACT"
port~malformed=.false
call check "fresh authorized list", ui~refresh(0,2)
port~swapped=.true
call check "server key/identity mismatch refused", \ui~choose("NK-1","ID-1") & ui~state=="IDENTITY_MISMATCH"
call check "mismatched response clears list and detail", ui~entries~items=0 & ui~current==.nil
port~swapped=.false
call check "new authenticated session view", ui~refresh(0,2)
call check "other key selects", ui~choose("NK-2","ID-2") & ui~current["TITLE"]=="Second"
say "NOTNOTES_UI_READ_MODEL" checks-fails "/" checks "PASS"
if fails>0 then exit 1
exit 0

check: procedure expose checks fails
  use strict arg message, passed
  checks+=1
  if passed then say "PASS" message
  else do
    say "FAIL" message
    fails+=1
  end
  return

::class TestReadPort public
::attribute deny
::attribute malformed
::attribute swapped
::method init
  expose deny malformed swapped
  deny=.false; malformed=.false; swapped=.false
::method refused
  ans=.Directory~new
  ans["ok"]=.false
  ans["code"]="DENIED"
  return ans
::method list
  expose deny malformed
  use strict arg start,count
  if deny then return self~refused
  rows=.Array~new
  do n=1 to 2
    row=.Directory~new
    row["KEY"]="NK-"||n
    row["IDENTITY"]="ID-"||n
    row["REVISION"]=1
    if n=1 then row["TITLE"]="First"
    else row["TITLE"]="Second"
    row["STATUS"]="DRAFT"; row["FORM"]="Note"
    row["TOKEN"]="SECRET_MUST_NOT_LEAK"
    rows~append(row)
  end
  payload=.Directory~new
  payload["CONTRACT"]="MININOTES.SEMANTIC_COLLECTION/1"
  if malformed then payload["CONTRACT"]="WRONG"
  payload["ROWS"]=rows
  payload["COUNT"]=rows~items
  payload["TOTAL"]=rows~items
  answer=.Directory~new
  answer["ok"]=.true; answer["value"]=payload
  return answer
::method read
  expose deny swapped
  use strict arg key
  if deny then return self~refused
  value=.Directory~new
  value["KEY"]=key
  if swapped then value["IDENTITY"]="ID-FORGED"
  else if key=="NK-1" then value["IDENTITY"]="ID-1"
  else value["IDENTITY"]="ID-2"
  if key=="NK-1" then value["TITLE"]="First"
  else value["TITLE"]="Second"
  value["FORM"]="Note"; value["STATUS"]="DRAFT"; value["TOKEN"]="SECRET_MUST_NOT_LEAK"
  answer=.Directory~new; answer["ok"]=.true; answer["value"]=value
  return answer
::requires "NotNotesUiReadModel.cls"

/* Real WireUIApplication and WireUIView, with a host-owned read fixture. */
client=.WireReadFixture~new
view=.WireUIView~new("notnotes/session-1","documents")
app=.NotNotesWireReadApplication~new("notnotes","session-1","web-1",view,client)
call check app~refresh(0,2)~ok,"initial protected page"
call check view~instance("list")["slots"]["items"]~items==2,"semantic collection populated"
fixtureDir=value("WIRE_TEST_DIR",,"ENVIRONMENT")
if fixtureDir<>"" then do
  definitions=.array~new
  do key over .array~of("NN.ROOT@1","NN.LIST@1","NN.DETAIL@1","NN.PREV@1","NN.NEXT@1")
    definitions~append(app~definition(key)~asWire)
  end
  call writeJson fixtureDir||"/definitions.json",definitions
  call writeJson fixtureDir||"/snapshot.json",app~snapshot
end
revision=view~revision
message=actionMessage("NOTNOTES.SELECT_DOCUMENT","list",revision)
message["detail"]=.directory~new
message["detail"]["key"]="PR-1"
message["detail"]["identity"]="FORGED"
reply=app~receive(message)
call check reply~ok,"Wire selection accepted"
if fixtureDir<>"" then call writeJson fixtureDir||"/selection.json",reply~value
call check client~lastKey=="PR-1","selection uses current page"
call check view~instance("detail")["slots"]["value"]=="PR-1 — Request 1 — PENDING","detail projected"
call check \view~instance("list")["slots"]["items"][1]~hasIndex("secret"),"private data excluded"
reply=app~receive(message)
call check \reply~ok & reply~code=="STALE_UI_ACTION","stale action rejected"
message=actionMessage("NOTNOTES.READ.NEXT","next",view~revision)
reply=app~receive(message)
call check \reply~ok & reply~code=="ACTION_NOT_AVAILABLE_AT_REVISION","disabled navigation rejected"
message=actionMessage("NOTNOTES.APPROVE","list",view~revision)
reply=app~receive(message)
call check \reply~ok & reply~code=="ACTION_NOT_BOUND_TO_ELEMENT","mutation not bound"
message=actionMessage("NOTNOTES.SELECT_DOCUMENT","list",view~revision)
message["sessionId"]="other"
reply=app~receive(message)
call check \reply~ok & reply~code=="SESSION_OWNERSHIP_MISMATCH","foreign session rejected"
message=actionMessage("NOTNOTES.SELECT_DOCUMENT","list",view~revision)
message["detail"]=.directory~new; message["detail"]["key"]="PR-999"
reply=app~receive(message)
call check \reply~ok & reply~code=="NO_SELECTION","unknown key rejected"
reply=app~refresh(0,1)
call check reply~ok,"bounded first page"
reply=app~receive(actionMessage("NOTNOTES.READ.NEXT","next",view~revision))
call check reply~ok,"next page accepted"
call check view~instance("list")["slots"]["items"][1]["key"]=="PR-2","next page projects correct key"
reply=app~receive(actionMessage("NOTNOTES.READ.PREVIOUS","previous",view~revision))
call check reply~ok,"previous page accepted"
call check view~instance("list")["slots"]["items"][1]["key"]=="PR-1","previous page restored"
reply=app~refresh(0,2)
client~revoke
message=actionMessage("NOTNOTES.SELECT_DOCUMENT","list",view~revision)
message["detail"]=.directory~new; message["detail"]["key"]="PR-1"
reply=app~receive(message)
call check reply~ok & reply~code=="DENIED","denial returns clearing patch"
call check view~instance("list")["slots"]["items"]~items==0,"revocation clears rows"
call check view~instance("detail")["slots"]["value"]=="","revocation clears detail"
reply=app~invalidate
call check reply~ok,"host closes session"
reply=app~refresh(0,2)
call check \reply~ok & reply~code=="SESSION_CLOSED","closed session cannot reopen"
say "NOTNOTES_WIRE_APPLICATION_PASS"
exit 0

actionMessage: procedure
  use strict arg action,instance,revision
  m=.directory~new
  m["type"]="UI_ACTION"
  m["applicationId"]="notnotes"
  m["sessionId"]="session-1"
  m["accessPointId"]="web-1"
  m["viewRef"]="notnotes/session-1"
  m["elementInstance"]=instance
  m["action"]=action
  m["renderedRevision"]=revision
  return m
check: procedure
  use strict arg truth,label
  if \truth then raise syntax 88.900 array("FAIL "||label)
  say "PASS "||label
  return
writeJson: procedure
  use strict arg path,document
  call lineout path,.json~toJSON(document)
  call stream path,"c","close"
  return

::class WireReadFixture
::attribute lastKey get
::method init
  expose denied lastKey
  denied=.false
  lastKey=""
::method revoke
  expose denied
  denied=.true
::method list
  expose denied
  use strict arg start,count
  reply=.directory~new; reply["ok"]=\denied
  if denied then return reply
  value=.directory~new
  value["CONTRACT"]="MININOTES.SEMANTIC_COLLECTION/1"
  value["TOTAL"]=2
  rows=.array~new
  do i=1 to 2
    if i<=start | rows~items>=count then iterate
    row=.directory~new
    row["KEY"]="PR-"||i; row["IDENTITY"]="STORE/DOC/"||i
    row["REVISION"]=3; row["TITLE"]="Request "||i
    row["FORM"]="Purchase"; row["STATUS"]="PENDING"; row["secret"]="private"
    rows~append(row)
  end
  value["ROWS"]=rows; reply["value"]=value
  return reply
::method read
  expose denied lastKey
  use strict arg key
  lastKey=key
  reply=.directory~new; reply["ok"]=\denied
  if denied then return reply
  value=.directory~new
  value["KEY"]=key; value["IDENTITY"]="STORE/DOC/"||key~substr(4)
  value["TITLE"]="Request "||key~substr(4)
  value["FORM"]="Purchase"; value["STATUS"]="PENDING"
  reply["value"]=value
  return reply
::requires "NotNotesWireReadApplication.cls"
::requires "json.cls"

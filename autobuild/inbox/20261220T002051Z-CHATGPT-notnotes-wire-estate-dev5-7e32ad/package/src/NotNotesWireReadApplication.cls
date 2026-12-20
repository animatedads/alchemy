/* One Wire UI application per authenticated host session. Browser events
 * select a key from the current authorised page. The host-owned read model
 * supplies its identity and rechecks it on the protected read. */
::class NotNotesWireReadApplication subclass WireUIApplication public
::method init
  expose port closed
  use strict arg applicationId, sessionId, accessPointId, view, trustedClient
  self~init:super(applicationId,sessionId,accessPointId,view,.nil)
  port=.NotNotesWireEstateReadPort~new(trustedClient)
  closed=.false
  defs=.array~of( -
    .WireUIElementDefinition~new("NN.ROOT","1","PANEL"), -
    .WireUIElementDefinition~new("NN.LIST","1","SEMANTIC_COLLECTION","NOTNOTES.SELECT_DOCUMENT"), -
    .WireUIElementDefinition~new("NN.DETAIL","1","TEXT"), -
    .WireUIElementDefinition~new("NN.PREV","1","ACTION_BUTTON","NOTNOTES.READ.PREVIOUS"), -
    .WireUIElementDefinition~new("NN.NEXT","1","ACTION_BUTTON","NOTNOTES.READ.NEXT"))
  sub=.WireUISubscription~new("NOTNOTES.READ","1","Protected document browser")
  do definition over defs
    r=self~registerDefinition(definition)
    if \r~ok then raise syntax 88.900 array("definition rejected")
    sub~addDefinition(definition~definitionKey)
  end
  sub~activate
  self~addSubscription(sub)
  slots=.table~new
  r=view~createInstance("documents","NN.ROOT@1",slots)
  if \r~ok then raise syntax 88.900 array("root rejected")
  slots=.table~new
  slots["action"]="NOTNOTES.SELECT_DOCUMENT"
  slots["items"]=.array~new
  slots["ariaLabel"]="NotNotes documents"
  r=view~createInstance("list","NN.LIST@1",slots,"documents")
  if \r~ok then raise syntax 88.900 array("list rejected")
  slots=.table~new
  slots["value"]=""
  r=view~createInstance("detail","NN.DETAIL@1",slots,"documents")
  if \r~ok then raise syntax 88.900 array("detail rejected")
  do name over .array~of("previous","next")
    if name=="previous" then do
      key="NN.PREV@1"; action="NOTNOTES.READ.PREVIOUS"; label="Previous"
    end
    else do
      key="NN.NEXT@1"; action="NOTNOTES.READ.NEXT"; label="Next"
    end
    slots=.table~new
    slots["action"]=action; slots["label"]=label; slots["enabled"]=.false
    r=view~createInstance(name,key,slots,"documents")
    if \r~ok then raise syntax 88.900 array("navigation rejected")
  end
  self~markActions(.false,.false,.false)

/* A successful result carries the patch even when the read was denied.
 * The host must deliver it to clear any previously rendered data. */
::method refresh
  expose port closed
  use strict arg start=0, count=50
  if closed then return .WireUIResult~failure("SESSION_CLOSED")
  ok=port~page(start,count)
  r=self~publishView
  if \r~ok then return r
  if \ok then return .WireUIResult~success(r~value,port~snapshot["state"])
  return r

/* Terminal for this application instance. The host retires its transport
 * session after delivering the clearing patch. */
::method invalidate
  expose port closed
  closed=.true
  port~invalidate
  return self~publishView

::method dispatchSemanticAction
  expose port closed
  use strict arg action, message
  if closed then return .WireUIResult~failure("SESSION_CLOSED")
  snap=port~snapshot
  select
    when action=="NOTNOTES.READ.NEXT" then do
      if snap["limit"]<1 | snap["offset"]+snap["limit"]>=snap["totalCount"] then -
        return .WireUIResult~failure("PAGE_UNAVAILABLE")
      return self~refresh(snap["offset"]+snap["limit"],snap["limit"])
    end
    when action=="NOTNOTES.READ.PREVIOUS" then do
      if snap["limit"]<1 | snap["offset"]<1 then return .WireUIResult~failure("PAGE_UNAVAILABLE")
      return self~refresh(max(0,snap["offset"]-snap["limit"]),snap["limit"])
    end
    when action=="NOTNOTES.SELECT_DOCUMENT" then do
      detail=message["detail"]
      if detail==.nil then return .WireUIResult~failure("IDENTITY_REQUIRED")
      if \detail~hasMethod("HASINDEX") then return .WireUIResult~failure("IDENTITY_REQUIRED")
      if \detail~hasIndex("key") then return .WireUIResult~failure("IDENTITY_REQUIRED")
      matches=0
      do row over snap["rows"]
        if row["key"]==detail["key"] then do
          matches=matches+1
          identity=row["identity"]
          key=row["key"]
        end
      end
      if matches<>1 then return .WireUIResult~failure("NO_SELECTION")
      ok=port~choose(key,identity)
      r=self~publishView
      if \r~ok then return r
      if \ok then return .WireUIResult~success(r~value,port~snapshot["state"])
      return r
    end
    otherwise return .WireUIResult~failure("ACTION_NOT_IMPLEMENTED",action)
  end

::method publishView private
  expose port closed
  snap=port~snapshot
  items=.array~new
  detail=""
  if snap["state"]=="READY" then do
    do row over snap["rows"]
      item=.directory~new
      item["key"]=row["key"]
      item["title"]=row["title"]
      item["form"]=row["type"]
      item["status"]=row["status"]
      items~append(item)
    end
    selected=snap["detail"]
    if selected\==.nil then detail=selected["key"]||" — "||selected["title"]||" — "||selected["status"]
  end
  previous=.false; nextPage=.false; selectable=.false
  if \closed & snap["state"]=="READY" then do
    previous=(snap["offset"]>0)
    nextPage=(snap["offset"]+snap["limit"]<snap["totalCount"])
    selectable=(items~items>0)
  end
  updates=.table~new
  slots=.table~new; slots["items"]=items
  updates["list"]=slots
  slots=.table~new; slots["value"]=detail
  updates["detail"]=slots
  slots=.table~new; slots["enabled"]=previous; updates["previous"]=slots
  slots=.table~new; slots["enabled"]=nextPage; updates["next"]=slots
  r=self~view~setSlotsAcross(updates)
  if \r~ok then return r
  self~markActions(selectable,previous,nextPage)
  return r

::method markActions private
  use strict arg selectable,previous,nextPage
  view=self~view
  view~setActionAvailable("list","NOTNOTES.SELECT_DOCUMENT",selectable)
  view~setActionAvailable("previous","NOTNOTES.READ.PREVIOUS",previous)
  view~setActionAvailable("next","NOTNOTES.READ.NEXT",nextPage)

::requires "NotNotesWireEstateReadPort.cls"
::requires "WireUIApplication.cls"
::requires "WireUIView.cls"
::requires "WireUIElementDefinition.cls"
::requires "WireUISubscription.cls"

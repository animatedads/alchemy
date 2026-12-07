/* WIRE-UI/0.1 access-point boundary. No business/storage/authentication authority.
   Accepts decoded, trusted-session messages; transport and admission are external.
   Static PANEL/LABEL/BUTTON/TEXT_INPUT projections only. Unsupported semantics fail
   closed rather than silently degrading into a different application. */
::class WireWindowsEstateBridge public
::attribute revision get
::attribute blocked get
::attribute faultCode get
::method init
  expose applicationId sessionId accessPointId viewRef revision blocked faultCode profile manifestId manifest cache requested instances order pending outbound plans sequence
  use strict arg applicationId,sessionId,accessPointId,viewRef
  revision=-1; blocked=.true; faultCode=""
  profile=""; manifestId=""; manifest=.table~new; cache=.table~new; requested=.set~new
  instances=.table~new; order=.array~new; pending=.array~new; outbound=.array~new; plans=.table~new; sequence=0

::method field private
  use strict arg t,k,default=.nil
  if t==.nil then return default
  if \t~hasMethod("HASINDEX") then return default
  if t~hasIndex(k) then return t[k]
  return default

::method copy private
  use strict arg v,depth=0
  if depth>24 then raise syntax 93.900 array("WIRE nesting limit")
  if v==.nil then return .nil
  if v~isA(.Table) | v~isA(.Directory) then do
    t=.table~new
    do k over v~allIndexes; t[k]=self~copy(v[k],depth+1); end
    return t
  end
  if v~isA(.Array) then do
    a=.array~new
    do x over v; a~append(self~copy(x,depth+1)); end
    return a
  end
  if \v~isA(.String) then raise syntax 93.900 array("WIRE scalar required")
  return v

::method equal private
  use strict arg a,b
  if a==.nil | b==.nil then return a==b
  if a~isA(.Table) | a~isA(.Directory) then do
    if \(b~isA(.Table) | b~isA(.Directory)) then return .false
    if a~items<>b~items then return .false
    do k over a~allIndexes
      if \b~hasIndex(k) then return .false
      if \self~equal(a[k],b[k]) then return .false
    end
    return .true
  end
  if a~isA(.Array) then do
    if \b~isA(.Array) then return .false
    if a~items<>b~items then return .false
    do i=1 to a~items
      if \self~equal(a[i],b[i]) then return .false
    end
    return .true
  end
  if \b~isA(.String) then return .false
  return a==b

::method message private
  expose applicationId sessionId accessPointId sequence
  use strict arg type
  sequence+=1
  m=.table~new
  m["type"]=type; m["protocolVersion"]="WIRE-UI/0.1"
  m["applicationId"]=applicationId; m["sessionId"]=sessionId; m["accessPointId"]=accessPointId
  m["messageId"]=accessPointId":"sessionId":"sequence
  return m

::method hello
  m=self~message("UI_HELLO")
  caps=.table~new; caps["uiToolkit"]="WIN32"; caps["pointerClass"]="fine"
  m["renderCapabilities"]=caps; m["capabilityFingerprint"]="wire-win32-abi6"
  return m

::method drainOutbound
  expose outbound
  out=outbound; outbound=.array~new
  return out

::method fail private
  expose blocked faultCode pending outbound viewRef revision plans requested
  blocked=.true; pending=.array~new; plans=.table~new; requested=.set~new
  /* Coalesce repeated faults. A good snapshot resets the fence. */
  if faultCode=="" then do
    outbound=.array~new
    m=self~message("UI_RESYNC_REQUEST"); m["viewRef"]=viewRef
    m["renderedRevision"]=revision; m["reason"]=arg(1)
    outbound~append(m)
  end
  faultCode=arg(1)
  return .false

::method accept
  use strict arg input
  signal on syntax name malformed
  m=self~copy(input)
  if self~field(m,"protocolVersion","")\=="WIRE-UI/0.1" then return self~fail("WIRE_PROTOCOL_VERSION")
  select
    when m["type"]=="UI_RENDER_PROFILE" | m["type"]=="UI_DEFINITION_MANIFEST" then return self~acceptManifest(m)
    when m["type"]=="UI_DEFINITION" then return self~acceptDefinition(m)
    when m["type"]=="UI_VIEW_SNAPSHOT" | m["type"]=="UI_VIEW_PATCH" then return self~acceptView(m)
    when m["type"]=="OBSERVATION_PLAN" then return self~acceptPlan(m)
    when m["type"]=="SUBSCRIPTION_STATE" then return self~acceptSubscription(m)
    otherwise return self~fail("WIRE_MESSAGE_UNSUPPORTED")
  end
malformed:
  return self~fail("WIRE_MESSAGE_INVALID")

::method acceptManifest private
  expose profile manifestId manifest cache requested instances pending blocked
  use strict arg m
  newProfile=self~field(m,"profileId",""); newId=self~field(m,"manifestId","")
  refs=self~field(m,"definitions",.nil)
  if newProfile=="" | newId=="" | refs==.nil then return self~fail("DEFINITION_MANIFEST_INVALID")
  if \refs~isA(.Array) then return self~fail("DEFINITION_MANIFEST_INVALID")
  if refs~items>2048 then return self~fail("DEFINITION_MANIFEST_TOO_LARGE")
  next=.table~new
  do ref over refs
    id=self~field(ref,"id",""); version=self~field(ref,"version",""); addr=self~field(ref,"contentAddress","")
    key=id"@"version
    if id=="" | version=="" | addr=="" | next~hasIndex(key) then return self~fail("DEFINITION_MANIFEST_INVALID")
    next[key]=ref
    if cache~hasIndex(key) then if cache[key]["contentAddress"]\==addr then return self~fail("DEFINITION_IMMUTABILITY_VIOLATION")
  end
  if newId==manifestId then do
    if newProfile\==profile | \self~equal(next,manifest) then return self~fail("DEFINITION_MANIFEST_REUSE")
  end
  else requested=.set~new
  profile=newProfile; manifestId=newId; manifest=next
  do inst over instances~allItems
    key=inst["definitionKey"]
    if \manifest~hasIndex(key) then return self~fail("COMMITTED_VIEW_DEAUTHORISED")
  end
  self~requestCold
  return self~replay

::method requestCold private
  expose manifest cache requested manifestId profile outbound
  refs=.array~new
  keys=manifest~allIndexes; keys~sort
  do key over keys
    if cache~hasIndex(key) | requested~hasIndex(key) then iterate
    refs~append(self~copy(manifest[key])); requested~put(key)
  end
  if refs~items>0 then do
    m=self~message("UI_DEFINITION_REQUIRED"); m["manifestId"]=manifestId; m["profileId"]=profile
    m["definitions"]=refs; outbound~append(m)
  end

::method hasResources private
  use strict arg d
  do key over .array~of("resourceBindings","resourceBinding","resourceRef")
    v=self~field(d,key,.nil)
    if v\==.nil then do
      if v~hasMethod("ITEMS") then do
        if v~items>0 then return .true
      end
      else return .true
    end
  end
  return .false

::method acceptDefinition private
  expose manifest cache profile
  use strict arg m
  id=self~field(m,"definitionId",""); version=self~field(m,"definitionVersion","")
  key=id"@"version
  if id=="" | version=="" | self~field(m,"definitionKey","")\==key then return self~fail("DEFINITION_INVALID")
  if \manifest~hasIndex(key) then return self~fail("DEFINITION_NOT_AUTHORISED")
  if self~field(m,"profileId","")\==profile then return self~fail("DEFINITION_PROFILE_MISMATCH")
  if self~field(m,"contentAddress","")\==manifest[key]["contentAddress"] then return self~fail("DEFINITION_ADDRESS_MISMATCH")
  if self~hasResources(m) | self~hasResources(self~field(m,"metadata",.nil)) then return self~fail("RESOURCE_AUTHORITY_UNAVAILABLE")
  /* profile/delivery metadata is not immutable definition content. */
  d=self~copy(m); d~remove("profileId"); d~remove("messageId")
  if cache~hasIndex(key) then do
    if \self~equal(cache[key],d) then return self~fail("DEFINITION_IMMUTABILITY_VIOLATION")
  end
  else cache[key]=d
  return self~replay

::method acceptView private
  expose viewRef revision pending blocked faultCode
  use strict arg m
  if self~field(m,"viewRef","")\==viewRef then return self~fail("VIEW_MISMATCH")
  if m["type"]=="UI_VIEW_SNAPSHOT" then do
    nr=self~field(m,"revision",-1)
    if \datatype(nr,"W") then return self~fail("REVISION_INVALID")
    if nr<0 | nr<revision then return self~fail("STALE_SNAPSHOT")
    pending=.array~of(m); blocked=.true
  end
  else do
    if faultCode\=="" & pending~items==0 then return .false
    if pending~items>=32 then return self~fail("DEFINITION_BARRIER_LIMIT")
    pending~append(m)
  end
  return self~replay

::method replay private
  expose pending blocked
  do while pending~items>0
    m=pending[1]
    if m["type"]=="UI_VIEW_SNAPSHOT" then status=self~commitSnapshot(m)
    else status=self~commitPatch(m)
    if status=="WAIT" then do
      blocked=.true
      self~requestCold
      return .true
    end
    if status=="FAIL" then return .false
    pending~delete(1)
  end
  return .true

::method supported private
  use strict arg d,root
  p=d["primitive"]
  if root then return p=="PANEL"
  return .array~of("LABEL","TEXT","BUTTON","TEXT_INPUT")~hasItem(p)

::method commitSnapshot private
  expose manifest cache instances order revision blocked faultCode
  use strict arg m
  data=self~field(m,"instances",.nil)
  if data==.nil then do; self~fail("SNAPSHOT_INVALID"); return "FAIL"; end
  if \data~isA(.Array) then do; self~fail("SNAPSHOT_INVALID"); return "FAIL"; end
  if data~items<1 | data~items>128 then do; self~fail("SNAPSHOT_SIZE_INVALID"); return "FAIL"; end
  next=.table~new; ordered=.array~new
  root=self~field(m,"rootInstanceId",""); missing=.false
  do inst over data
    id=self~field(inst,"instanceId",""); key=self~field(inst,"definitionKey","")
    parent=self~field(inst,"parentId","")
    if \self~safeId(id) | next~hasIndex(id) | \manifest~hasIndex(key) then do
      self~fail("SNAPSHOT_INSTANCE_INVALID"); return "FAIL"
    end
    if ordered~items==0 then do
      if id\==root | parent\=="" then do; self~fail("SNAPSHOT_PARENT_INVALID"); return "FAIL"; end
    end
    else if parent\==root then do; self~fail("SNAPSHOT_PARENT_UNSUPPORTED"); return "FAIL"; end
    if \cache~hasIndex(key) then missing=.true
    else if \self~supported(cache[key],id==root) then do; self~fail("PRIMITIVE_UNSUPPORTED"); return "FAIL"; end
    slots=self~field(inst,"slots",.nil)
    if slots==.nil then do; self~fail("SLOTS_REQUIRED"); return "FAIL"; end
    if \self~validSlots(slots) then do; self~fail("SLOT_INVALID"); return "FAIL"; end
    next[id]=inst; ordered~append(id)
  end
  if missing then return "WAIT"
  if m["revision"]==revision then do
    if \self~equal(next,instances) | \self~equal(ordered,order) then do
      self~fail("SNAPSHOT_REVISION_REUSE"); return "FAIL"
    end
  end
  instances=next; order=ordered; revision=m["revision"]; blocked=.false; faultCode=""
  return "OK"

::method safeId private
  use strict arg id
  if id=="" then return .false
  return pos("|",id)==0 & pos("0a"x,id)==0 & pos("0d"x,id)==0 & pos("00"x,id)==0

::method validSlots private
  use strict arg slots
  if \(slots~isA(.Table) | slots~isA(.Directory)) then return .false
  do k over .array~of("visible","enabled")
    if slots~hasIndex(k) then if slots[k]\==.true & slots[k]\==.false then return .false
  end
  do k over .array~of("text","title","label")
    if slots~hasIndex(k) then do
      v=slots[k]
      if \v~isA(.String) then return .false
      if pos("0a"x,v)>0 | pos("0d"x,v)>0 | pos("00"x,v)>0 then return .false
    end
  end
  return .true

::method commitPatch private
  expose revision instances blocked faultCode
  use strict arg m
  if faultCode\=="" | revision<0 then do; self~fail("SNAPSHOT_REQUIRED"); return "FAIL"; end
  prev=self~field(m,"previousRevision",-1); nr=self~field(m,"newRevision",-1)
  if \datatype(prev,"W") | \datatype(nr,"W") then do; self~fail("REVISION_INVALID"); return "FAIL"; end
  if prev<>revision | nr<>revision+1 then do; self~fail("REVISION_GAP"); return "FAIL"; end
  ops=self~field(m,"operations",.nil)
  if ops==.nil then do; self~fail("PATCH_INVALID"); return "FAIL"; end
  if \ops~isA(.Array) then do; self~fail("PATCH_INVALID"); return "FAIL"; end
  if ops~items<1 | ops~items>512 then do; self~fail("PATCH_SIZE_INVALID"); return "FAIL"; end
  next=self~copy(instances)
  do op over ops
    id=self~field(op,"instanceId",""); slot=self~field(op,"slot","")
    if op["op"]\=="SET_SLOT" | \next~hasIndex(id) | slot=="" | \op~hasIndex("value") then do
      self~fail("PATCH_OPERATION_UNSUPPORTED"); return "FAIL"
    end
    next[id]["slots"][slot]=self~copy(op["value"])
    if \self~validSlots(next[id]["slots"]) then do; self~fail("SLOT_INVALID"); return "FAIL"; end
  end
  instances=next; revision=nr; blocked=.false
  return "OK"

::method layout
  expose blocked instances order cache
  if blocked then return ""
  out=""
  do id over order
    i=instances[id]; p=cache[i["definitionKey"]]["primitive"]
    if i["parentId"]=="" then p="WINDOW"
    else if p=="TEXT" then p="LABEL"
    /* No inline application copy in the native definition. */
    out ||= id"|"p"|"i["parentId"]"|" || "0a"x
  end
  return out

::method stateEnvelope
  expose blocked revision instances order
  if blocked then return "WIRE_ESTATE"
  out="WIRE_REVISION|"revision
  do id over order
    slots=instances[id]["slots"]
    do k over .array~of("visible","enabled")
      v=self~field(slots,k,.true)
      if v then value="true"; else value="false"
      out ||= "0a"x || "WIRE_STATE|"id"|"k"|"value
    end
    v=self~field(slots,"text",self~field(slots,"label",self~field(slots,"title","")))
    out ||= "0a"x || "WIRE_STATE|"id"|text|"v
  end
  return out

::method captureAction
  expose blocked revision instances viewRef cache
  use strict arg source,trigger,eventRevision,detailKey="",detailValue=""
  if blocked | eventRevision<>revision | \instances~hasIndex(source) then return .nil
  instance=instances[source]
  if cache[instance["definitionKey"]]["primitive"]\=="BUTTON" then return .nil
  if instance["parentId"]=="" then return .nil
  parentSlots=instances[instance["parentId"]]["slots"]
  if \self~field(parentSlots,"visible",.true) | \self~field(parentSlots,"enabled",.true) then return .nil
  slots=instance["slots"]
  if \self~field(slots,"enabled",.true) | \self~field(slots,"visible",.true) then return .nil
  if trigger\=="Click" & trigger\=="Activate" then return .nil
  action=self~field(slots,"action","")
  if action=="" then return .nil
  detail=.table~new
  if detailKey\=="" then do
    /* The static access-point slice has no native text binding. */
    return .nil
  end
  workspace=self~field(slots,"workspaceRef","")
  if workspace\=="" then do
    ctx=self~field(slots,"workspaceContext",.nil)
    if ctx==.nil then return .nil
    if self~field(ctx,"workspaceRef","")\==workspace then return .nil
    detail["workspaceContext"]=self~copy(ctx)
  end
  m=self~message("UI_ACTION")
  m["viewRef"]=viewRef; m["elementInstance"]=source; m["action"]=action; m["renderedRevision"]=eventRevision
  m["detail"]=detail
  return m

::method acceptPlan private
  expose plans
  use strict arg m
  sid=self~field(m,"subscription",""); rev=self~field(m,"revision",""); points=self~field(m,"points",.nil)
  if sid=="" | rev=="" | points==.nil then return self~fail("OBSERVATION_PLAN_INVALID")
  if \points~isA(.Array) then return self~fail("OBSERVATION_PLAN_INVALID")
  map=.table~new
  do point over points
    id=self~field(point,"id",""); fields=self~field(point,"allowedFields",.nil)
    if id=="" | map~hasIndex(id) | fields==.nil then return self~fail("OBSERVATION_PLAN_INVALID")
    if \fields~isA(.Array) | self~field(point,"purpose","")=="" | self~field(point,"evidenceStrength","")=="" then return self~fail("OBSERVATION_PLAN_INVALID")
    map[id]=point
  end
  p=.table~new; p["revision"]=rev; p["points"]=map; plans[sid]=p
  return .true

::method acceptSubscription private
  expose plans
  use strict arg m
  sid=self~field(m,"subscription","")
  if sid=="" then return self~fail("SUBSCRIPTION_STATE_INVALID")
  /* Every subscription-state transition invalidates capture until a new plan arrives. */
  plans~remove(sid)
  return .true

::method captureObservation
  expose blocked revision plans viewRef
  use strict arg subscription,point,eventRevision,payload
  if blocked | eventRevision<>revision | \plans~hasIndex(subscription) then return .nil
  plan=plans[subscription]
  if \plan["points"]~hasIndex(point) then return .nil
  spec=plan["points"][point]
  if \(payload~isA(.Table) | payload~isA(.Directory)) then return .nil
  out=.table~new
  do key over payload~allIndexes
    if \spec["allowedFields"]~hasItem(key) then return .nil
    out[key]=self~copy(payload[key])
  end
  m=self~message("INTERACTION_OBSERVATION")
  m["subscription"]=subscription; m["subscriptionRevision"]=plan["revision"]; m["point"]=point
  m["purpose"]=spec["purpose"]; m["evidenceStrength"]=spec["evidenceStrength"]
  m["viewRef"]=viewRef; m["renderedRevision"]=eventRevision; m["observation"]=out
  return m

/* WIRE-UI/0.1 access-point boundary. No business/storage/authentication authority.
   Accepts decoded, trusted-session messages; transport and admission are external.
   Static PANEL/LABEL/BUTTON/TEXT_INPUT and bounded semantic collection projections. Unsupported semantics fail
   closed rather than silently degrading into a different application. */
::class WireWindowsEstateBridge public
::attribute revision get
::attribute blocked get
::attribute faultCode get
::method init
  expose applicationId sessionId accessPointId viewRef revision blocked faultCode profile manifestId manifest cache requested instances order pending outbound plans sequence resourceResolver resourceText
  use strict arg applicationId,sessionId,accessPointId,viewRef,authority=.nil
  revision=-1; blocked=.true; faultCode=""
  profile=""; manifestId=""; manifest=.table~new; cache=.table~new; requested=.set~new
  instances=.table~new; order=.array~new; pending=.array~new; outbound=.array~new; plans=.table~new; sequence=0
  resourceResolver=.WireWindowsResourceText~new(authority); resourceText=.table~new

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
  expose manifest cache profile resourceResolver resourceText
  use strict arg m
  id=self~field(m,"definitionId",""); version=self~field(m,"definitionVersion","")
  key=id"@"version
  if id=="" | version=="" | self~field(m,"definitionKey","")\==key then return self~fail("DEFINITION_INVALID")
  if \manifest~hasIndex(key) then return self~fail("DEFINITION_NOT_AUTHORISED")
  if self~field(m,"profileId","")\==profile then return self~fail("DEFINITION_PROFILE_MISMATCH")
  if self~field(m,"contentAddress","")\==manifest[key]["contentAddress"] then return self~fail("DEFINITION_ADDRESS_MISMATCH")
  resolved=resourceResolver~resolve(m)
  if \resolved~ok then return self~fail(resolved~code)
  /* profile/delivery metadata is not immutable definition content. */
  d=self~copy(m); d~remove("profileId"); d~remove("messageId")
  if cache~hasIndex(key) then do
    if \self~equal(cache[key],d) then return self~fail("DEFINITION_IMMUTABILITY_VIOLATION")
  end
  else cache[key]=d
  if resolved~value\==.nil then resourceText[key]=resolved~value
  return self~replay

::method acceptView private
  expose viewRef revision pending blocked faultCode
  use strict arg m
  numeric digits 20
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
  return .array~of("LABEL","TEXT","STATUS","BUTTON","TEXT_INPUT","SEMANTIC_COLLECTION")~hasItem(p)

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
    if \self~stableId(id) | next~hasIndex(id) | \manifest~hasIndex(key) then do
      self~fail("SNAPSHOT_INSTANCE_INVALID"); return "FAIL"
    end
    if ordered~items==0 then do
      if id\==root | parent\=="" then do; self~fail("SNAPSHOT_PARENT_INVALID"); return "FAIL"; end
    end
    else if \next~hasIndex(parent) then do; self~fail("SNAPSHOT_PARENT_INVALID"); return "FAIL"; end
    if \cache~hasIndex(key) then missing=.true
    next[id]=inst; ordered~append(id)
  end
  if missing then return "WAIT"
  if \self~validTree(next,ordered,root) then do; self~fail("SNAPSHOT_TREE_INVALID"); return "FAIL"; end
  if m["revision"]==revision then do
    if \self~equal(next,instances) | \self~equal(ordered,order) then do
      self~fail("SNAPSHOT_REVISION_REUSE"); return "FAIL"
    end
  end
  instances=next; order=ordered; revision=m["revision"]; blocked=.false; faultCode=""
  return "OK"

::method validTree private
  expose cache manifest
  use strict arg tree,ordered,root
  if tree~items>128 | ordered~items\=tree~items then return .false
  if ordered~items<1 | ordered[1]\==root then return .false
  seen=.set~new; members=.set~new; collections=0
  do id over ordered
    if seen~hasIndex(id) | \tree~hasIndex(id) then return .false
    seen~put(id)
    i=tree[id]; key=self~field(i,"definitionKey",""); parent=self~field(i,"parentId","")
    if \manifest~hasIndex(key) | \cache~hasIndex(key) then return .false
    if self~field(i,"instanceId","")\==id | \self~stableId(id) then return .false
    if parent==root | id==root then if \self~safeId(id) then return .false
    if self~field(i,"parentInstanceId","")\==parent then return .false
    if \self~validSlots(i["slots"]) then return .false
    children=self~field(i,"children",.nil)
    if children==.nil then return .false
    if \children~isA(.Array) then return .false
    primitive=cache[key]["primitive"]
    if id==root then do
      if parent\=="" | primitive\=="PANEL" then return .false
    end
    else do
      if \seen~hasIndex(parent) | parent==id then return .false
      if parent==root then do
        if \self~supported(cache[key],.false) then return .false
        if primitive=="SEMANTIC_COLLECTION" then do
          collections+=1
          if collections>1 | \self~validWindow(i,tree) then return .false
        end
        else if children~items>0 then return .false
      end
      else do
        p=tree[parent]
        if p["parentId"]\==root | cache[p["definitionKey"]]["primitive"]\=="SEMANTIC_COLLECTION" then return .false
        if primitive\=="PANEL" | children~items>0 then return .false
        /* ABI6 has no per-row hide/disable projection: reject, never leak it. */
        if \self~field(i["slots"],"visible",.true) | \self~field(i["slots"],"enabled",.true) then return .false
        do field over .array~of("from","subject","date")
          v=self~field(i["slots"],field,"")
          if \v~isA(.String) then return .false
          if pos("00"x,v)>0 | length(v)>65535 then return .false
        end
      end
    end
    do child over children
      if \tree~hasIndex(child) | members~hasIndex(child) then return .false
      if tree[child]["parentId"]\==id then return .false
      members~put(child)
    end
  end
  if members~items\=tree~items-1 | members~hasIndex(root) then return .false
  return self~equal(ordered,self~orderedTree(tree,root))

::method orderedTree private
  use strict arg tree,root
  arr=.array~of(root)
  do child over tree[root]["children"]
    arr~append(child)
    do row over tree[child]["children"]; arr~append(row); end
  end
  return arr

::method validWindow private
  use strict arg instance,tree
  numeric digits 20
  s=instance["slots"]; children=instance["children"]
  do key over .array~of("windowOffset","windowLimit","windowTotalCount","windowRevision")
    v=self~field(s,key,-1)
    if \datatype(v,"W") then return .false
    if v<0 | v>2147483647 then return .false
  end
  start=s["windowOffset"]; count=s["windowLimit"]; total=s["windowTotalCount"]
  if count<1 | count>100 | start>total then return .false
  if s["collectionRef"]\==instance["instanceId"] then return .false
  if children~items\=min(count,total-start) then return .false
  return .true

::method stableId private
  use strict arg id
  if \id~isA(.String) then return .false
  return id\=="" & length(id)<=1024 & pos("00"x,id)==0

::method safeId private
  use strict arg id
  if id=="" then return .false
  return pos("|",id)==0 & pos("0a"x,id)==0 & pos("0d"x,id)==0 & pos("00"x,id)==0

::method validSlots private
  use strict arg slots
  if \(slots~isA(.Table) | slots~isA(.Directory)) then return .false
  if self~hasResources(slots) then return .false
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
  expose revision instances order blocked faultCode manifest cache
  use strict arg m
  numeric digits 20
  if faultCode\=="" | revision<0 then do; self~fail("SNAPSHOT_REQUIRED"); return "FAIL"; end
  prev=self~field(m,"previousRevision",-1); nr=self~field(m,"newRevision",-1)
  if \datatype(prev,"W") | \datatype(nr,"W") then do; self~fail("REVISION_INVALID"); return "FAIL"; end
  if prev<>revision | nr<>revision+1 then do; self~fail("REVISION_GAP"); return "FAIL"; end
  ops=self~field(m,"operations",.nil)
  if ops==.nil then do; self~fail("PATCH_INVALID"); return "FAIL"; end
  if \ops~isA(.Array) then do; self~fail("PATCH_INVALID"); return "FAIL"; end
  if ops~items<1 | ops~items>512 then do; self~fail("PATCH_SIZE_INVALID"); return "FAIL"; end
  /* Preflight on detached working state. No committed view changes on WAIT/FAIL. */
  next=self~copy(instances); root=order[1]
  do op over ops
    kind=op["op"]
    if kind=="SET_SLOT" then do
      id=self~field(op,"instanceId",""); slot=self~field(op,"slot","")
      if \next~hasIndex(id) | slot=="" | \op~hasIndex("value") then do
        self~fail("PATCH_OPERATION_INVALID"); return "FAIL"
      end
      next[id]["slots"][slot]=self~copy(op["value"])
    end
    else if .array~of("LIST_APPEND","LIST_REMOVE","LIST_MOVE")~hasItem(kind) then do
      parent=self~field(op,"parentInstanceId","")
      if \next~hasIndex(parent) then do; self~fail("COLLECTION_PARENT_INVALID"); return "FAIL"; end
      if cache[next[parent]["definitionKey"]]["primitive"]\=="SEMANTIC_COLLECTION" then do
        self~fail("COLLECTION_PARENT_INVALID"); return "FAIL"
      end
      children=next[parent]["children"]
      if kind=="LIST_APPEND" then do
        inst=self~field(op,"instance",.nil); id=self~field(inst,"instanceId",""); key=self~field(inst,"definitionKey","")
        index=self~field(op,"index",-1)
        if \datatype(index,"W") | \self~stableId(id) | next~hasIndex(id) | \manifest~hasIndex(key) then do
          self~fail("COLLECTION_APPEND_INVALID"); return "FAIL"
        end
        if index<0 | index>children~items | self~field(inst,"parentId","")\==parent then do
          self~fail("COLLECTION_APPEND_INVALID"); return "FAIL"
        end
        if \cache~hasIndex(key) then return "WAIT"
        next[id]=inst
        next[parent]["children"]=self~insertAt(children,id,index)
      end
      else do
        id=self~field(op,"childInstanceId","")
        if \children~hasItem(id) | \next~hasIndex(id) then do; self~fail("COLLECTION_CHILD_INVALID"); return "FAIL"; end
        rest=.array~new
        do child over children; if child\==id then rest~append(child); end
        if kind=="LIST_REMOVE" then do
          if next[id]["children"]~items>0 then do; self~fail("COLLECTION_SUBTREE_UNSUPPORTED"); return "FAIL"; end
          next~remove(id); next[parent]["children"]=rest
        end
        else do
          index=self~field(op,"index",-1)
          if \datatype(index,"W") then do; self~fail("COLLECTION_INDEX_INVALID"); return "FAIL"; end
          if index<0 | index>rest~items then do; self~fail("COLLECTION_INDEX_INVALID"); return "FAIL"; end
          next[parent]["children"]=self~insertAt(rest,id,index)
        end
      end
    end
    else do; self~fail("PATCH_OPERATION_UNSUPPORTED"); return "FAIL"; end
  end
  ordered=self~orderedTree(next,root)
  if \self~validTree(next,ordered,root) then do; self~fail("PATCH_TREE_INVALID"); return "FAIL"; end
  instances=next; order=ordered; revision=nr; blocked=.false
  return "OK"

::method insertAt private
  use strict arg children,id,index
  arr=.array~new
  do i=0 to children~items
    if i=index then arr~append(id)
    if i<children~items then arr~append(children[i+1])
  end
  return arr

::method layout
  expose blocked instances order cache
  if blocked then return ""
  out=""
  do id over order
    i=instances[id]; p=cache[i["definitionKey"]]["primitive"]
    if i["parentId"]=="" then p="WINDOW"
    else if instances[i["parentId"]]["parentId"]\=="" then iterate
    else if p=="TEXT" | p=="STATUS" then p="LABEL"
    else if p=="SEMANTIC_COLLECTION" then p="VIRTUAL_LIST"
    /* No inline application copy in the native definition. */
    out ||= id"|"p"|"i["parentId"]"|" || "0a"x
  end
  return out

::method stateEnvelope
  expose blocked revision instances order cache resourceText
  if blocked then return "WIRE_ESTATE"
  out="WIRE_REVISION|"revision
  do id over order
    instance=instances[id]; slots=instance["slots"]
    if instance["parentId"]\=="" then if instances[instance["parentId"]]["parentId"]\=="" then iterate
    do k over .array~of("visible","enabled")
      v=self~field(slots,k,.true)
      if v then value="true"; else value="false"
      out ||= "0a"x || "WIRE_STATE|"id"|"k"|"value
    end
    if cache[instance["definitionKey"]]["primitive"]=="SEMANTIC_COLLECTION" then do
      out ||= "0a"x || "WIRE_STATE|"id"|itemCount|"slots["windowTotalCount"]
    end
    else do
      key=instance["definitionKey"]
      if resourceText~hasIndex(key) then v=resourceText[key]
      else v=self~field(slots,"text",self~field(slots,"label",self~field(slots,"title","")))
      out ||= "0a"x || "WIRE_STATE|"id"|text|"v
    end
  end
  /* Rows travel in the same local revision transaction, not a native callback. */
  do id over order
    instance=instances[id]; slots=instance["slots"]
    if cache[instance["definitionKey"]]["primitive"]\=="SEMANTIC_COLLECTION" then iterate
    children=instance["children"]
    out ||= "0a"x || "WIRE_WINDOW|"id"|"revision"|"slots["windowOffset"]"|"children~items"|"slots["windowTotalCount"]"|"slots["windowLimit"]
    do j=1 to children~items
      row=children[j]; s=instances[row]["slots"]
      out ||= "0a"x || "WIRE_ROW|"id"|"j-1"|"c2x(row)"|"c2x(self~field(s,"from",""))"|"c2x(self~field(s,"subject",""))"|"c2x(self~field(s,"date",""))
    end
  end
  return out

::method captureAction
  expose blocked revision instances viewRef cache
  use strict arg source,trigger,eventRevision,detailKey="",detailValue=""
  numeric digits 20
  if blocked | eventRevision<>revision | \instances~hasIndex(source) then return .nil
  instance=instances[source]
  primitive=cache[instance["definitionKey"]]["primitive"]
  if instance["parentId"]=="" then return .nil
  parentSlots=instances[instance["parentId"]]["slots"]
  if \self~field(parentSlots,"visible",.true) | \self~field(parentSlots,"enabled",.true) then return .nil
  slots=instance["slots"]
  if \self~field(slots,"enabled",.true) | \self~field(slots,"visible",.true) then return .nil
  detail=.table~new
  if primitive=="SEMANTIC_COLLECTION" then do
    if trigger=="RangeRequested" & detailKey=="range" then do
      parse var detailValue start "," count
      if \datatype(start,"W") | \datatype(count,"W") then return .nil
      if start<0 | start>=slots["windowTotalCount"] | count<1 | count>100 then return .nil
      /* Only canonical decimal native demand; no rounding/signs/extra fields. */
      if (start+0)||","||(count+0)\==detailValue then return .nil
      detail["start"]=start+0; detail["count"]=count+0
    end
    else if trigger=="SelectionChanged" & detailKey=="identity" then do
      if \instance["children"]~hasItem(detailValue) then return .nil
      detail["identity"]=detailValue
    end
    else return .nil
    actions=self~field(slots,"actions",.nil)
    if actions==.nil then return .nil
    if \actions~isA(.Array) then return .nil
    if \actions~hasItem(trigger) then return .nil
    action=trigger
  end
  else do
    if primitive\=="BUTTON" then return .nil
    if trigger\=="Click" & trigger\=="Activate" then return .nil
    action=self~field(slots,"action","")
    if action=="" | detailKey\=="" then return .nil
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

::requires "WireWindowsResourceText.cls"

/* Architecture: Tom Dyer. Code: ChatGPT.
   Native routing authority. Local first, verified included quota second.
   The route is flushed before any child submit; status never replays it. */
::options digits 30

::class GpuPlacementCandidate public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-13"
::attribute provider get
::attribute routeKey get
::attribute tier get
::attribute binding get
::method init
  expose provider routeKey tier binding
  use strict arg provider,routeKey,tier,bindingIdentity
  if \provider~isA(.GpuProvider) then raise syntax 88.900 array("GpuProvider required")
  call placementToken routeKey,64
  call placementToken provider~id,128
  if wordpos(tier,"LOCAL INCLUDED CPU_REFERENCE")=0 | words(tier)\=1 then raise syntax 88.900 array("Unknown placement tier")
  if tier=="CPU_REFERENCE" & provider~executionMode\=="FIXTURE" then raise syntax 88.900 array("CPU reference is fixture only")
  if \bindingIdentity~isA(.string) then raise syntax 88.900 array("Stable authority identity required")
  if bindingIdentity=="" then raise syntax 88.900 array("Stable authority identity required")
  b=.mutableBuffer~new
  do field over .array~of(routeKey,provider~id,tier,bindingIdentity,provider~executionMode)
    call placementPart b,field
  end
  binding=.SHA256~new(b~string)~digest~lower
::method observe abstract
::method verdict
  use strict arg eligible,code
  d=.directory~new
  d["ELIGIBLE"]=(eligible==.true); d["CODE"]=code
  return d

::class GpuPlacementTaskKey public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-13"
::method identity class
  use strict arg fields
  b=.mutableBuffer~new
  do field over fields
    if \field~isA(.string) then raise syntax 88.900 array("Scalar identity field required")
    call placementPart b,field
  end
  return b~string
::method encode class
  use strict arg task
  if \task~isA(.GpuTask) then raise syntax 88.900 array("GpuTask required")
  b=.mutableBuffer~new
  do v over .array~of("rexx.gpu.placement.task/1",task~operation,task~model,task~maxGpuSeconds,task~minVramBytes,task~computePrecision)
    call placementPart b,v
  end
  outputs=task~outputs
  call placementPart b,outputs~items
  do v over outputs
    call placementPart b,v
  end
  params=task~parameters; keys=params~allIndexes; keys~sort
  call placementPart b,keys~items
  do key over keys
    call placementPart b,key
    call placementPart b,params[key]
  end
  inputs=task~inputs; keys=inputs~allIndexes; keys~sort
  call placementPart b,keys~items
  do key over keys
    call placementPart b,key
    v=inputs[key]
    if v~isA(.GpuArtifact) then do
      call placementPart b,"ARTIFACT"
      call placementArtifact b,v
      iterate
    end
    call placementPart b,"TENSOR"
    call placementPart b,v~dtype
    shape=v~shape
    call placementPart b,shape~items
    do dim over shape
      call placementPart b,dim
    end
    payload=v~payload
    if payload~isA(.GpuArtifact) then do
      call placementPart b,"ARTIFACT"
      call placementArtifact b,payload
    end
    else do
      call placementPart b,"INLINE"
      call placementPart b,payload~items
      do item over payload
        call placementPart b,item
      end
    end
  end
  return b~string

::class GpuPlacementJournal public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-13"
::method init
  expose root expected
  use strict arg root,identity,mode
  if root~left(1)\=="/" | root~right(1)=="/" then raise syntax 88.900 array("Existing absolute private placement root required")
  if (root||"/")~pos("/../")>0 | (root||"/")~pos("/./")>0 | root~pos("//")>0 then raise syntax 88.900 array("Canonical placement root required")
  if \SysIsFileDirectory(root) then raise syntax 88.900 array("Placement root does not exist")
  if SysMkDir(root||"/init.guard")\=0 then raise syntax 88.900 array("Placement initialization busy or interrupted")
  initializing=.false
  signal on syntax name initFailed
  expected="rexx.gpu.placement/1"||"0a"x||identity||"0a"x||mode||"0a"x
  path=root||"/placement.identity"
  if SysFileExists(path) then do
    if .GpuKitFiles~readBytes(path)\==expected then raise syntax 88.900 array("Placement identity mismatch")
    if \SysIsFileDirectory(root||"/requests") then raise syntax 88.900 array("Placement request journal missing")
  end
  else do
    treeRc=SysFileTree(root||"/*","entries","BO")
    if treeRc\=0 | entries.0\=1 | entries.1\==root||"/init.guard" then raise syntax 88.900 array("New placement root must be empty; never initialize over an old journal")
    initializing=.true
    if SysMkDir(root||"/requests")\=0 then raise syntax 88.900 array("Cannot initialize requests")
    self~write(path,expected)
  end
  if SysRmDir(root||"/init.guard")\=0 then raise syntax 88.900 array("Initialization guard retained")
  return
initFailed:
  /* Only partial initialization requires operator inspection. */
  if \initializing then ignore=SysRmDir(root||"/init.guard")
  raise syntax 88.900 array("Placement initialization failed; inspect persistent root and guard")
::method directory
  expose root expected
  use strict arg requestId
  call placementToken requestId,128
  if \SysFileExists(root||"/placement.identity") | \SysIsFileDirectory(root||"/requests") then raise syntax 88.900 array("Placement journal missing")
  if .GpuKitFiles~readBytes(root||"/placement.identity")\==expected then raise syntax 88.900 array("Placement identity changed")
  return root||"/requests/"||requestId~c2x
::method claim
  use strict arg dir
  marker=dir||".claim"
  if SysFileExists(marker) then do
    if \SysIsFileDirectory(dir) then raise syntax 88.900 array("Durable claim exists without request directory; never replay")
    return .false
  end
  if SysMkDir(dir)==0 then do
    /* FULL publication of a sibling marker synchronizes the requests
       parent, including the new directory entry, before dispatch. */
    self~write(marker,"rexx.gpu.placement.claim/1"||"0a"x)
    return .true
  end
  if \SysIsFileDirectory(dir) then raise syntax 88.900 array("Cannot claim request")
  return .false
::method lock
  use strict arg dir
  do 30
    if SysMkDir(dir||"/control.guard")==0 then return
    call SysSleep 0.1
  end
  raise syntax 88.900 array("Placement guard busy or interrupted; never steal it")
::method unlock
  use strict arg dir
  if SysRmDir(dir||"/control.guard")\=0 then raise syntax 88.900 array("Placement guard retained")
::method enterDispatch
  expose root
  do 30
    if SysMkDir(root||"/dispatch.guard")==0 then return
    call SysSleep 0.1
  end
  raise syntax 88.900 array("Placement dispatch guard busy or interrupted; never steal it")
::method leaveDispatch
  expose root
  if SysRmDir(root||"/dispatch.guard")\=0 then raise syntax 88.900 array("Placement dispatch guard retained")
::method bindTask
  use strict arg dir,canonical,isNew
  path=dir||"/task.binding"
  if isNew then do
    if SysFileExists(path) then raise syntax 88.900 array("Unexpected pre-existing task binding")
    self~write(path,canonical)
  end
  else do
    if \SysFileExists(path) then raise syntax 88.900 array("Incomplete placement claim; no replay")
    if .GpuKitFiles~readBytes(path)\==canonical then raise syntax 88.900 array("Request bound to a different exact task")
  end
::method write
  /* Native FULL atomic publication: no ADDRESS SYSTEM, mv or sync.
     Refuse any incomplete durability evidence before child dispatch. */
  use strict arg path,data
  receipt=.GpuJournalPublication~write(path,data)
  if .GpuKitFiles~readBytes(path)\==data then raise syntax 88.900 array("Placement readback mismatch")
::method saveRoute
  use strict arg dir,route
  path=dir||"/route.txt"
  if SysFileExists(path) then raise syntax 88.900 array("Route is immutable")
  self~write(path,self~record(route,"DISPOSITION ROUTE CHILD TIER BINDING ADMISSION TRACE OBSERVED_AT"))
::method route
  use strict arg dir
  path=dir||"/route.txt"
  if \SysFileExists(path) then return .nil
  d=self~readRecord(path,"DISPOSITION ROUTE CHILD TIER BINDING ADMISSION TRACE OBSERVED_AT")
  if d["DISPOSITION"]=="REJECTED" then do
    if d["ROUTE"]\=="" | d["CHILD"]\=="" | d["BINDING"]\=="" | d["TIER"]\=="" then raise syntax 88.900 array("Malformed rejection")
    return d
  end
  if d["DISPOSITION"]\=="ROUTED" then raise syntax 88.900 array("Malformed route")
  call placementToken d["ROUTE"],64
  call placementToken d["CHILD"],128
  if wordpos(d["TIER"],"LOCAL INCLUDED CPU_REFERENCE")=0 | words(d["TIER"])\=1 then raise syntax 88.900 array("Unknown route tier")
  if length(d["BINDING"])\=64 | verify(d["BINDING"],"0123456789abcdef")\=0 then raise syntax 88.900 array("Malformed route identity")
  return d
::method last
  use strict arg dir
  path=dir||"/observation.txt"
  if \SysFileExists(path) then do
    d=.directory~new
    d["SEQUENCE"]=0; d["CHILD_SEQUENCE"]=-1; d["CHILD_STATE"]=""; d["STATE"]=""
    return d
  end
  d=self~readRecord(path,"SEQUENCE CHILD_SEQUENCE CHILD_STATE STATE")
  if \datatype(d["SEQUENCE"],"W") | d["SEQUENCE"]<1 then raise syntax 88.900 array("Invalid stored placement sequence")
  if \datatype(d["CHILD_SEQUENCE"],"W") | d["CHILD_SEQUENCE"]< -1 then raise syntax 88.900 array("Invalid stored child sequence")
  return d
::method saveObservation
  use strict arg dir,d
  self~write(dir||"/observation.txt",self~record(d,"SEQUENCE CHILD_SEQUENCE CHILD_STATE STATE"))
::method record
  use strict arg d,fields
  b=.mutableBuffer~new
  do key over fields~makeArray(" ")
    v=d[key]
    if \v~isA(.string) then raise syntax 88.900 array("Non-scalar placement record")
    if v~pos("0a"x)>0 | v~pos("0d"x)>0 then raise syntax 88.900 array("Invalid placement record")
    b~append(key,"=",v,"0a"x)
  end
  return b~string
::method readRecord
  use strict arg path,fields
  d=.directory~new
  lines=.GpuKitFiles~lines(path)
  expected=fields~makeArray(" ")
  if lines~items\=expected~items then raise syntax 88.900 array("Malformed placement record")
  do i=1 to expected~items
    parse value lines[i] with key "=" v
    if key\==expected[i] then raise syntax 88.900 array("Malformed placement record")
    d[key]=v
  end
  if self~record(d,fields)\==.GpuKitFiles~readBytes(path) then raise syntax 88.900 array("Placement record not canonical")
  return d

::class GpuPlacementProvider public subclass GpuProvider
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-13"
::attribute id get
::attribute executionMode get
::method init
  expose id executionMode candidates byKey journal gate root
  use strict arg root,id,executionMode,choices
  call placementToken id,128
  if executionMode\=="LIVE" & executionMode\=="FIXTURE" then raise syntax 88.900 array("Placement mode required")
  if \choices~isA(.array) then raise syntax 88.900 array("Candidate array required")
  if choices~items<1 | choices~items>16 | choices~dimension\=1 then raise syntax 88.900 array("Require one to sixteen placement candidates")
  candidates=choices~copy
  byKey=.directory~new; seen=.directory~new
  do candidate over candidates
    if \candidate~isA(.GpuPlacementCandidate) then raise syntax 88.900 array("Candidate object required")
    if candidate~provider~executionMode\==executionMode then raise syntax 88.900 array("Mixed LIVE/FIXTURE placement forbidden")
    if byKey~hasIndex(candidate~routeKey) | seen~hasIndex(candidate~provider~id) then raise syntax 88.900 array("Duplicate route or provider identity")
    byKey[candidate~routeKey]=candidate; seen[candidate~provider~id]=1
  end
  journal=.GpuPlacementJournal~new(root,id,executionMode)
  gate=.object~new
::method stateDir
  expose root
  return root
::method providers
  expose candidates
  list=.array~new
  do tier over .array~of("LOCAL","INCLUDED","CPU_REFERENCE")
    do candidate over candidates
      if candidate~tier==tier then list~append(tier candidate~provider~id)
    end
  end
  return list
::method policyName
  expose candidates
  do candidate over candidates
    if candidate~tier=="CPU_REFERENCE" then return "LOCAL_THEN_INCLUDED_THEN_CPU_REFERENCE"
  end
  return "LOCAL_THEN_INCLUDED"
::method capabilities
  expose candidates
  d=.directory~new
  d["PROVIDER"]=self~id; d["EXECUTION_MODE"]=self~executionMode
  d["PLACEMENT_POLICY"]=self~policyName
  d["PAID_FALLBACK"]="DISABLED"
  names=""
  do candidate over candidates
    names=strip(names candidate~routeKey)
    stem="ROUTE."||candidate~routeKey||"."
    d[stem||"PROVIDER"]=candidate~provider~id
    d[stem||"TIER"]=candidate~tier
  end
  d["ROUTES"]=names
  return d
::method quota
  d=.directory~new
  d["SOURCE"]="Placement quotas are per-provider and not additive"
  d["OBSERVED_AT"]=.GpuKitFiles~stamp
  do key over "PERIOD_START PERIOD_END LIMIT_SECONDS AVAILABLE_SECONDS RESERVED_SECONDS CONSUMED_SECONDS CHARGED_SECONDS"~makeArray(" ")
    d[key]="UNKNOWN"
  end
  return d
::method quotaFor
  expose byKey executionMode
  use strict arg routeKey
  candidate=byKey[routeKey]
  if candidate==.nil then raise syntax 88.900 array("Unknown placement route")
  return .Gpu~new(candidate~provider,executionMode=="FIXTURE")~quota
::method plan
  expose candidates
  use strict arg task
  if \task~isA(.GpuTask) then raise syntax 88.900 array("GpuTask required")
  d=.directory~new
  d["TRACE"]=""
  do tier over .array~of("LOCAL","INCLUDED","CPU_REFERENCE")
    do candidate over candidates
      if candidate~tier\==tier then iterate
      answer=self~observe(candidate,task)
      d["TRACE"]=d["TRACE"]||candidate~routeKey||":"||answer["CODE"]||";"
      if \answer["ELIGIBLE"] then iterate
      d["DISPOSITION"]="ROUTED"; d["ROUTE"]=candidate~routeKey
      d["CHILD"]=candidate~provider~id; d["TIER"]=tier
      d["BINDING"]=candidate~binding; d["ADMISSION"]=answer["CODE"]
      d["OBSERVED_AT"]=.GpuKitFiles~stamp
      return d
    end
  end
  d["DISPOSITION"]="REJECTED"; d["ROUTE"]=""; d["CHILD"]=""; d["TIER"]=""; d["BINDING"]=""
  d["ADMISSION"]="NO_ELIGIBLE_ROUTE"; d["OBSERVED_AT"]=.GpuKitFiles~stamp
  return d
::method observe
  use strict arg candidate,task
  signal on syntax name unavailable
  answer=candidate~observe(task)
  if \answer~isA(.directory) then signal unavailable
  if answer["ELIGIBLE"]\==.true & answer["ELIGIBLE"]\==.false then signal unavailable
  call placementToken answer["CODE"],64
  return answer
unavailable:
  return candidate~verdict(.false,"ADMISSION_UNAVAILABLE")
::method submit
  expose gate
  use strict arg task,requestId
  return self~operate("SUBMIT",requestId,task,10,gate)
::method status
  expose gate
  use strict arg requestId,task,timeoutSeconds
  return self~operate("STATUS",requestId,task,timeoutSeconds,gate)
::method cancel
  expose gate
  use strict arg requestId,task
  return self~operate("CANCEL",requestId,task,10,gate)
::method operate
  expose journal gate
  use strict arg action,requestId,task,timeoutSeconds,internalGate
  if internalGate\==gate then raise syntax 88.900 array("Internal placement gate")
  canonical=.GpuPlacementTaskKey~encode(task)
  dir=journal~directory(requestId)
  isNew=.false
  if action=="SUBMIT" then isNew=journal~claim(dir)
  else if \SysIsFileDirectory(dir) then raise syntax 88.900 array("Unknown placement request")
  journal~lock(dir)
  dispatchHeld=.false
  signal on syntax name opFailed
  journal~bindTask(dir,canonical,isNew)
  if isNew then do
    journal~enterDispatch
    dispatchHeld=.true
  end
  answer=self~operateLocked(action,requestId,task,timeoutSeconds,dir,isNew,gate)
  signal off syntax
  if dispatchHeld then journal~leaveDispatch
  journal~unlock(dir)
  return answer
opFailed:
  if dispatchHeld then journal~leaveDispatch
  journal~unlock(dir)
  raise syntax 88.900 array("Placement operation failed; preserve exact request and inspect journal; no replay")
::method operateLocked
  expose journal byKey gate
  use strict arg action,requestId,task,timeoutSeconds,dir,isNew,internalGate
  if internalGate\==gate then raise syntax 88.900 array("Internal placement gate")
  last=journal~last(dir)
  if isNew then do
    route=self~plan(task)
    journal~saveRoute(dir,route)
    /* Verify the actual persisted record, not the plan in memory. */
    checkRoute=journal~route(dir)
    if journal~record(checkRoute,"DISPOSITION ROUTE CHILD TIER BINDING ADMISSION TRACE OBSERVED_AT")\==journal~record(route,"DISPOSITION ROUTE CHILD TIER BINDING ADMISSION TRACE OBSERVED_AT") then raise syntax 88.900 array("Route verification failed")
  end
  else route=journal~route(dir)
  if route==.nil then return self~uncertain(dir,requestId,last,.nil,"UNROUTED_CLAIM",gate)
  if route["DISPOSITION"]=="REJECTED" then do
    out=self~baseSnapshot(requestId,route)
    out["STATE"]="REJECTED"; out["ERROR_CODE"]="NO_ELIGIBLE_ROUTE"; out["ERROR_DETAIL"]="No eligible permitted candidate"
    return self~advance(dir,last,out,.nil,gate)
  end
  candidate=byKey[route["ROUTE"]]
  if candidate==.nil then return self~uncertain(dir,requestId,last,route,"BOUND_PROVIDER_UNAVAILABLE",gate)
  if candidate~binding\==route["BINDING"] | candidate~provider~id\==route["CHILD"] | candidate~tier\==route["TIER"] then return self~uncertain(dir,requestId,last,route,"BOUND_PROVIDER_IDENTITY_CHANGED",gate)
  /* Only this fresh claim, with durable immutable route, may call submit.
     Repeated submit, restarts and status all call status only. */
  if \isNew & action=="SUBMIT" then action="STATUS"
  handle=self~invoke(candidate,action,requestId,task,timeoutSeconds,gate)
  if handle==.nil then return self~uncertain(dir,requestId,last,route,"CHILD_OBSERVATION_UNAVAILABLE",gate)
  out=handle~evidence
  evidence=self~baseSnapshot(requestId,route)
  do key over evidence~allIndexes
    if key\=="STATE" then out[key]=evidence[key]
  end
  out["STATE"]=handle~state
  if handle~state=="SUCCEEDED" then out["RESULT"]=handle~result
  return self~advance(dir,last,out,handle,gate)
::method invoke
  expose gate
  use strict arg candidate,action,requestId,task,timeoutSeconds,internalGate
  if internalGate\==gate then raise syntax 88.900 array("Internal placement gate")
  child=candidate~provider
  signal on syntax name unavailable
  select
    when action=="SUBMIT" then snap=child~submit(task,requestId)
    when action=="CANCEL" then snap=child~cancel(requestId,task)
    otherwise snap=child~status(requestId,task,timeoutSeconds)
  end
  handle=.GpuJob~new(child,task,requestId,snap)
  if handle~state=="SUCCEEDED" then do
    isCpu=(handle~evidence["DEVICE_KIND"]=="CPU")
    if isCpu\==(candidate~tier=="CPU_REFERENCE") then return .nil
  end
  return handle
unavailable:
  return .nil
::method baseSnapshot
  use strict arg requestId,route
  out=.directory~new
  out["ID"]=requestId; out["PROVIDER"]=self~id; out["EXECUTION_MODE"]=self~executionMode
  out["PLACEMENT_POLICY"]=self~policyName
  if route\==.nil then do
    out["PLACEMENT_ROUTE"]=route["ROUTE"]; out["PLACEMENT_TIER"]=route["TIER"]
    out["PLACEMENT_CHILD"]=route["CHILD"]; out["PLACEMENT_ADMISSION"]=route["ADMISSION"]
    out["PLACED_ON"]=route["CHILD"]; out["PLACEMENT_ATTEMPT"]=(route["DISPOSITION"]=="ROUTED")
    out["PLACEMENT_TRACE"]=route["TRACE"]
  end
  return out
::method uncertain
  expose gate
  use strict arg dir,requestId,last,route,code,internalGate
  if internalGate\==gate then raise syntax 88.900 array("Internal placement gate")
  if wordpos(last["STATE"],"SUCCEEDED FAILED CANCELLED REJECTED")>0 & last["STATE"]\=="" then raise syntax 88.900 array("Previously terminal result cannot be independently verified")
  out=self~baseSnapshot(requestId,route)
  out["STATE"]="UNCERTAIN"; out["PLACEMENT_ERROR"]=code
  return self~advance(dir,last,out,.nil,gate)
::method advance
  expose journal gate
  use strict arg dir,last,out,handle,internalGate
  if internalGate\==gate then raise syntax 88.900 array("Internal placement gate")
  if last["STATE"]\=="" then if wordpos(last["STATE"],"SUCCEEDED FAILED CANCELLED REJECTED")>0 then if out["STATE"]\==last["STATE"] then raise syntax 88.900 array("Terminal placement state changed")
  if handle\==.nil then do
    childSequence=handle~evidence["SEQUENCE"]
    if childSequence<last["CHILD_SEQUENCE"] then raise syntax 88.900 array("Stale child sequence")
    if childSequence==last["CHILD_SEQUENCE"] & handle~state\==last["CHILD_STATE"] then raise syntax 88.900 array("Conflicting child sequence")
    last["CHILD_SEQUENCE"]=childSequence; last["CHILD_STATE"]=handle~state
  end
  last["SEQUENCE"]+=1
  last["STATE"]=out["STATE"]
  journal~saveObservation(dir,last)
  out["SEQUENCE"]=last["SEQUENCE"]
  return out

/* Public name established by dev1. New root format deliberately refuses
   dev1 journals rather than lose their request history. */
::class GpuPlacement public subclass GpuPlacementProvider
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-13"
::method fromFile class
  use strict arg path
  if \.GpuKitFiles~exists(path) then raise syntax 88.900 array("Providers file missing")
  root=""; identity=""; mode=""; choices=.array~new
  do line over .GpuKitFiles~lines(path)
    line=strip(line)
    if line=="" | line~left(1)=="#" then iterate
    parse var line tier kind configPath authority option extra
    select
      when tier=="state_dir" then do
        if root\=="" then raise syntax 88.900 array("Duplicate state_dir")
        root=strip(subword(line,2))
      end
      when tier=="placement_id" then do
        if identity\=="" | words(line)\=2 then raise syntax 88.900 array("One placement_id required")
        identity=kind
      end
      otherwise do
        if extra\=="" | authority=="" then raise syntax 88.900 array("Route needs explicit stable node/account identity")
        if configPath~left(1)\=="/" then raise syntax 88.900 array("Absolute provider config required")
        select
          when tier=="local" & kind=="intel" then do
            if option\=="" & option\=="unmetered" then raise syntax 88.900 array("Unknown local policy")
            pkg=.context~package~loadPackage("IntelAccelerator.cls")
            child=pkg~findClass("IntelAcceleratorProvider")~new(pkg~findClass("IntelAccelConfig")~new(configPath))
            adapter=.context~package~loadPackage("GpuPlacementIntel.cls")
            candidate=adapter~findClass("GpuIntelLocalCandidate")~new(child,kind,authority,option=="unmetered")
          end
          when tier=="included" & kind=="huggingface" then do
            if option\=="" then raise syntax 88.900 array("Unknown HF policy")
            pkg=.context~package~loadPackage("HFGpuProvider.cls")
            child=pkg~findClass("HFGpuProvider")~new(pkg~findClass("HFGpuConfig")~new(configPath))
            adapter=.context~package~loadPackage("GpuPlacementHuggingFace.cls")
            candidate=adapter~findClass("GpuHFIncludedCandidate")~new(child,kind,authority)
          end
          when tier=="included" & kind=="colab" then do
            if option\=="" then raise syntax 88.900 array("Unknown Colab policy")
            pkg=.context~package~loadPackage("ColabGpuProvider.cls")
            child=pkg~findClass("ColabGpuProvider")~new(pkg~findClass("ColabGpuConfig")~new(configPath))
            adapter=.context~package~loadPackage("GpuPlacementColab.cls")
            candidate=adapter~findClass("GpuColabIncludedCandidate")~new(child,kind,authority)
          end
          otherwise raise syntax 88.900 array("Only local Intel and included HF/Colab routes supported; paid disabled")
        end
        if mode=="" then mode=child~executionMode
        choices~append(candidate)
      end
    end
  end
  if identity=="" then raise syntax 88.900 array("Explicit placement_id required")
  return self~new(root,identity,mode,choices)

::routine placementToken
  use strict arg value,maxLen
  if \value~isA(.string) then raise syntax 88.900 array("Placement token required")
  if value=="" | length(value)>maxLen | verify(value,"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-@")\=0 then raise syntax 88.900 array("Invalid placement token")
::routine placementPart
  use strict arg b,v
  b~append(length(v),":",v)
::routine placementArtifact
  use strict arg b,v
  do field over .array~of(v~objectId,v~sha256,v~bytes,v~mediaType)
    call placementPart b,field
  end
::requires "GpuProviderKit.cls"

::requires "GpuJournalPublication.cls"

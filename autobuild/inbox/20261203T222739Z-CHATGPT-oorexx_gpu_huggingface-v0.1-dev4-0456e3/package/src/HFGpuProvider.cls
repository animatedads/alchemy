/* Architecture: Tom Dyer. Code: ChatGPT.
   Native managed HF provider using shared GpuProviderKit. Account reservation
   is local, exclusive and fail-closed. A lost remote event stays UNCERTAIN. */
::class HFGpuConfig public subclass GpuKitConfig
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-03"
::method init
  use strict arg path, stateDir=""
  defaults=.directory~new
  defaults["STATE_DIR"]=""
  defaults["WORKER"] = .GpuKitFiles~directoryOf(.context~package~name)||"/../bin/hf_worker.rex"
  defaults["LOG_NAME"]="huggingface-gpu"
  defaults["MODE"]="LIVE"
  defaults["ACCOUNT_EXCLUSIVE"]="NO"
  defaults["TOKEN_FILE"]=""
  defaults["REPO"]=""
  defaults["BRIDGE_DIRECTORY"]=""
  defaults["CA_FILE"]=""
  defaults["FIXTURE_BEHAVIOUR"]="normal"
  defaults["GRACE_SECONDS"]="300"
  self~init:super(path,stateDir,defaults)
  if self~value("STATE_DIR")~left(1)\=="/" then raise syntax 88.900 array("Private absolute STATE_DIR required")
  if wordpos(self~value("MODE"),"LIVE FIXTURE")=0 then raise syntax 88.900 array("MODE must be LIVE or FIXTURE")
  if self~value("MODE")=="LIVE" then do
    if self~value("ACCOUNT_EXCLUSIVE")\=="YES" then raise syntax 88.900 array("Exclusive account authority required")
    if self~value("TOKEN_FILE")~left(1)\=="/" | self~value("REPO")=="" then raise syntax 88.900 array("Account token file and existing Space required")
  end

::class HFGpuProvider public subclass GpuDetachedProvider
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-03"
::method init
  expose held controllerDepth
  use strict arg config
  if \config~isA(.HFGpuConfig) then raise syntax 88.900 array("HFGpuConfig required")
  held=.false; controllerDepth=0
  self~init:super(config)
  /* Never mix simulated and live state directories. */
  modeFile=config~value("STATE_DIR")||"/mode"
  if .GpuKitFiles~exists(modeFile) then do
    if .GpuKitFiles~firstLine(modeFile)\==self~executionMode then raise syntax 88.900 array("State directory mode mismatch")
  end
  else .GpuKitFiles~writeLines(modeFile,.array~of(self~executionMode))
::method installCrypto
  use strict arg bridge
  return .HFGpuReceiptHash~install(bridge)
::method executionMode
  return self~config~value("MODE")
::method capabilities
  caps=.directory~new
  caps["PROVIDER"]=self~id
  caps["EXECUTION_MODE"]=self~executionMode
  caps["OPERATIONS"]="matrix.matmul@1"
  caps["DEVICE_KINDS"]="GPU"
  caps["COMPUTE_PRECISIONS"]="EXACT"
  caps["DTYPES"]="FLOAT32"
  caps["MODELS_ALLOWED"]="ANY ANY_GPU NVIDIA_RTX_PRO_6000_BLACKWELL"
  caps["MAX_INLINE_ELEMENTS"]=65536
  caps["ARTIFACT_INPUTS"]="NOT_BOUND"
  caps["GPU_IDENTITY"]="Observed on allocation; NVIDIA CUDA required"
  caps["PROVENANCE"]="Existing authorised ZeroGPU Space, native HF quota API"
  caps["OBSERVED_AT"]=.GpuKitFiles~stamp
  return caps
::method quota
  rt=.HFGpuRuntime~new(self~config)
  q=rt~observe
  rt~close
  root=self~config~value("STATE_DIR")||"/account.lock"
  q["RESERVED_SECONDS"]=0
  if .GpuKitFiles~isDirectory(root) | .GpuKitFiles~isDirectory(self~config~value("STATE_DIR")||"/account.guard") then do
    q["RESERVED_SECONDS"]=.GpuKitFiles~firstLine(root||"/seconds")
    if \datatype(q["RESERVED_SECONDS"],"N") then q["RESERVED_SECONDS"]="UNKNOWN"
    q["ACCOUNT_AVAILABLE_SECONDS"]=q["AVAILABLE_SECONDS"]
    q["AVAILABLE_SECONDS"]=0
  end
  return q
::method reserve
  use strict arg id,task
  root=self~config~value("STATE_DIR")
  if SysMkDir(root||"/account.guard")<>0 then return .false
  if SysMkDir(root||"/account.lock")<>0 then do
    ignore=SysRmDir(root||"/account.guard")
    return .false
  end
  .GpuKitFiles~writeLines(root||"/account.lock/owner",.array~of(id))
  numeric digits 30
  cost=task~maxGpuSeconds
  if task~minVramBytes>49152*1048576 then cost=cost*2
  .GpuKitFiles~writeLines(root||"/account.lock/seconds",.array~of(cost))
  ignore=SysRmDir(root||"/account.guard")
  return .true
::method release
  use strict arg id
  root=self~config~value("STATE_DIR")
  if SysMkDir(root||"/account.guard")<>0 then return
  lock=root||"/account.lock"
  if .GpuKitFiles~firstLine(lock||"/owner")==id then do
    ignore=SysFileDelete(lock||"/seconds")
    ignore=SysFileDelete(lock||"/owner")
    ignore=SysRmDir(lock)
  end
  ignore=SysRmDir(root||"/account.guard")
::method enterControl
  expose controllerDepth
  gate=self~config~value("STATE_DIR")||"/control.guard"
  do 100
    if SysMkDir(gate)==0 then do
      controllerDepth=1
      return
    end
    call SysSleep 0.1
  end
  raise syntax 88.900 array("Controller busy or interrupted; do not remove guard until reconciled")
::method leaveControl
  expose controllerDepth
  controllerDepth=0
  ignore=SysRmDir(self~config~value("STATE_DIR")||"/control.guard")
::method submit
  expose controllerDepth
  use strict arg task,id
  /* The inherited submit may call status to attach. That is re-entrant. */
  if controllerDepth>0 then return self~submitLocked(task,id)
  self~enterControl
  signal on syntax name controlFailed
  answer=self~submitLocked(task,id)
  self~leaveControl
  return answer
controlFailed:
  self~leaveControl
  raise syntax 88.900 array("HF controller submit failed; inspect exact request journal")
::method submitLocked
  expose held
  use strict arg task,id
  held=.false
  if \.GpuKitFiles~isDirectory(self~journal~directory(id)) then held=self~reserve(id,task)
  snap=self~submit:super(task,id)
  held=.false
  if wordpos(snap["STATE"],"REJECTED FAILED CANCELLED SUCCEEDED")>0 then self~release(id)
  return snap
::method choose
  expose held
  use strict arg task
  answer=.directory~new
  if \held then return self~refuse(answer,"ACCOUNT_BUSY","Exclusive local account reservation unavailable")
  signal on syntax name invalid
  discard=.HFGpuMatrix~validate(task)
  rt=.HFGpuRuntime~new(self~config)
  q=rt~observe
  rt~close
  if \rt~included(q,task) then return self~refuse(answer,"QUOTA_UNVERIFIED","Insufficient verified included-only quota")
  engine=.directory~new
  engine["ENGINE"]="HF_ZEROGPU"; engine["KIND"]="GPU"; engine["NAME"]="ZeroGPU NVIDIA CUDA (requested)"
  answer["ENGINE"]=engine; answer["PRECISION"]="EXACT"
  return answer
invalid:
  return self~refuse(answer,"NOT_OFFERED","Unsupported task or unavailable account")
::method writeJob
  use strict arg task,choice,jobDir
  hexId=jobDir~substr(jobDir~lastPos("/requests/")+10)
  id=hexId~left(hexId~pos("/")-1)~x2c
  .GpuKitFiles~writeText(jobDir||"/request.json",.json~toJSON(.HFGpuMatrix~encode(task,id)))
  lines=.array~new
  do key over "MODE STATE_DIR ACCOUNT_EXCLUSIVE TOKEN_FILE REPO BRIDGE_DIRECTORY CA_FILE FIXTURE_BEHAVIOUR WORKER_REXX WORKER CRYPTO_BRIDGE"~makeArray(" ")
    lines~append(key self~config~value(key))
  end
  .GpuKitFiles~writeLines(jobDir||"/worker.conf",lines)
::method workerCommand
  use strict arg jobDir
  return .GpuKitFiles~quote(self~config~value("WORKER_REXX")) .GpuKitFiles~quote(self~config~value("WORKER")) .GpuKitFiles~quote(jobDir)
::method chargeFacts
  use strict arg outcome
  d=.directory~new
  d["CHARGED_SECONDS"]="UNKNOWN"
  d["CHARGE_SOURCE"]="Account quota observation is not a per-job bill"
  d["CONTROLLER_HASH_PATH"]=.HFGpuReceiptHash~lastPath
  return d
::method ledgerSeconds
  use strict arg outcome
  /* CUDA event time is not HF billed/allocated time. */
  if outcome["GPU_SECONDS"]==.nil then return .nil
  return outcome["GPU_SECONDS"]
::method status
  expose controllerDepth
  use strict arg id,task,timeoutSeconds
  /* The inherited submit may call status to attach. That is re-entrant. */
  if controllerDepth>0 then return self~statusLocked(id,task,timeoutSeconds)
  self~enterControl
  signal on syntax name controlFailed
  answer=self~statusLocked(id,task,timeoutSeconds)
  self~leaveControl
  return answer
controlFailed:
  self~leaveControl
  raise syntax 88.900 array("HF controller status failed; inspect exact request journal")
::method statusLocked
  use strict arg id,task,timeoutSeconds
  self~journal~verifyBinding(id,self~canonical(task))
  snap=self~journal~snapshot(id)
  state=snap["STATE"]
  jobDir=self~journal~jobDirectory(id)
  if wordpos(state,"SUCCEEDED FAILED CANCELLED REJECTED")>0 then do
    self~release(id)
    if state=="SUCCEEDED" then do
      verdict=self~verifyOutputs(task,self~readOutcome(jobDir),jobDir)
      if \verdict["OK"] | verdict["RECEIPT"]\==snap["RECEIPT"] then raise syntax 88.900 array("Committed output integrity mismatch")
    end
    return self~public(snap,id)
  end
  effect=.GpuKitFiles~exists(jobDir||"/dispatch.started")
  terminal=.GpuKitFiles~exists(jobDir||"/remote.terminal")
  outcome=self~readOutcome(jobDir)
  if outcome\==.nil & (\effect | terminal) then do
    if outcome["STATE"]=="CANCELLED" & \effect then do
      snap=self~journal~advance(id,"CANCELLED",.directory~new)
      self~release(id)
      return self~public(snap,id)
    end
    out=self~status:super(id,task,timeoutSeconds)
    if wordpos(out["STATE"],"SUCCEEDED FAILED CANCELLED REJECTED")>0 then self~release(id)
    return out
  end
  pid=.GpuKitFiles~firstLine(jobDir||"/worker.pid")
  alive=.GpuKitFiles~workerAlive(pid,jobDir)
  if \alive then do
    call SysSleep 1
    alive=.GpuKitFiles~workerAlive(pid,jobDir)
    if self~readOutcome(jobDir)\==.nil & (\.GpuKitFiles~exists(jobDir||"/dispatch.started") | .GpuKitFiles~exists(jobDir||"/remote.terminal")) then do
      return self~statusLocked(id,task,timeoutSeconds)
    end
  end
  facts=.directory~new
  effect=.GpuKitFiles~exists(jobDir||"/dispatch.started")
  if alive then do
    if snap["SUBMITTED_AT_EPOCH"]\==.nil then do
      if .GpuKitFiles~epoch-snap["SUBMITTED_AT_EPOCH"]>snap["MAX_GPU_SECONDS"]+self~config~value("GRACE_SECONDS") then do
        .GpuKitFiles~killWorker(pid)
        alive=.false
        effect=.GpuKitFiles~exists(jobDir||"/dispatch.started")
      end
    end
  end
  if alive then do
    if state=="CANCEL_REQUESTED" then return self~public(snap,id)
    nextState="RUNNING"
  end
  else do
    /* Even pre-effect loss is held for an operator, not automatically replayed. */
    if effect then nextState="UNCERTAIN"
    else nextState="LOST"
    facts["RECONCILIATION"]="Account reservation retained. No retry; reconcile exact remote event and billing."
    transport=.GpuKitFiles~firstLine(jobDir||"/transport.failure")
    if transport\=="" then facts["TRANSPORT_FAILURE"]=transport
  end
  if nextState\==state then snap=self~journal~advance(id,nextState,facts)
  return self~public(snap,id)
::method cancel
  expose controllerDepth
  use strict arg id,task
  /* The inherited submit may call status to attach. That is re-entrant. */
  if controllerDepth>0 then return self~cancelLocked(id,task)
  self~enterControl
  signal on syntax name controlFailed
  answer=self~cancelLocked(id,task)
  self~leaveControl
  return answer
controlFailed:
  self~leaveControl
  raise syntax 88.900 array("HF controller cancel failed; inspect exact request journal")
::method cancelLocked
  use strict arg id,task
  self~journal~verifyBinding(id,self~canonical(task))
  snap=self~journal~snapshot(id)
  if wordpos(snap["STATE"],"SUCCEEDED FAILED CANCELLED REJECTED")>0 then return self~public(snap,id)
  jobDir=self~journal~jobDirectory(id)
  .GpuKitFiles~writeLines(jobDir||"/cancel.request",.array~of("REQUESTED"))
  facts=.directory~new
  facts["RECONCILIATION"]="Cancellation requested, no remote cancellation asserted"
  snap=self~journal~advance(id,"CANCEL_REQUESTED",facts)
  return self~public(snap,id)

::requires "GpuProviderKit.cls"
::requires "HFGpuRuntime.cls"

::requires "HFGpuReceiptHash.cls"

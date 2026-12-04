/* Architecture: Tom Dyer. Code: ChatGPT.
   Provider-neutral completion gate for canonical matrix outputs.
   Storage authority is the estate StorageCommandService, not a second catalogue.
   Only an explicitly designated single SAFE local replica is in scope. */
::options digits 30
/* Reuse the estate's resident OpenSSL crypto target without installing a
   process-wide runtime switch. Only the PURE exact-byte digest operation. */
::class GpuFabricDigest public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-04"
::attribute nativeAvailable get
::method init
  expose target contract bytesClass nativeAvailable
  use strict arg allowNative=.true
  nativeAvailable=.false; target=.nil
  if allowNative\==.true then return
  signal on syntax name unavailable
  pkg=.context~package~loadPackage("CryptoForeignRuntimeProvider.cls")
  installer=pkg~findClass("CryptoForeignRuntimeInstaller")
  runtime=.context~package~loadPackage("RuntimeImplementationReference.cls")
  contract=runtime~findClass("RuntimeOperationContract")~new("crypto.sha256.digest/1","PURE","SAFE")
  bytesClass=runtime~findClass("RuntimeExactBytes")
  target=pkg~findClass("CryptoForeignRuntimeTarget")~new(installer~defaultDirectBridge,installer~defaultCompatBridge)
  if self~nativeDigest("abc")\=="ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" then signal unavailable
  if self~nativeDigest("00"x)\=="6e340b9cffb37a989ca544e6bb780a2c78901d3fb33738768511a30617afa01d" then signal unavailable
  nativeAvailable=.true
  return
unavailable:
  nativeAvailable=.false
  return
::method nativeDigest
  expose target contract bytesClass
  use strict arg raw
  request=.directory~new
  request["data_hex"]=bytesClass~new(raw)
  observed=target~runtimeImplementationInvoke("crypto.sha256.digest/1",request,contract)
  if \observed~completed then raise syntax 88.900 array("Resident crypto unavailable")
  if observed~providerId\=="foreign.openssl.crypto" then raise syntax 88.900 array("Unexpected crypto provider")
  digest=observed~value~lower
  if length(digest)\=64 | verify(digest,"0123456789abcdef")\=0 then raise syntax 88.900 array("Invalid crypto digest")
  return digest
::method digest
  expose nativeAvailable
  use strict arg raw
  if \raw~isA(.string) then raise syntax 88.900 array("Exact bytes required")
  d=.directory~new
  if nativeAvailable then do
    signal on syntax name fallback
    d["DIGEST"]=self~nativeDigest(raw)
    d["PATH"]="FOREIGN_OPENSSL_SHA256"
    return d
  end
fallback:
  signal off syntax
  d["DIGEST"]=.SHA256~new(raw)~digest~lower
  d["PATH"]="ESTATE_SHA256"
  return d

::class GpuFabricOutputAuthority public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-04"
::attribute executionMode get
::attribute id get
::method init
  expose authorityRoot objectRoot node vendor site executionMode id commitGate digestEngine
  use strict arg authorityRoot,objectRoot,node,vendor,site,safety,executionMode
  if safety\=="SAFE" then raise syntax 88.900 array("Explicit SAFE storage designation required")
  if executionMode\=="LIVE" & executionMode\=="FIXTURE" then raise syntax 88.900 array("Storage mode required")
  do path over .array~of(authorityRoot,objectRoot)
    if path~left(1)\=="/" | path~right(1)=="/" | path~pos("0a"x)>0 | path~pos("0d"x)>0 then raise syntax 88.900 array("Absolute existing private storage roots required")
    if (path||"/")~pos("/../")>0 | (path||"/")~pos("/./")>0 | path~pos("//")>0 then raise syntax 88.900 array("Use canonical real directory paths")
    if \SysIsFileDirectory(path) then raise syntax 88.900 array("Storage directory does not exist")
  end
  /* Neither storage authority checkpoints nor the retained objects may be the
     worker's transient job directory. The operator owns these exclusive roots. */
  if authorityRoot==objectRoot | (authorityRoot||"/")~pos(objectRoot||"/")==1 | (objectRoot||"/")~pos(authorityRoot||"/")==1 then raise syntax 88.900 array("Use separate authority and object roots")
  do identity over .array~of(node,vendor,site)
    if identity=="" | verify(identity,"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-")\=0 then raise syntax 88.900 array("Explicit node/vendor/site token required")
  end
  commitGate=.object~new
  digestEngine=.GpuFabricDigest~new
  id=.SHA256~new(authorityRoot||"00"x||objectRoot||"00"x||node||"00"x||vendor||"00"x||site||"00"x||executionMode)~digest~lower
::method digestBytes
  expose digestEngine
  use strict arg raw
  return digestEngine~digest(raw)
::method ready
  expose authorityRoot objectRoot
  if \SysIsFileDirectory(authorityRoot) | \SysIsFileDirectory(objectRoot) then return .false
  return \SysIsFileDirectory(authorityRoot||"/gpu.commit.lock")
::method preflight
  expose authorityRoot objectRoot
  /* An unavailable/obviously unwritable storage root must not consume GPU.
     This is a probe, not a reservation against later capacity failure. */
  if \self~ready then return .false
  lock=authorityRoot||"/gpu.commit.lock"
  if SysMkDir(lock)\=0 then return .false
  probe=""
  signal on syntax name unavailable
  probe=SysTempFileName(objectRoot||"/.gpu-probe-????????")
  if probe=="" then signal unavailable
  .GpuKitFiles~writeText(probe,"probe")
  if .GpuKitFiles~readBytes(probe)\=="probe" then signal unavailable
  if SysFileDelete(probe)\=0 then signal unavailable
  return SysRmDir(lock)==0
unavailable:
  if probe\=="" then ignore=SysFileDelete(probe)
  ignore=SysRmDir(lock)
  return .false
::method bindingState
  expose authorityRoot
  use strict arg virtualPath
  if \self~validBinding(virtualPath) then return "UNKNOWN"
  if \self~ready then return "UNKNOWN"
  signal on syntax name unreadable
  disk=.StorageAuthorityStore~new(authorityRoot)~load
  if disk==.nil then do
    /* Missing authority on a genuinely new root differs from a torn/corrupt
       existing authority. Never assume a damaged authority has no request. */
    do leaf over .array~of("CURRENT","authority.a","authority.b","catalogue.a","catalogue.b","CURRENT.tmp","authority.a.tmp","authority.b.tmp","catalogue.a.tmp","catalogue.b.tmp")
      if SysFileExists(authorityRoot||"/"||leaf) then return "UNKNOWN"
    end
    return "ABSENT"
  end
  ns=disk~namespace("rexx-gpu")
  if ns==.nil then return "ABSENT"
  if ns~localBinding(virtualPath)==.nil then return "ABSENT"
  return "BOUND"
unreadable:
  return "UNKNOWN"
::method publish
  expose authorityRoot objectRoot commitGate
  use strict arg virtualPath,bytes,digest
  /* The namespace is dedicated to GPU C output, not a general write API. */
  if \self~validBinding(virtualPath) then return self~failure("INVALID_BINDING")
  /* Check size and digest again before any storage mutation. */
  if length(digest)\=64 | verify(digest,"0123456789abcdef")\=0 then return self~failure("BAD_DIGEST")
  if \bytes~isA(.string) then return self~failure("BAD_TENSOR_BYTES")
  if self~digestBytes(bytes)["DIGEST"]\==digest then return self~failure("INPUT_DIGEST_MISMATCH")
  if bytes~length<4 | bytes~length//4\=0 | bytes~length>262144 then return self~failure("BAD_TENSOR_BYTES")
  if \self~ready then return self~failure("STORAGE_NOT_READY")
  lock=authorityRoot||"/gpu.commit.lock"
  if SysMkDir(lock)\=0 then return self~failure("STORAGE_LOCKED")
  /* A hard crash leaves the guard. Never automatically steal it. */
  signal on syntax name interrupted
  response=self~publishLocked(virtualPath,bytes,digest,commitGate)
  signal off syntax
  if SysRmDir(lock)\=0 then return self~failure("STORAGE_GUARD_RETAINED")
  return response
interrupted:
  /* Normal Rexx condition, not a lost process. Reload on the next status. */
  ignore=SysRmDir(lock)
  return self~failure("STORAGE_OPERATION_FAILED")
::method validBinding
  use strict arg virtualPath
  parse var virtualPath "/gpu/" providerKey "/" requestKey "/" leaf
  if leaf\=="C.f32" | providerKey=="" | requestKey=="" then return .false
  if verify(providerKey||requestKey,"0123456789abcdef")\=0 then return .false
  if length(providerKey)//2\=0 | length(requestKey)//2\=0 then return .false
  if length(providerKey)>256 | length(requestKey)>256 then return .false
  return virtualPath=="/gpu/"||providerKey||"/"||requestKey||"/C.f32"
::method publishLocked
  expose authorityRoot objectRoot node vendor site commitGate
  use strict arg virtualPath,bytes,digest,gate
  if gate\==commitGate then raise syntax 88.900 array("Storage commit gate is internal")
  typeName="application/x-rexx-gpu-tensor-le"
  objectId="sha256:"||digest
  filePath=objectRoot||"/"||digest||".f32"
  service=.StorageCommandService~new(authorityRoot,node,"SAFE",vendor,site)
  ns=service~snapshot~namespace("rexx-gpu")
  bind=.nil
  if ns\==.nil then bind=ns~localBinding(virtualPath)
  if bind\==.nil then do
    if bind~ref~objectId\==objectId | bind~ref~digest\==objectId then return self~failure("BOUND_INTEGRITY")
    return self~verifyPersisted(virtualPath,filePath,digest,bytes~length,typeName)
  end
  obj=service~snapshot~catalogue~get(objectId)
  if obj\==.nil then do
    if obj~ref~digest\==objectId | obj~sizeBytes\=bytes~length | obj~mediaType\==typeName then return self~failure("OBJECT_CONFLICT")
  end
  /* Publish only a complete, verified same-directory stage. Never overwrite
     a retained content-addressed file, even if an existing file is corrupt. */
  if \SysFileExists(filePath) then do
    stage=SysTempFileName(objectRoot||"/.gpu-stage-????????")
    if stage=="" then return self~failure("STAGE_FAILED")
    .GpuKitFiles~writeText(stage,bytes)
    if \self~fileMatches(stage,digest,bytes~length) then do
      ignore=SysFileDelete(stage)
      return self~failure("STAGE_INTEGRITY")
    end
    if SysFileExists(filePath) then do
      ignore=SysFileDelete(stage)
      return self~failure("TARGET_CONFLICT")
    end
    if SysFileMove(stage,filePath)\=0 then do
      ignore=SysFileDelete(stage)
      return self~failure("PUBLISH_FAILED")
    end
  end
  if \self~fileMatches(filePath,digest,bytes~length) then return self~failure("OBJECT_INTEGRITY")
  registered=service~registerFile(filePath,digest||".f32",typeName)
  if \registered["ok"] then return self~failure("CATALOGUE_REGISTER_FAILED")
  if registered["object"]~ref~objectId\==objectId then return self~failure("CATALOGUE_ID_MISMATCH")
  bound=service~bindExisting(objectId,virtualPath,"rexx-gpu")
  if \bound["ok"] then return self~failure("CATALOGUE_BIND_FAILED")
  return self~verifyPersisted(virtualPath,filePath,digest,bytes~length,typeName)
::method verifyPersisted
  expose authorityRoot node vendor site id executionMode
  use strict arg virtualPath,filePath,digest,byteCount,typeName
  /* Reopen the on-disk authority, not the in-memory return from registerFile. */
  disk=.StorageAuthorityStore~new(authorityRoot)~load
  if disk==.nil then return self~failure("CATALOGUE_NOT_PERSISTED")
  ns=disk~namespace("rexx-gpu")
  if ns==.nil then return self~failure("BINDING_NOT_PERSISTED")
  bind=ns~localBinding(virtualPath)
  objectId="sha256:"||digest
  if bind==.nil then return self~failure("BINDING_NOT_PERSISTED")
  if bind~ref~objectId\==objectId | bind~ref~digest\==objectId | bind~writePolicy\==.StorageWritePolicy~READ_ONLY then return self~failure("BOUND_INTEGRITY")
  obj=disk~catalogue~get(objectId)
  if obj==.nil then return self~failure("BOUND_INTEGRITY")
  if obj~ref~digest\==objectId | obj~sizeBytes\=byteCount | obj~mediaType\==typeName then return self~failure("BOUND_INTEGRITY")
  if \self~fileMatches(filePath,digest,byteCount) then return self~failure("BOUND_INTEGRITY")
  if \self~verifiedReplica(obj,filePath,objectId) then return self~failure("BOUND_INTEGRITY")
  evidence=.directory~new
  evidence["OK"]=.true
  evidence["STORAGE_FABRIC"]="BOUND"
  if executionMode=="FIXTURE" then evidence["STORAGE_FABRIC"]="FIXTURE_BOUND"
  evidence["STORAGE_OBJECT_ID"]=objectId
  evidence["STORAGE_SHA256"]=digest
  evidence["STORAGE_BYTES"]=byteCount
  evidence["STORAGE_SAFE_REPLICAS"]=1
  evidence["STORAGE_AUTHORITY"]=id
  evidence["STORAGE_AUTHORITY_REVISION"]=disk~revision
  evidence["STORAGE_BINDING"]=virtualPath
  evidence["RECEIPT"]="FABRIC-VERIFIED authority="||id "object="||objectId "bytes="||byteCount "replicas=1"
  return evidence
::method verifiedReplica
  expose node vendor site
  use strict arg obj,filePath,objectId
  /* Only count the independently re-read location owned by this authority;
     do not count stale, other-provider or multiply-labelled replicas. */
  proof=.StorageObject~new(obj~ref,obj~displayName,obj~sizeBytes,obj~mediaType)
  do location over obj~locations
    if location~providerId\=="fs:"||node | location~locator\==filePath then iterate
    if location~nodeId\==node | location~vendorId\==vendor | location~siteId\==site then iterate
    if location~failureDomainId\==vendor||"/"||site then iterate
    if location~verificationRef\==objectId | \location~countsAsDurable then iterate
    proof~addLocation(location)
  end
  assessment=.StorageReplicaPolicy~new~assess(proof,.StorageReplicaRequirement~new(1,1,1,1))
  return assessment~satisfied & assessment~durableReplicas=1
::method validateInputRoot
  expose authorityRoot objectRoot
  use strict arg root
  do path over .array~of(authorityRoot,objectRoot)
    if root==path | (root||"/")~pos(path||"/")==1 | (path||"/")~pos(root||"/")==1 then raise syntax 88.900 array("Use a separate private retained input journal")
  end
::method readArtifact
  expose authorityRoot objectRoot commitGate
  use strict arg artifact
  if \artifact~isA(.GpuArtifact) then raise syntax 88.900 array("Typed GpuArtifact required")
  digest=artifact~sha256~lower
  objectId="sha256:"||digest
  byteCount=artifact~bytes
  typeName="application/x-rexx-gpu-tensor-le"
  if artifact~objectId\==objectId | artifact~mediaType\==typeName then raise syntax 88.900 array("Canonical tensor content identity required")
  if byteCount<4 | byteCount//4\=0 | byteCount>262144 then raise syntax 88.900 array("Artifact outside materialisation envelope")
  if \self~ready then raise syntax 88.900 array("Storage input authority unavailable")
  lock=authorityRoot||"/gpu.commit.lock"
  if SysMkDir(lock)\=0 then raise syntax 88.900 array("Storage input authority busy")
  signal on syntax name readFailed
  raw=self~readArtifactLocked(artifact,commitGate)
  signal off syntax
  if SysRmDir(lock)\=0 then raise syntax 88.900 array("Storage input guard retained")
  return raw
readFailed:
  ignore=SysRmDir(lock)
  raise syntax 88.900 array("Storage input is not verified; no compute admission")
::method readArtifactLocked
  expose authorityRoot objectRoot commitGate
  use strict arg artifact,gate
  if gate\==commitGate then raise syntax 88.900 array("Storage read gate is internal")
  digest=artifact~sha256~lower
  objectId=artifact~objectId
  byteCount=artifact~bytes
  disk=.StorageAuthorityStore~new(authorityRoot)~load
  if disk==.nil then raise syntax 88.900 array("Input catalogue missing or unreadable")
  obj=disk~catalogue~get(objectId)
  if obj==.nil then raise syntax 88.900 array("Input object is not in the catalogue")
  if obj~ref~objectId\==objectId | obj~ref~digest\==objectId | obj~sizeBytes\=byteCount | obj~mediaType\==artifact~mediaType then raise syntax 88.900 array("Input object metadata mismatch")
  filePath=objectRoot||"/"||digest||".f32"
  if \self~verifiedReplica(obj,filePath,objectId) then raise syntax 88.900 array("No qualified local input replica")
  if \SysFileExists(filePath) then raise syntax 88.900 array("Input replica missing")
  if stream(filePath,"C","QUERY SIZE")\=byteCount then raise syntax 88.900 array("Input replica size mismatch")
  raw=.GpuKitFiles~readBytes(filePath)
  /* Hash exactly the bytes returned, not a separate read of the pathname. */
  if raw~length\=byteCount | self~digestBytes(raw)["DIGEST"]\==digest then raise syntax 88.900 array("Input replica content mismatch")
  return raw
::method storedTensor
  expose objectRoot id executionMode
  use strict arg job
  if \job~isA(.GpuJob) then raise syntax 88.900 array("GpuJob required")
  if job~state\=="SUCCEEDED" then raise syntax 88.900 array("Storage is not committed")
  ev=job~evidence
  if ev["STORAGE_AUTHORITY"]\==id then raise syntax 88.900 array("Wrong Storage authority")
  expectedMode="BOUND"
  if executionMode=="FIXTURE" then expectedMode="FIXTURE_BOUND"
  if ev["STORAGE_FABRIC"]\==expectedMode then raise syntax 88.900 array("Storage binding not proven")
  digest=ev["STORAGE_SHA256"]
  if length(digest)\=64 | verify(digest,"0123456789abcdef")\=0 then raise syntax 88.900 array("Invalid storage digest")
  virtualPath=ev["STORAGE_BINDING"]
  if \self~validBinding(virtualPath) then raise syntax 88.900 array("Invalid storage binding")
  if virtualPath\=="/gpu/"||ev["PROVIDER"]~c2x~lower||"/"||job~id~c2x~lower||"/C.f32" then raise syntax 88.900 array("Storage binding/request mismatch")
  tensor=job~result["C"]
  if \tensor~isA(.GpuTensor) then raise syntax 88.900 array("Tensor required")
  if tensor~dtype\=="FLOAT32" then raise syntax 88.900 array("FLOAT32 required")
  byteCount=tensor~elements*4
  typeName="application/x-rexx-gpu-tensor-le"
  if ev["STORAGE_BYTES"]\=byteCount then raise syntax 88.900 array("Receipt size mismatch")
  if ev["STORAGE_OBJECT_ID"]\=="sha256:"||digest then raise syntax 88.900 array("Receipt identity mismatch")
  proof=self~verifyPersisted(virtualPath,objectRoot||"/"||digest||".f32",digest,byteCount,typeName)
  if \proof["OK"] then raise syntax 88.900 array("Storage integrity not verified")
  artifact=.GpuArtifact~new("sha256:"||digest,digest,byteCount,typeName)
  return .GpuTensor~new("FLOAT32",tensor~shape,artifact)
::method fileMatches
  use strict arg filePath,digest,byteCount
  if \SysFileExists(filePath) then return .false
  if stream(filePath,"C","QUERY SIZE")\=byteCount then return .false
  return .StoragePosixSha256Verifier~new~digestFile(filePath)~lower==digest
::method failure
  use strict arg code
  d=.directory~new
  d["OK"]=.false; d["CODE"]=code
  return d

::class GpuStorageProvider public subclass GpuProvider
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-04"
::attribute id get
::method init
  expose child storage id projectionGate
  use strict arg child,storage
  if \child~isA(.GpuProvider) | \storage~isA(.GpuFabricOutputAuthority) then raise syntax 88.900 array("Provider and real Storage authority required")
  if child~executionMode\==storage~executionMode then raise syntax 88.900 array("Provider/storage mode mismatch")
  projectionGate=.object~new
  id="fabric@"||.SHA256~new(child~id||"00"x||storage~id)~digest~lower
::method executionMode
  expose child
  return child~executionMode
::method capabilities
  expose child
  caps=child~capabilities~copy
  caps["PROVIDER"]=self~id
  caps["COMPUTE_PROVIDER"]=child~id
  caps["STORAGE_FABRIC"]="REQUIRED_SINGLE_SAFE_REPLICA"
  caps["STORAGE_OUTPUTS"]="matrix.matmul@1/C FLOAT32"
  return caps
::method quota
  expose child
  return child~quota
::method submit
  expose child storage projectionGate
  use strict arg task,requestId
  self~checkTask(task)
  if \storage~preflight then raise syntax 88.900 array("Storage not ready; no GPU dispatch attempted by decorator")
  binding=storage~bindingState(self~bindingPath(requestId))
  if binding=="UNKNOWN" then raise syntax 88.900 array("Storage binding state unknown; no GPU dispatch attempted")
  /* A retained Fabric binding is evidence of earlier computation. Even if
     a base journal has been lost, attempting submit would risk a replay. */
  if binding=="BOUND" then return self~project(task,requestId,child~status(requestId,task,10),projectionGate)
  return self~project(task,requestId,child~submit(task,requestId),projectionGate)
::method status
  expose child projectionGate
  use strict arg requestId,task,timeoutSeconds
  self~checkTask(task)
  return self~project(task,requestId,child~status(requestId,task,timeoutSeconds),projectionGate)
::method cancel
  expose child projectionGate
  use strict arg requestId,task
  self~checkTask(task)
  return self~project(task,requestId,child~cancel(requestId,task),projectionGate)
::method checkTask
  use strict arg task
  if \task~isA(.GpuTask) then raise syntax 88.900 array("GpuTask required")
  if task~operation\=="matrix.matmul@1" then raise syntax 88.900 array("Storage completion supports matrix.matmul@1 only")
  expected=task~outputs
  if expected~items\=1 then raise syntax 88.900 array("Storage completion supports C only")
  if expected[1]\=="C" then raise syntax 88.900 array("Storage completion supports C only")
  inputs=task~inputs
  if inputs~items\=2 | \inputs~hasIndex("A") | \inputs~hasIndex("B") then raise syntax 88.900 array("A and B required")
  do name over .array~of("A","B")
    tensor=inputs[name]
    if \tensor~isA(.GpuTensor) then raise syntax 88.900 array("Inline FLOAT32 input required")
    if tensor~dtype\=="FLOAT32" then raise syntax 88.900 array("Inline FLOAT32 input required")
    if \tensor~payload~isA(.array) then raise syntax 88.900 array("Artifact input materialisation is not bound")
    dims=tensor~shape
    if dims~items\=2 then raise syntax 88.900 array("Rank-two matrices required")
    if tensor~elements<1 | tensor~elements>65536 then raise syntax 88.900 array("Matrix exceeds inline envelope")
  end
  if inputs["A"]~shape[2]\=inputs["B"]~shape[1] then raise syntax 88.900 array("Incompatible matrix dimensions")
  if inputs["A"]~shape[1]*inputs["B"]~shape[2]>65536 then raise syntax 88.900 array("Output exceeds inline envelope")
::method project
  expose child storage id projectionGate
  use strict arg task,requestId,snapshot,gate
  if gate\==projectionGate then raise syntax 88.900 array("Provider projection is internal")
  /* Validate the base provider snapshot with the existing public contract. */
  handle=.GpuJob~new(child,task,requestId,snapshot)
  out=handle~evidence
  out["COMPUTE_PROVIDER"]=child~id
  out["PROVIDER"]=id
  out["SEQUENCE"]=out["SEQUENCE"]*2
  out["STORAGE_FABRIC"]="NOT_COMMITTED"
  if handle~state\=="SUCCEEDED" then return out
  outputs=handle~result
  localReceipt=out["RECEIPT"]
  out["SOURCE_RECEIPT"]=localReceipt
  out~remove("RECEIPT")
  out["STATE"]="COMMITTING"
  /* Never resubmit computation on storage trouble. A later status/attach
     retries only the idempotent content/namespace commit. */
  verdict=self~commitResult(task,requestId,outputs,localReceipt,projectionGate)
  if \verdict["OK"] then do
    if verdict["CODE"]=="BOUND_INTEGRITY" then raise syntax 88.900 array("Committed Storage Fabric binding failed readback; no GPU retry")
    out["STORAGE_ERROR"]=verdict["CODE"]
    return out
  end
  do key over verdict~allIndexes
    if key\=="OK" then out[key]=verdict[key]
  end
  out["SEQUENCE"]+=1
  out["STATE"]="SUCCEEDED"
  out["RESULT"]=outputs
  return out
::method bindingPath
  expose id
  use strict arg requestId
  return "/gpu/"||id~c2x~lower||"/"||requestId~c2x~lower||"/C.f32"
::method commitResult
  expose storage id projectionGate
  use strict arg task,requestId,outputs,localReceipt,gate
  if gate\==projectionGate then raise syntax 88.900 array("Provider commit is internal")
  tensor=outputs["C"]
  if \tensor~isA(.GpuTensor) then return storage~failure("UNSUPPORTED_OUTPUT")
  if tensor~dtype\=="FLOAT32" then return storage~failure("UNSUPPORTED_OUTPUT")
  payload=tensor~payload
  if \payload~isA(.array) then return storage~failure("UNSUPPORTED_OUTPUT")
  shape=tensor~shape
  if shape~items\=2 then return storage~failure("OUTPUT_SHAPE")
  inputs=task~inputs
  if shape[1]\=inputs["A"]~shape[1] | shape[2]\=inputs["B"]~shape[2] then return storage~failure("OUTPUT_SHAPE")
  /* The kit receipt is the hash of the actual worker bytes. Reconstructed
     bytes must match it exactly, including signed zero and rounding. */
  parse var localReceipt "LOCAL-VERIFIED sha256=" digest " bytes=" expectedBytes
  if localReceipt\=="LOCAL-VERIFIED sha256="||digest "bytes="||expectedBytes then return storage~failure("SOURCE_RECEIPT_INVALID")
  if length(digest)\=64 | verify(digest,"0123456789abcdef")\=0 then return storage~failure("SOURCE_RECEIPT_INVALID")
  if \datatype(expectedBytes,"W") then return storage~failure("SOURCE_RECEIPT_INVALID")
  if expectedBytes\=tensor~elements*4 then return storage~failure("SOURCE_RECEIPT_INVALID")
  signal on syntax name encodeFailed
  raw=.GpuFloat32~encodeAll(payload)
  signal off syntax
  if raw~length\=expectedBytes then return storage~failure("SOURCE_RECEIPT_INVALID")
  if storage~digestBytes(raw)["DIGEST"]\==digest then return storage~failure("SOURCE_BYTES_MISMATCH")
  /* Hex-encoded IDs cannot form .. or alias path components. */
  virtualPath=self~bindingPath(requestId)
  return storage~publish(virtualPath,raw,digest)
encodeFailed:
  return storage~failure("SOURCE_BYTES_INVALID")

::requires "GpuProviderKit.cls"
::requires "StorageCommand.cls"

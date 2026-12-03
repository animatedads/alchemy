/* Concrete worker-facing implementation over the existing HF Space Job API.
   Detached launch, idempotency and durable commit belong to the shared
   provider kit/authority, not this operation-specific worker. */
::class HFGpuSpaceWorker public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-03"
::method init
  expose runner
  use strict arg runner
  if \runner~isA(.HFSpaceJobRunner) then raise syntax 88.900 array("HFSpaceJobRunner required")
  target=runner~adapter~target
  if target~payloadParameter\=="request" | target~controlParameter\=="_job" then raise syntax 88.900 array("Wrong managed Space protocol")
  if target~largeEndpoint~name\=="rexx_gpu_large" | target~xlargeEndpoint~name\=="rexx_gpu_xlarge" then raise syntax 88.900 array("Wrong GPU Space endpoints")
::method execute
  expose runner
  use strict arg task,id
  numeric digits 30
  p=.HFGpuMatrix~encode(task,id)
  /* runner is constructed with authoritative included-only reservation.
     Local budget is not a durable, account-wide admission mechanism. */
  req=.HFSpaceJobRequirement~new("GPU",(task~minVramBytes+1048575)%1048576,task~maxGpuSeconds,.false,.true,.false)
  spec=.HFSpaceJobSpec~new(id,req,p,.array~new,"",.true,"REXX_GPU_MATRIX_MATMUL_V1")
  remote=runner~run(spec)
  if \remote~success then raise syntax 88.900 array("REMOTE_UNRESOLVED: reconcile exact job")
  if remote~jobId\==id | remote~eventId=="" | remote~quotaSource\=="INCLUDED" then raise syntax 88.900 array("REMOTE_UNRESOLVED: identity or quota")
  doc=.json~fromJSON(remote~completeData)
  if doc~isA(.array) then do
    if doc~items<>1 then raise syntax 88.900 array("Invalid output envelope")
    doc=doc[1]
  end
  ev=.HFGpuMatrix~verifyOutput(task,id,doc)
  ev["EVENT_ID"]=remote~eventId
  ev["ENDPOINT"]=remote~endpoint
  ev["QUOTA_RESERVED_SECONDS"]=remote~quotaCostSeconds
  /* Not a durable receipt. Commit/verification is performed by the authority. */
  return ev
::requires "HFGpuMatrix.cls"
::requires "HuggingFaceSpaceJob.cls"

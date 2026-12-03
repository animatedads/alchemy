parse arg bridgeDir cert
cfg=.ApiHttpTransportConfig~new
cfg~bridgeDirectory=bridgeDir; cfg~caFile=cert
cfg~httpVersionPolicy="HTTP1_ONLY"
cfg~readTimeout=60; cfg~writeTimeout=10
transport=.ApiHttpsTransport~new(cfg)
client=.ApiClient~new(transport)
t=.HFSpaceTarget~new("test/rexx-gpu","https://localhost:18445",.nil,.nil, -
 .HFSpaceEndpoint~new("rexx_gpu_large","V1_DATA"),.HFSpaceEndpoint~new("rexx_gpu_xlarge","V1_DATA"),"_job","request")
root="/tmp/rexx-hf-https-"||.GpuKitFiles~epoch||"-"||random(1,99999)
.GpuKitFiles~makeTree(root)
dir=root||"/success"; .GpuKitFiles~makeTree(dir)
adapter=.HFGpuJournaledAdapter~new(client,.nil,t,dir)
info=adapter~apiInfo
if \info~ok then do
 say "FAIL API info" info~status info~errorCode
 exit 1
end
runner=.HFSpaceJobRunner~new(adapter,.HFZeroGpuQuotaBudget~new(2400,2400,.false,"FIXTURE"))
worker=.HFGpuSpaceWorker~new(runner)
ins=.directory~new
ins["A"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
ins["B"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
task=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,.directory~new,"ANY_GPU")
ev=worker~execute(task,"GRADIO-FIXTURE-001")
c=ev["RESULT"]["C"]; expected=.array~of(19,22,43,50)
do i=1 to expected~items
 if c~payload[i]<>expected[i] then exit 2
end
if ev["DEVICE_NAME"]~pos("FIXTURE")=0 then exit 3
if \.GpuKitFiles~exists(dir||"/dispatch.started") | \.GpuKitFiles~exists(dir||"/remote.terminal") then exit 4
if .GpuKitFiles~firstLine(dir||"/event.id")\==ev["EVENT_ID"] then exit 5
say "PASS: actual native HTTPS, Gradio SSE, Rexx bridge, journaled adapter, mock CUDA, exact event ID"
signed=.directory~new
signed["A"]=.GpuTensor~new("FLOAT32",.array~of(2,3),.array~of(-1,2,-3,4,-5,6))
signed["B"]=.GpuTensor~new("FLOAT32",.array~of(3,2),.array~of(2,-1,0,3,-2,4))
other=.GpuTask~new("matrix.matmul@1",signed,.array~of("C"),20,.directory~new,"ANY_GPU")
dir=root||"/signed"; .GpuKitFiles~makeTree(dir)
worker=makeWorker(client,t,dir)
ev=worker~execute(other,"GRADIO-SIGNED")
oracle=.array~of(4,-5,-4,5)
c=ev["RESULT"]["C"]~payload
do i=1 to 4
  if c[i]<>oracle[i] then exit 6
end
say "PASS: non-square signed matrix via real HTTPS and real Rexx bridge"
/* CPU unavailable completes with a remote failure, not an accelerator receipt. */
dir=root||"/no-cuda"; .GpuKitFiles~makeTree(dir)
worker=makeWorker(client,t,dir)
if \fails(worker,task,"GRADIO-NO-CUDA") then exit 7
if \.GpuKitFiles~exists(dir||"/remote.terminal") then exit 8
if .GpuKitFiles~readBytes(dir||"/remote-response.json")~pos("REXX_GPU_DISPATCH_FAILED")=0 then exit 9
say "PASS: remote CUDA refusal, exact terminal event and no success"
/* An SSE error is not accepted as a completed invocation. */
dir=root||"/sse-error"; .GpuKitFiles~makeTree(dir)
worker=makeWorker(client,t,dir)
if \fails(worker,task,"GRADIO-SSE-ERROR") then exit 10
if \.GpuKitFiles~exists(dir||"/dispatch.started") | \.GpuKitFiles~exists(dir||"/event.id") | .GpuKitFiles~exists(dir||"/remote.terminal") then exit 11
if .GpuKitFiles~firstLine(dir||"/transport.failure")\=="POLL REMOTE_ERROR" then exit 15
if \fails(worker,task,"GRADIO-SSE-ERROR") then exit 12
say "PASS: real SSE error retains uncertainty; duplicate POST blocked"
/* Cancellation already recorded before any POST. */
dir=root||"/cancel"; .GpuKitFiles~makeTree(dir)
.GpuKitFiles~writeLines(dir||"/cancel.request",.array~of("REQUESTED"))
worker=makeWorker(client,t,dir)
if \fails(worker,task,"GRADIO-CANCEL") then exit 13
if .GpuKitFiles~exists(dir||"/dispatch.started") then exit 14
say "PASS: actual journaled adapter pre-effect cancellation refuses submission"
transport~close
say "PASS 5 real local HTTPS/Gradio interop scenarios; mock CUDA, no actual allocation"
exit 0
makeWorker: procedure
  use strict arg client,t,dir
  adapter=.HFGpuJournaledAdapter~new(client,.nil,t,dir)
  return .HFGpuSpaceWorker~new(.HFSpaceJobRunner~new(adapter,.HFZeroGpuQuotaBudget~new(2400,2400,.false,"FIXTURE")))
fails: procedure
  use strict arg worker,task,id
  signal on syntax name caught
  ev=worker~execute(task,id)
  return .false
caught:
  return .true
::requires "HFGpuRuntime.cls"

parse arg bridgeDir cert
cfg=.ApiHttpTransportConfig~new
cfg~bridgeDirectory=bridgeDir; cfg~caFile=cert
cfg~httpVersionPolicy="HTTP1_ONLY"
cfg~readTimeout=60; cfg~writeTimeout=10
transport=.ApiHttpsTransport~new(cfg)
client=.ApiClient~new(transport)
t=.HFSpaceTarget~new("test/rexx-gpu","https://localhost:18445",.nil,.nil, -
 .HFSpaceEndpoint~new("rexx_gpu_large","V1_DATA"),.HFSpaceEndpoint~new("rexx_gpu_xlarge","V1_DATA"),"_job","request")
adapter=.HFSpaceApiAdapter~new(client,.nil,t)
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
transport~close
say "PASS: actual native HTTPS API Client, Gradio SSE, upstream ooRexx/Python bridge, mock CUDA oracle"
exit 0
::requires "HFGpuSpaceWorker.cls"

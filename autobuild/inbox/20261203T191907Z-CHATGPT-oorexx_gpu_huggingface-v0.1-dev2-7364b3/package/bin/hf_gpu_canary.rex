/* Submit exactly one stable identity; repeating attaches, never retries. */
parse arg path id
if path=="" | id=="" then do
  say "Usage: rexx bin/hf_gpu_canary.rex CONFIG REQUEST-ID"
  exit 2
end
provider=.HFGpuProvider~new(.HFGpuConfig~new(path))
if provider~executionMode\=="LIVE" then raise syntax 88.900 array("Canary requires LIVE configuration")
gpu=.Gpu~new(provider)
ins=.directory~new
ins["A"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
ins["B"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
task=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,.directory~new,"ANY_GPU")
job=gpu~submit(task,id)
job~wait(400,2)
ev=job~evidence
do key over ev~allIndexes
  say key||"="||ev[key]
end
if job~state\=="SUCCEEDED" then exit 1
c=job~result["C"]~payload
if c[1]<>19 | c[2]<>22 | c[3]<>43 | c[4]<>50 then exit 3
say "C =" c[1] c[2] c[3] c[4]
exit 0
::requires "HFGpuProvider.cls"

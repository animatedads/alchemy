/* Composition example (inert, no provider is bundled).
   Call the public routine from an application that has bound a LIVE provider.
 */
::routine gpuMatmul public
  use strict arg provider, requestId, maxGpuSeconds, waitSeconds
  gpu=.Gpu~new(provider)
  a=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
  b=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
  i=.directory~new
  i["A"]=a; i["B"]=b
  t=.GpuTask~new("matrix.matmul@1",i,.array~of("C"),maxGpuSeconds)
  return gpu~submit(t,requestId)~wait(waitSeconds)
::requires "Gpu.cls"

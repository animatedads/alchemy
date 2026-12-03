/* DIRECT CANARY ONLY: named session must already be authorised, exclusively
 * held for this workload and budget-bounded by the operator/lease authority.
 * This never provisions an accelerator, changes a subscription or stops an
 * existing assignment. Remote release remains the lease owner's obligation.
 */
use strict arg sessionName, namespace, maxSeconds
signal on syntax name failed
transport=.nil; k=.nil
a=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
b=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
inputs=.directory~new; inputs["A"]=a; inputs["B"]=b
task=.GpuTask~new("matrix.matmul@1",inputs,.array~of("C"),maxSeconds,.directory~new,"ANY_GPU")
transport=.ColabUpstreamTransport~new(sessionName)
k=.ColabKernel~new(transport,namespace)
ev=.ColabMatrixOperation~execute(k,task)
c=ev["RESULT"]["C"]
expected=.array~of(19,22,43,50)
do i=1 to expected~items
  if c~payload[i]<>expected[i] then raise syntax 88.900 array("Canary oracle mismatch")
end
k~releaseAll
transport~close
say "GPU" ev["DEVICE_NAME"] "CUDA-event seconds" ev["GPU_SECONDS"]
say "C =" c~payload[1] c~payload[2] c~payload[3] c~payload[4]
say "UNCOMMITTED LIVE OBSERVATION; provider-charged seconds UNKNOWN"
exit 0
failed:
  .ColabGpuWorker~disconnect(transport,k)
  say "CANARY FAILED; RECONCILE SESSION"
  exit 1
::requires "ColabGpu.cls"
::requires "ColabUpstreamTransport.cls"

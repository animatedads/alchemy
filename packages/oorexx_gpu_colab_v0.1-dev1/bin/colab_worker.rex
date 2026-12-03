/* Detached ooRexx worker, explicitly launched/fenced by the estate authority.
 * Input envelope and output temp path must be in its private trusted workspace.
 * Output is an UNCOMMITTED observation, never an authoritative result receipt.
 * This is the only worker that loads Josep Maria Blasco's Python bridge.
 */
use strict arg requestFile, observationFile
signal on syntax name failed
if requestFile="" | observationFile="" then exit 2
if stream(observationFile,"C","QUERY EXISTS")<>"" then exit 2
st=.stream~new(requestFile)
if st~open("READ")<>"READY:" then exit 2
if st~chars>16777216 then do; st~close; exit 2; end
doc=.json~new~fromJSON(st~charIn(1,st~chars))
st~close
permit=.directory~new
do key over .array~of("SESSION","NAMESPACE","HARD_BUDGET_BOUND")
  permit[key]=doc["PERMIT"][key]
end
req=doc["TASK"]
inputs=.directory~new
do name over req["INPUTS"]~allIndexes
  spec=req["INPUTS"][name]
  inputs[name]=.GpuTensor~new(spec["DTYPE"],spec["SHAPE"],spec["PAYLOAD"])
end
task=.GpuTask~new(req["OPERATION"],inputs,req["OUTPUTS"],req["MAX_GPU_SECONDS"],req["PARAMETERS"],req["MODEL"],req["MIN_VRAM_BYTES"])
ev=.ColabGpuWorker~execute(.ColabUpstreamFactory~new,task,permit)
outputs=.directory~new
do name over ev["RESULT"]~allIndexes
  t=ev["RESULT"][name]
  d=.directory~new; d["DTYPE"]=t~dtype; d["SHAPE"]=t~shape; d["PAYLOAD"]=t~payload
  outputs[name]=d
end
ev["RESULT"]=outputs
envelope=.directory~new; envelope["ID"]=doc["ID"]
envelope["STATUS"]="UNCOMMITTED_OBSERVATION"; envelope["EVIDENCE"]=ev
st=.stream~new(observationFile)
if st~open("WRITE REPLACE")<>"READY:" then exit 2
st~charOut(.json~new~toJSON(envelope))
st~close
say "COLAB_UNCOMMITTED_OBSERVATION"
exit 0
failed:
  say "COLAB_WORKER_FAILED_RECONCILE_LEASE"
  exit 1
::requires "ColabGpu.cls"
::requires "ColabUpstreamTransport.cls"
::requires "json.cls"

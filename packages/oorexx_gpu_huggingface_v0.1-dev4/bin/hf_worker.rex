/* Detached native worker. Only the remote decorated GPU call uses Python
   libraries through the upstream embedded bridge. */
use strict arg jobDir
signal on syntax name failed
cfg=.HFGpuConfig~new(jobDir||"/worker.conf")
hashAvailable=.HFGpuReceiptHash~install(cfg~value("CRYPTO_BRIDGE"))
if \hashAvailable then say "WARNING: Foreign Runtime SHA-256 unavailable; Crypto fallback only"
wire=.json~fromJSON(.GpuKitFiles~readBytes(jobDir||"/request.json"))
task=.HFGpuMatrix~decode(wire)
rt=.HFGpuRuntime~new(cfg)
before=rt~observe
.GpuKitFiles~writeText(jobDir||"/quota-before.json",.json~toJSON(before))
if \rt~included(before,task) then signal failed
budget=.HFZeroGpuQuotaBudget~new(before["LIMIT_SECONDS"],before["AVAILABLE_SECONDS"],.false,"FRESH_ACCOUNT_METER")
worker=.HFGpuSpaceWorker~new(.HFSpaceJobRunner~new(rt~adapter(jobDir),budget))
ev=worker~execute(task,wire["id"])
after=rt~observe
.GpuKitFiles~writeText(jobDir||"/quota-after.json",.json~toJSON(after))
rt~close
if after["STATUS"]\=="OK" | after["OVERQUOTA_USED_SECONDS"]\==0 then signal failed
c=ev["RESULT"]["C"]; raw=ev["CANONICAL_BYTES"]
.GpuKitFiles~writeText(jobDir||"/C.f32",raw)
.GpuKitFiles~writeLines(jobDir||"/C.txt",c~payload)
hash=.HFGpuReceiptHash~digest(raw)
sha=hash["DIGEST"]
lines=.array~of("STATE=SUCCEEDED","WORKER_HASH_PATH="||hash["PATH"])
do key over "DEVICE_KIND DEVICE_NAME GPU_SECONDS METER_SOURCE ACTUAL_PRECISION CHARGED_SECONDS VRAM_BYTES EVENT_ID ENDPOINT QUOTA_RESERVED_SECONDS"~makeArray(" ")
  lines~append(key||"="||.GpuKitFiles~oneLine(ev[key]))
end
lines~append("ACCOUNT_AVAILABLE_BEFORE="||before["AVAILABLE_SECONDS"])
lines~append("ACCOUNT_AVAILABLE_AFTER="||after["AVAILABLE_SECONDS"])
lines~append("ACCOUNT_METER_SOURCE="||after["SOURCE"])
lines~append("OUTPUT C FLOAT32" c~shape[1]||","||c~shape[2] "C.txt C.f32" sha raw~length)
.GpuKitFiles~writeLinesAtomic(jobDir||"/outcome.txt",lines)
exit 0
failed:
if .GpuKitFiles~exists(jobDir||"/cancel.request") & \.GpuKitFiles~exists(jobDir||"/dispatch.started") then do
  .GpuKitFiles~writeLinesAtomic(jobDir||"/outcome.txt",.array~of("STATE=CANCELLED","CHARGED_SECONDS=UNKNOWN"))
  exit 0
end
if .GpuKitFiles~exists(jobDir||"/dispatch.started") & \.GpuKitFiles~exists(jobDir||"/remote.terminal") then do
  .GpuKitFiles~writeLines(jobDir||"/uncertain.txt",.array~of("Possible remote dispatch; reconcile exact event; never blindly retry"))
  exit 2
end
.GpuKitFiles~writeLinesAtomic(jobDir||"/outcome.txt",.array~of("STATE=FAILED","ERROR_CODE=HF_JOB_NOT_QUALIFIED","ERROR_DETAIL=No verified completion; inspect account and local evidence","CHARGED_SECONDS=UNKNOWN"))
exit 1
::requires "HFGpuProvider.cls"

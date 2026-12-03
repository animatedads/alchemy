/* One-shot operator canary. Explicit included-only approval and exclusive
   account use are preconditions, not supplied by this program. Journal must
   be privately owned by operator. No Space creation/update or paid hardware. */
use strict arg configPath
signal on syntax name fail
s=.stream~new(configPath)
if s~open("READ")\=="READY:" then raise syntax 88.900 array("Configuration unavailable")
if s~chars>16384 then raise syntax 88.900 array("Configuration too large")
conf=.json~fromJSON(s~charIn(1,s~chars)); s~close
if \conf~isA(.directory) then raise syntax 88.900 array("Configuration object required")
action=conf["action"]; repo=conf["repo"]; tokenFile=conf["token_file"]
bridgeDirectory=conf["bridge_directory"]; caFile=conf["ca_file"]; claimDir=conf["claim_directory"]
if action\=="EXECUTE_INCLUDED" then raise syntax 88.900 array("Explicit included-only execution required")
/* A newly created claim is consumed even if validation or dispatch fails.
   Never automatically retry a failed or uncertain canary with a fresh ID. */
if SysMkDir(claimDir)<>0 then raise syntax 88.900 array("Claim exists or could not be created; reconcile")
cfg=.ApiHttpTransportConfig~new
cfg~bridgeDirectory=bridgeDirectory; cfg~caFile=caFile; cfg~verifyPeer=.true; cfg~followRedirects=.false
cfg~readTimeout=120; cfg~writeTimeout=30; cfg~maxBodyBytes=2000000
transport=.ApiHttpsTransport~new(cfg); client=.ApiClient~new(transport)
cred=.HFTokenCredential~new(tokenFile)
meter=.HFZeroGpuQuotaReader~new(client,cred)
before=meter~observe
call saveText claimDir||"/quota-before.json",.json~toJSON(before)
if \meter~includedOnly(before,20,0) then do
  say "REFUSED: included quota unavailable or not verified"
  transport~close
  exit 2
end
budget=.HFZeroGpuQuotaBudget~new(before["LIMIT_SECONDS"],before["AVAILABLE_SECONDS"],.false,"FRESH_ACCOUNT_METER")
target=.HFSpaceTarget~new(repo,"",.nil,.nil,.HFSpaceEndpoint~new("rexx_gpu_large","V1_DATA"), -
 .HFSpaceEndpoint~new("rexx_gpu_xlarge","V1_DATA"),"_job","request")
adapter=.HFSpaceApiAdapter~new(client,cred,target)
if adapter~resolveBaseUrl=="" then raise syntax 88.900 array("Space discovery failed")
worker=.HFGpuSpaceWorker~new(.HFSpaceJobRunner~new(adapter,budget))
ins=.directory~new
ins["A"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
ins["B"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
task=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,.directory~new,"ANY_GPU")
/* The private claim directory gives this run a stable identity; independently
   qualified coordinator assigns the journal directory and enforces exclusivity. */
id="HF-CANARY-"||.SHA256~hashString(claimDir,"SHA256")~left(24)
call saveText claimDir||"/task.json",.json~toJSON(.HFGpuMatrix~encode(task,id))
call saveText claimDir||"/dispatch-pending.txt",id
ev=worker~execute(task,id)
c=ev["RESULT"]["C"]
oracle=.array~of(19,22,43,50)
do i=1 to oracle~items
  if c~payload[i]<>oracle[i] then raise syntax 88.900 array("Oracle mismatch")
end
after=meter~observe
call saveText claimDir||"/quota-after.json",.json~toJSON(after)
obs=ev~copy; obs~remove("RESULT")
obs["C_DTYPE"]=c~dtype; obs["C_SHAPE"]=c~shape; obs["C_VALUES"]=c~payload
obs["ID"]=id; obs["STORAGE_FABRIC"]="NOT_BOUND"
obs["ACCOUNT_METER_STATUS"]=after["STATUS"]
obs["ACCOUNT_DELTA_SECONDS"]="UNKNOWN"
if after["STATUS"]=="OK" & before["PERIOD_END"]==after["PERIOD_END"] & before["PERIOD_END"]\=="UNKNOWN" then do
  if before["AVAILABLE_SECONDS"]>=after["AVAILABLE_SECONDS"] then obs["ACCOUNT_DELTA_SECONDS"]=before["AVAILABLE_SECONDS"]-after["AVAILABLE_SECONDS"]
end
raw=.json~toJSON(obs)
call saveText claimDir||"/observation.json",raw
s=.stream~new(claimDir||"/observation.json"); s~open("READ")
saved=s~charIn(1,s~chars); s~close
if saved\==raw then raise syntax 88.900 array("Local observation readback mismatch")
digest=.SHA256~hashString(saved,"SHA256")
call saveText claimDir||"/observation.sha256",digest
transport~close
say "C =" c~payload[1] c~payload[2] c~payload[3] c~payload[4]
say "CUDA" ev["DEVICE_NAME"] ev["GPU_SECONDS"] "seconds"
say "Observed account quota delta:" obs["ACCOUNT_DELTA_SECONDS"]
say "LOCAL VERIFIED OBSERVATION" digest "- Storage Fabric NOT_BOUND"
if after["STATUS"]\=="OK" | after["OVERQUOTA_USED_SECONDS"]\==0 then exit 3
exit 0
fail:
say "CANARY NOT QUALIFIED: reconcile claim and provider event; DO NOT RETRY"
exit 1
saveText: procedure
  use strict arg path,body
  s=.stream~new(path)
  if s~open("WRITE REPLACE")\=="READY:" then raise syntax 88.900 array("Cannot write claim journal")
  if s~charOut(body)<>0 then raise syntax 88.900 array("Cannot write journal")
  s~close
  return
::requires "HFGpuSpaceWorker.cls"
::requires "HFZeroGpuQuota.cls"
::requires "crypto.cls"

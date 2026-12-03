/* Native transport construction. Fixture never accesses the network. */
::class HFGpuRuntime public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-03"
::method init
  expose config meter transport credential client
  use strict arg config
  meter=.nil; transport=.nil
  if config~value("MODE")=="FIXTURE" then return
  cfg=.ApiHttpTransportConfig~new
  cfg~bridgeDirectory=config~value("BRIDGE_DIRECTORY"); cfg~caFile=config~value("CA_FILE")
  cfg~verifyPeer=.true; cfg~followRedirects=.false
  cfg~readTimeout=120; cfg~writeTimeout=30; cfg~maxBodyBytes=8000000
  transport=.ApiHttpsTransport~new(cfg)
  client=.ApiClient~new(transport)
  credential=.HFTokenCredential~new(config~value("TOKEN_FILE"))
  meter=.HFZeroGpuQuotaReader~new(client,credential)
::method observe
  expose meter transport config
  if meter\==.nil then do
    q=meter~observe
    return q
  end
  m=.HFZeroGpuQuotaReader~new("fixture","fixture")
  q=m~parse('{"base":2400,"current":2400,"overquotaUsed":0,"resetsAt":"2026-12-04T00:00:00Z"}')
  select
    when config~value("FIXTURE_BEHAVIOUR")=="quota-empty" then q=m~parse('{"base":2400,"current":0,"overquotaUsed":0,"resetsAt":"2026-12-04T00:00:00Z"}')
    when config~value("FIXTURE_BEHAVIOUR")=="quota-paid" then q=m~parse('{"base":2400,"current":2400,"overquotaUsed":3,"resetsAt":"2026-12-04T00:00:00Z"}')
    when config~value("FIXTURE_BEHAVIOUR")=="quota-unknown" then q=m~unknown("FIXTURE_QUOTA_UNAVAILABLE")
    otherwise nop
  end
  q["SOURCE"]="FIXTURE"; return q
::method included
  expose meter
  use strict arg q,task
  m=meter
  if m==.nil then m=.HFZeroGpuQuotaReader~new("fixture","fixture")
  return m~includedOnly(q,task~maxGpuSeconds,task~minVramBytes)
::method close
  expose transport
  if transport\==.nil then transport~close
::method adapter
  expose config client credential
  use strict arg jobDir
  repo=config~value("REPO")
  if config~value("MODE")=="FIXTURE" then repo="fixture/rexx-gpu"
  target=.HFSpaceTarget~new(repo,"",.nil,.nil,.HFSpaceEndpoint~new("rexx_gpu_large","V1_DATA"), -
    .HFSpaceEndpoint~new("rexx_gpu_xlarge","V1_DATA"),"_job","request")
  if config~value("MODE")=="FIXTURE" then return .HFGpuFixtureAdapter~new(target,jobDir,config~value("FIXTURE_BEHAVIOUR"))
  return .HFGpuJournaledAdapter~new(client,credential,target,jobDir)

::class HFGpuJournaledAdapter public subclass HFSpaceApiAdapter
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-03"
::method init
  expose jobDir
  use strict arg client,credential,target,jobDir
  self~init:super(client,credential,target)
::method submit
  expose jobDir
  use strict arg endpoint,payload
  if .GpuKitFiles~exists(jobDir||"/cancel.request") then return .array~of(.false,"PRE_EFFECT_CANCEL","")
  /* Mark before any possible POST. Ambiguous transport failure keeps lock. */
  if .GpuKitFiles~exists(jobDir||"/dispatch.started") then return .array~of(.false,"DISPATCH_ALREADY_MARKED","")
  .GpuKitFiles~writeLines(jobDir||"/dispatch.started",.array~of(endpoint~name))
  sub=self~submit:super(endpoint,payload)
  if sub[1] then .GpuKitFiles~writeLines(jobDir||"/event.id",.array~of(sub[3]))
  else self~recordFailure("SUBMIT",sub[2])
  return sub
::method poll
  expose jobDir
  use strict arg endpoint,eventId
  res=self~poll:super(endpoint,eventId)
  if res[1] then do
    .GpuKitFiles~writeText(jobDir||"/remote-response.json",res[3])
    .GpuKitFiles~writeLines(jobDir||"/remote.terminal",.array~of(eventId))
  end
  else self~recordFailure("POLL",res[2])
  return res
::method recordFailure
  expose jobDir
  use strict arg phase,code
  .HFGpuTransportEvidence~record(jobDir,phase,code)

::class HFGpuFixtureAdapter
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-03"
::attribute target get
::method init
  expose target jobDir behaviour
  use strict arg target,jobDir,behaviour
::method submit
  expose jobDir request behaviour
  use strict arg endpoint,payload
  if behaviour=="hold" then call SysSleep 3
  if .GpuKitFiles~exists(jobDir||"/cancel.request") then return .array~of(.false,"PRE_EFFECT_CANCEL","")
  request=payload["request"]
  .GpuKitFiles~writeLines(jobDir||"/dispatch.started",.array~of(endpoint~name))
  .GpuKitFiles~writeLines(jobDir||"/event.id",.array~of("fixture-event"))
  return .array~of(.true,"OK","fixture-event")
::method poll
  expose jobDir request behaviour
  use strict arg endpoint,eventId
  if behaviour=="lost" then do
    .HFGpuTransportEvidence~record(jobDir,"POLL","TIMEOUT")
    return .array~of(.false,"TIMEOUT","")
  end
  if behaviour=="poll-hold" then call SysSleep 8
  if behaviour=="remote-failed" then do
    raw='[{"status":"FAILED","code":"FIXTURE_REMOTE_FAILURE","cleanup":"DONE"}]'
    .GpuKitFiles~writeText(jobDir||"/remote-response.json",raw)
    .GpuKitFiles~writeLines(jobDir||"/remote.terminal",.array~of(eventId))
    return .array~of(.true,"OK",raw)
  end
  task=.HFGpuMatrix~decode(request)
  a=task~inputs["A"]; b=task~inputs["B"]
  numeric digits 30
  vals=.array~new
  do i=1 to a~shape[1]
    do j=1 to b~shape[2]
      v=0
      do k=1 to a~shape[2]
        v=v+a~payload[(i-1)*a~shape[2]+k]*b~payload[(k-1)*b~shape[2]+j]
      end
      vals~append(v)
    end
  end
  d=.directory~new
  d["schema"]="rexx-gpu.matrix-result/2"; d["id"]=request["id"]
  d["operation_id"]="REXX_GPU_MATRIX_MATMUL_V2"
  d["status"]="COMPLETED"; d["cleanup"]="DONE"
  d["device_kind"]="GPU"; d["device_type"]="cuda"
  d["device_name"]="NVIDIA FIXTURE (NOT HARDWARE)"; d["vram_bytes"]=100000000000
  d["gpu_seconds"]=0.0002; d["meter_source"]="TORCH_CUDA_EVENT"
  d["dtype"]="FLOAT32"; d["actual_precision"]="EXACT"
  d["shape"]=.array~of(a~shape[1],b~shape[2]); d["values"]=vals
  d["bytes_hex"]=.JsonString~new(.GpuFloat32~encodeAll(vals)~c2x)
  if behaviour=="bad-bytes" then d["bytes_hex"]=.JsonString~new("00"~copies(vals~items*4))
  raw=.json~toJSON(.array~of(d))
  .GpuKitFiles~writeText(jobDir||"/remote-response.json",raw)
  .GpuKitFiles~writeLines(jobDir||"/remote.terminal",.array~of(eventId))
  return .array~of(.true,"OK",raw)
::class HFGpuTransportEvidence
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-03"
::method record class
  use strict arg jobDir,phase,code
  if wordpos(phase,"SUBMIT POLL")==0 then return
  /* Never persist arbitrary vendor text, credentials or payloads. */
  parse var code token ":" tail
  allowed="SPACE_DISCOVERY_FAILED V1_API_INFO_FAILED V1_ENDPOINT_INFO_MISSING V1_PARAMETER_MISSING SUBMIT_FAILED V1_API_INFO_INVALID EVENT_ID_MISSING SUBMIT_RESPONSE_INVALID POLL_FAILED REMOTE_ERROR COMPLETE_EVENT_MISSING SSE_INVALID TIMEOUT"
  if wordpos(token,allowed)==0 then token="UNCLASSIFIED_TRANSPORT_FAILURE"
  .GpuKitFiles~writeLinesAtomic(jobDir||"/transport.failure",.array~of(phase token))
::requires "HFZeroGpuQuota.cls"
::requires "HFGpuSpaceWorker.cls"
::requires "GpuProviderKit.cls"

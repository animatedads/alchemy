/* Native HF Hub quota read. Architecture: Tom Dyer. Implementation: ChatGPT.
   The credential and network route are supplied by the estate composition root.
   No login, hardware mutation, purchases, subprocess or Python dependency. */
::class HFZeroGpuQuotaReader public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-03"
::constant quotaUrl "https://huggingface.co/api/spaces/zero-gpu/quota"
::method init
  expose client credential route sequence
  use strict arg client, credential, route=(.ApiRouteRequirement~new("","","PUBLIC","DIRECT"))
  if client==.nil | credential==.nil then raise syntax 88.900 array("Authenticated HF quota reader requires client and credential")
  sequence=0
::method observe
  expose client credential route sequence
  use strict arg
  sequence+=1
  h=.directory~new
  h["accept"]="application/json"
  signal on syntax name unavailable
  /* Credential object is the exact same one used by HFSpaceApiAdapter. */
  h["authorization"]=credential~authorizationHeader
  req=.ApiRequest~new("HF-ZEROGPU-QUOTA-"||sequence,"GET",self~quotaUrl,h,"","CONTROL",50,100000,1000000,"",.nil,route)
  reply=client~execute(req)
  if \reply~ok then return self~unknown("HTTP_"||reply~status)
  if reply~finalUrl\==self~quotaUrl | reply~redirectCount<>0 then return self~unknown("ROUTE_UNVERIFIED")
  if length(reply~body)>16384 then return self~unknown("OVERSIZE")
  obs=self~parse(reply~body)
  return obs
unavailable:
  return self~unknown("UNAVAILABLE")
::method unknown
  use strict arg code
  q=.directory~new
  q["SOURCE"]="HF_ZERO_GPU_QUOTA_API"
  q["OBSERVED_AT"]=date("S") || "T" || time("L") || " LOCAL"
  q["STATUS"]=code
  do key over "PERIOD_START PERIOD_END LIMIT_SECONDS AVAILABLE_SECONDS RESERVED_SECONDS CONSUMED_SECONDS CHARGED_SECONDS OVERQUOTA_USED_SECONDS"~makeArray(" ")
    q[key]="UNKNOWN"
  end
  return q
::method parse
  use strict arg body
  numeric digits 30
  signal on syntax name invalid
  doc=.json~fromJSON(body)
  if \doc~isA(.directory) then signal invalid
  q=self~unknown("OK")
  do key over .array~of("base","current")
    if \doc~hasIndex(key) then signal invalid
    v=doc[key]
    /* JSON numeric strings are not accepted: JsonString class identifies quoted values. */
    if \v~isA(.string) then signal invalid
    if v~isA(.JsonString) then signal invalid
    if \datatype(v,"N") then signal invalid
    if v<0 then signal invalid
  end
  if doc["current"]>doc["base"] then signal invalid
  q["LIMIT_SECONDS"]=doc["base"]
  q["AVAILABLE_SECONDS"]=doc["current"]
  q["CONSUMED_SECONDS"]=doc["base"]-doc["current"]
  reset=doc["resetsAt"]
  if reset\==.nil then do
    if \reset~isA(.string) then signal invalid
    if length(reset)<20 | length(reset)>40 then signal invalid
    if substr(reset,5,1)\="-" | substr(reset,8,1)\="-" | substr(reset,11,1)\="T" then signal invalid
    /* HF returns an ISO 8601 timestamp. Preserve the authority's representation. */
    q["PERIOD_END"]=reset
  end
  paid=doc["overquotaUsed"]
  if paid\==.nil then do
    if \paid~isA(.string) then signal invalid
    if paid~isA(.JsonString) then signal invalid
    if \datatype(paid,"N") then signal invalid
    if paid<0 then signal invalid
    q["OVERQUOTA_USED_SECONDS"]=paid
  end
  return q
invalid:
  return self~unknown("INVALID_RESPONSE")
::method includedCost
  use strict arg maxSeconds,minVramBytes
  numeric digits 30
  if \datatype(maxSeconds,"W") | maxSeconds<1 then raise syntax 88.900 array("Positive whole GPU budget required")
  if \datatype(minVramBytes,"W") | minVramBytes<0 then raise syntax 88.900 array("Nonnegative whole VRAM required")
  if minVramBytes>98304*1048576 then raise syntax 88.900 array("ZeroGPU VRAM limit exceeded")
  if minVramBytes>49152*1048576 then return maxSeconds*2
  return maxSeconds
::method includedOnly
  /* An observation does NOT reserve entitlement; invoke inside exclusive
     authority/lease admission. Unknown, exhausted or already paid fails closed. */
  use strict arg q,maxSeconds,minVramBytes
  if q["STATUS"]\=="OK" then return .false
  if q["OVERQUOTA_USED_SECONDS"]=="UNKNOWN" then return .false
  if q["OVERQUOTA_USED_SECONDS"]<>0 then return .false
  return q["AVAILABLE_SECONDS"]>=self~includedCost(maxSeconds,minVramBytes)
::requires "ApiClient.cls"
::requires "json.cls"

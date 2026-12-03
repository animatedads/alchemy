count=0
reader=.HFZeroGpuQuotaReader~new(.FakeQuotaClient~new,.FakeCredential~new)
q=reader~observe
call check q["STATUS"]=="OK","read official Hub response"
call check q["LIMIT_SECONDS"]==2400,"included base"
call check q["AVAILABLE_SECONDS"]==1810,"actual current"
call check q["CONSUMED_SECONDS"]==590,"consumed within window"
call check q["PERIOD_END"]=="2026-12-04T18:00:00Z","authority reset"
call check q["RESERVED_SECONDS"]=="UNKNOWN","does not invent reservation"
call check q["CHARGED_SECONDS"]=="UNKNOWN","does not fabricate per-job charge"
call check q["OVERQUOTA_USED_SECONDS"]==0,"actual cumulative paid use"
call check reader~includedCost(10,0)==10,"large tier cost"
call check reader~includedCost(10,50000000000)==10,"large correct GiB boundary"
call check reader~includedCost(10,60000000000)==20,"xlarge double cost"
call check reader~includedOnly(q,1810,0),"exact quota admission advisory"
call check \reader~includedOnly(q,1811,0),"insufficient quota fails closed"
call check \reader~includedOnly(q,1000,60000000000),"double quota considered"
q2=reader~parse('{"base":2400,"current":2400,"resetsAt":null,"overquotaUsed":null}')
call check q2["STATUS"]=="OK","fresh window"
call check q2["PERIOD_END"]=="UNKNOWN","no invented midnight reset"
call check \reader~includedOnly(q2,1,0),"unknown paid usage fails closed"
q2=reader~parse('{"base":2400,"current":0,"overquotaUsed":10}')
call check q2["OVERQUOTA_USED_SECONDS"]==10,"paid usage observed"
call check \reader~includedOnly(q2,1,0),"no credit spillover"
do bad over .array~of('{}','[]','no json','{"base":2400,"current":-1}', -
  '{"base":2400,"current":2401}','{"base":"2400","current":1800}', -
  '{"base":2400,"current":"1800"}','{"base":true,"current":0}', -
  '{"base":2400,"current":0,"overquotaUsed":-1}', -
  '{"base":2400,"current":0,"resetsAt":"tomorrow"}')
  q2=reader~parse(bad)
  call check q2["STATUS"]=="INVALID_RESPONSE","reject malformed quota"
end
do mode over "AUTH REDIRECT ERROR OVERSIZE"~makeArray(" ")
  q2=.HFZeroGpuQuotaReader~new(.FakeQuotaClient~new(mode),.FakeCredential~new)~observe
  call check q2["AVAILABLE_SECONDS"]=="UNKNOWN","unknown on" mode
  call check \reader~includedOnly(q2,1,0),"no dispatch on" mode
end
say "PASS" count "native quota assertions. Fixture only; no account read."
exit 0
check: procedure expose count
  use strict arg ok,label
  if \ok then do
    say "FAIL" label
    exit 1
  end
  count+=1
  say "PASS:" label
  return
::class FakeCredential
::method authorizationHeader
  return "Bearer fixture"
::class FakeQuotaClient
::method init
  expose mode
  use arg mode="OK"
::method execute
  expose mode
  use strict arg req
  if req~method\=="GET" | req~url\=="https://huggingface.co/api/spaces/zero-gpu/quota" | req~headers["authorization"]\=="Bearer fixture" then raise syntax 88.900 array("Unexpected request")
  if mode=="ERROR" then raise syntax 88.900 array("Network")
  body='{"base":2400,"current":1810,"resetsAt":"2026-12-04T18:00:00Z","overquotaUsed":0}'
  code=200; url=req~url; redirects=0
  if mode=="AUTH" then code=401
  if mode=="REDIRECT" then do
    url="https://elsewhere.invalid/"
    redirects=1
  end
  if mode=="OVERSIZE" then body=copies("X",17000)
  return .ApiResponse~new(req~id,code,.directory~new,body,1,"",0,"","",url,"1.1",redirects)
::requires "HFZeroGpuQuota.cls"

/* All examples are synthetic; no real network, auth, tariff or payload. */
catalogue=.CmProviderCatalogue~new("providers.psv")
adapters=.CmAdapterCatalogue~new("adapters.psv",catalogue)
compiler=.CmProviderIntentCompiler~new(adapters)
call check "D01", adapters~size=14 & adapters~recipe("openai-transcribe")[3]=="TRANSCRIBE" & adapters~recipe("absent")==.nil
ref=.CmProviderDataRef~new("FILE:fixture:1","sha256:"||copies("a",64))
j=.directory~new; j~INPUT=ref; j~JOB_ID="fixture-001"; j~LANGUAGE="en-GB"; j~OPERATION="TRANSCRIBE"; j~OUTPUT_CAP=200
d=deployment("openai-transcribe")
r=compiler~submit(d,j)
call check "D02", r~ENCODING=="MULTIPART" & r~PATH_TEMPLATE=="/v1/audio/transcriptions" & r~BODY["file"]~dataRef==ref & r~BODY["model"]==d~MODEL & r~BODY["language"]=="en"
d=deployment("mistral-transcribe"); r=compiler~submit(d,j)
call check "D03", r~SERVICE=="mistral" & r~ENCODING=="MULTIPART"
d=deployment("openai-opinion")
call check "D04", compiler~submit(d,j)==.nil
d=deployment("openai-transcribe"); j~INPUT="/tmp/audio.wav"; d~API_KEY="not-real"
call check "D05a", compiler~submit(d,j)==.nil
j~INPUT=ref; r=compiler~submit(d,j)
call check "D05b", r~API_KEY==.nil & r~BODY["file"]~kind=="ARTIFACT" & r~BODY["file"]~value==ref
d=deployment("azure-speech-batch"); r=compiler~submit(d,j)
call check "D06", r~LIFECYCLE=="ASYNC" & r~PATH_TEMPLATE~pos("2025-10-15")>0 & r~BODY["contentUrls"][1]~dataRef==ref & r~BODY["properties"]["destinationContainerUrl"]~value=="output-ref" & r~BODY["locale"]=="en-GB"
j~OPERATION="DOCUMENT_EXTRACT"; d=deployment("azure-document"); r=compiler~submit(d,j)
call check "D07", r~PATH_PARAMS["model"]==d~MODEL & r~ENCODING=="BINARY" & r~BODY["document"]~value==ref
j~OPERATION="TRANSCRIBE"; d=deployment("aws-transcribe"); r=compiler~submit(d,j)
call check "D08", r~SIGNING_SERVICE=="transcribe" & r~AWS_TARGET=="Transcribe.StartTranscriptionJob" & r~BODY["Media"]["MediaFileUri"]~dataRef==ref & r~BODY["OutputBucketName"]~kind=="OUTPUT_BUCKET"
d=deployment("google-stt"); r=compiler~submit(d,j)
call check "D09", r~PATH_PARAMS["project"]=="project" & r~PATH_PARAMS["location"]=="location" & r~PATH_PARAMS["recognizer"]=="recognizer" & r~BODY["content"]~kind=="AUDIO_BASE64" & r~BODY["config"]["languageCodes"][1]=="en-GB"
d=deployment("deepgram-transcribe"); d~REGIONAL_OPTOUT=0
call check "D10a", compiler~submit(d,j)==.nil
d~REGIONAL_OPTOUT=1; r=compiler~submit(d,j)
call check "D10b", r~QUERY["mip_opt_out"]=="true" & r~BODY["audio"]~value==ref
d=deployment("assemblyai-batch"); r=compiler~submit(d,j)
call check "D11", r~CONTINUATION=="PRIVATE_JOB_ID" & r~BODY["audio_url"]~kind=="PRIVATE_UPLOAD" & r~BODY["audio_url"]~dataRef==ref
j~OPERATION="REASON"; d=deployment("openai-opinion"); r=compiler~submit(d,j)
d=deployment("azure-opinion"); a=compiler~submit(d,j)
call check "D12", r~BODY["max_output_tokens"]==200 & r~BODY["store"]==.false & a~PATH_TEMPLATE=="/openai/v1/responses" & a~BODY["model"]==d~MODEL
d=deployment("anthropic-opinion"); r=compiler~submit(d,j)
call check "D13", r~API_VERSION=="2023-06-01" & r~BODY["max_tokens"]==200 & r~BODY["messages"][1]["role"]=="user" & r~BODY["messages"][1]["content"]~value==ref
d=deployment("aws-bedrock-opinion"); r=compiler~submit(d,j)
call check "D14", r~SIGNING_SERVICE=="bedrock" & r~PATH_PARAMS["model"]==d~MODEL & r~BODY["inferenceConfig"]["maxTokens"]==200 & r~BODY["messages"][1]["content"][1]["text"]~value==ref
j~OPERATION="TRANSLATE"; d=deployment("deepl-text"); r=compiler~submit(d,j)
call check "D15", r~BODY["text"][1]~value==ref & r~BODY["target_lang"]=="EN-GB"
j~OPERATION="TRANSCRIBE"; d=deployment("aws-transcribe"); d~OUTPUT_BINDING=.nil
call check "D16a", compiler~submit(d,j)==.nil
d=deployment("openai-transcribe"); d~MODEL=""
call check "D16b", compiler~submit(d,j)==.nil
d=deployment("openai-transcribe"); j~LANGUAGE=""
call check "D16c", compiler~submit(d,j)==.nil
j~LANGUAGE="en-GB"; d=deployment("google-stt"); d~PROJECT="foo/../../outside"
call check "D17", compiler~submit(d,j)==.nil
d=deployment("openai-transcribe"); d~SERVICE="anthropic"
call check "D18", compiler~submit(d,j)==.nil

/* Exact existing StorageZoneBook, not a parallel country table. */
book=.StorageZoneBook~new
auth=.FixtureAuthority~new(book)
gate=.CmProviderZoneGate~new(auth)
p1=.StorageZonePolicy~new(ref~objectId,ref~digest,.StorageZoneCountries~euUk,"fixture-p1")
book~putPolicy(p1)
ref2=.CmProviderDataRef~new("FILE:fixture:2","sha256:"||copies("b",64))
p2=.StorageZonePolicy~new(ref2~objectId,ref2~digest,"GB IE","fixture-p2")
book~putPolicy(p2)
route=.array~of("NODE:worker","WORKSPACE:stage","ROUTE:tls","PROVIDER:service")
future=.DateTime~new~ticks+3600
do ep over route
  book~putEndpoint(.StorageZoneEndpoint~new(ep,"GB","fixture-attestation",future))
end
inputs=.array~of(ref,ref2)
call check "D19", gate~check(inputs,route,route)=="OK" & .StorageZonePolicy~derive("derived","sha256:"||copies("c",64),.array~of(p1,p2),"fixture")~countries=="IE GB"
book~putEndpoint(.StorageZoneEndpoint~new("PROVIDER:service","CH","fixture",future))
call check "D20", gate~check(inputs,route,route)=="ZONE_FORBIDDEN"
book~putEndpoint(.StorageZoneEndpoint~new("PROVIDER:service","DE","fixture",future))
call check "D21", gate~check(inputs,route,route)=="ZONE_FORBIDDEN" & gate~check(.array~of(ref),route,route)=="OK"
book~putEndpoint(.StorageZoneEndpoint~new("PROVIDER:service","GB","fixture",1))
call check "D22", gate~check(inputs,route,route)=="ZONE_ENDPOINT_EXPIRED"
book~putEndpoint(.StorageZoneEndpoint~new("PROVIDER:service","GB","fixture",future))
book~suspend
call check "D23", gate~check(inputs,route,route)=="ZONE_AUTHORITY_SUSPENDED"
book~resume
badref=.CmProviderDataRef~new(ref~objectId,"sha256:"||copies("f",64))
call check "D24", gate~check(.array~of(badref),route,route)=="ZONE_POLICY_MISSING"
short=.array~of("NODE:worker","PROVIDER:service","ROUTE:tls")
call check "D25", gate~check(inputs,short,short)=="ZONE_ROUTE_INCOMPLETE"
book~removeEndpoint("ROUTE:tls")
call check "D26", gate~check(inputs,route,route)=="ZONE_ENDPOINT_UNKNOWN"
book~putEndpoint(.StorageZoneEndpoint~new("ROUTE:tls","GB","fixture",future))
other=route~copy; other[4]="PROVIDER:other"
call check "D27", gate~check(inputs,route,other)=="ZONE_ROUTE_MISMATCH"
expected=.directory~new
do phase over .array~of("SUBMIT","POLL","COLLECT","CANCEL","VERIFY","RECONCILE")
  expected[phase]=route
end
s=.CmProviderJobState~new("job-sync","SYNC",inputs,expected,gate,auth)
t=s~begin("SUBMIT",route)
call check "D28", t==1 & s~begin("SUBMIT",route)=="PHASE_IN_FLIGHT" & s~finish(t,"READY")=="READY" & s~begin("SUBMIT",route)=="PHASE_FORBIDDEN"
a=.CmProviderJobState~new("job-async","ASYNC",inputs,expected,gate,auth)
t=a~begin("SUBMIT",route); state=a~finish(t,"PENDING")
t=a~begin("POLL",route)
call check "D29", state=="PENDING" & t==2 & a~finish(t,"PENDING")=="PENDING" & a~begin("SUBMIT",route)=="PHASE_FORBIDDEN"
a2=.CmProviderJobState~new("job-unknown","ASYNC",inputs,expected,gate,auth)
t=a2~begin("SUBMIT",route)
call check "D30", a2~finish(t,"AMBIGUOUS")=="UNKNOWN_BILLING" & a2~status~BILLING=="UNKNOWN" & a2~begin("SUBMIT",route)=="PHASE_FORBIDDEN"
t=a~begin("CANCEL",route)
call check "D31", a~finish(t,"CANCELLED")=="CANCELLED" & a~status~BILLING=="RESERVED"
call check "D32a", s~begin("VERIFY",route)=="PHASE_FORBIDDEN" & s~status~ACCEPTED==.false
output=.CmProviderDataRef~new("FILE:output:1","sha256:"||copies("c",64))
book~putPolicy(.StorageZonePolicy~derive(output~objectId,output~digest,.array~of(p1,p2),"fixture-output"))
t=s~begin("COLLECT",route)
call check "D32b", s~finish(t,"STAGED",output)=="COLLECTED" & s~status~ACCEPTED==.false
auth~allowed=.false
call check "D33", s~begin("VERIFY",route)=="AUTHORITY_DENIED" & s~status~STATE=="COLLECTED"
auth~allowed=.true
call check "D34", a~status~items==6 & a~status~PROVIDER_JOB_ID==.nil & a~status~LOCATION==.nil
t=s~begin("VERIFY",route)
call check "D35a", s~finish(t,"VERIFIED")=="VERIFIED" & s~status~ACCEPTED==.true & s~status~FACT_SLOT==.false & s~status~BILLING=="RESERVED"
t=s~begin("RECONCILE",route)
call check "D35b", s~finish(t,"RECONCILED")=="VERIFIED" & s~status~BILLING=="RECONCILED"
call check "D36a", s~finish(t,"RECONCILED")=="ATTEMPT_MISMATCH" & s~begin("RECONCILE",route)=="PHASE_FORBIDDEN" & s~begin("PURGE",route)=="PHASE_FORBIDDEN"
x=.CmProviderJobState~new("job-drift","SYNC",inputs,expected,gate,auth)
book~putEndpoint(.StorageZoneEndpoint~new("PROVIDER:service","US","fixture",future))
call check "D36b", x~begin("SUBMIT",route)=="ZONE_FORBIDDEN" & x~status~STATE=="NEW"
book~putEndpoint(.StorageZoneEndpoint~new("PROVIDER:service","GB","fixture",future))
unregistered=.CmProviderDataRef~new("FILE:output:2","sha256:"||copies("d",64))
call check "D37", gate~checkResult(inputs,unregistered,route,route)=="RESULT_POLICY_MISSING" & gate~checkResult(inputs,output,route,route)=="OK"
book~putPolicy(.StorageZonePolicy~new(unregistered~objectId,unregistered~digest,"GB IE DE","fixture-wide"))
call check "D38", gate~checkResult(inputs,unregistered,route,route)=="RESULT_POLICY_WIDENED"
x=.CmProviderJobState~new("job-output-fence","SYNC",inputs,expected,gate,auth)
t=x~begin("SUBMIT",route); state=x~finish(t,"READY")
t=x~begin("COLLECT",route); state=x~finish(t,"STAGED",output)
t=x~begin("VERIFY",route)
book~putPolicy(.StorageZonePolicy~new(output~objectId,"sha256:"||copies("e",64),"GB IE","fixture-replaced"))
call check "D39", x~finish(t,"VERIFIED")=="RESULT_POLICY_MISSING" & x~status~ACCEPTED==.false
book~putPolicy(.StorageZonePolicy~new(output~objectId,output~digest,"GB IE","fixture-output"))
auth~allowed=.false
call check "D40", x~finish(t,"VERIFIED")=="AUTHORITY_DENIED" & x~status~ACCEPTED==.false
auth~allowed=.true
j~OPERATION="TTS"; d=deployment("openai-tts"); r=compiler~submit(d,j)
call check "D41", r~RESULT_MAPPING=="AUDIO_BYTES" & r~BODY["input"]~dataRef==ref & r~BODY["voice"]=="fixture-voice"
j~OPERATION="TRANSCRIBE"; d=deployment("azure-speech-batch"); r=compiler~submit(d,j)
d~AUTH_KIND="BEARER"
call check "D42", r~BODY["contentUrls"][1]~dataRef==ref & compiler~submit(d,j)==.nil
cont=.CmProviderContinuationCompiler~new(adapters)
d=deployment("azure-speech-batch"); r=cont~poll(d,j,"private-ref-1")
call check "D43a", r~METHOD=="GET" & r~PATH_PARAMS["private_location"]~kind=="PRIVATE_LOCATION" & cont~poll(d,j,"https://foreign.example/job")==.nil
j~OPERATION="DOCUMENT_EXTRACT"; d=deployment("azure-document"); r=cont~poll(d,j,"private-ref-2")
call check "D43b", r~RESULT_MAPPING=="AZURE_DOCUMENT_JOB" & r~PATH_PARAMS["private_location"]~value=="private-ref-2"
j~OPERATION="TRANSCRIBE"; d=deployment("aws-transcribe"); r=cont~poll(d,j,"not-used")
call check "D44", r~AWS_TARGET=="Transcribe.GetTranscriptionJob" & r~BODY["TranscriptionJobName"]==j~JOB_ID & r~AUTH_KIND=="SIGV4"
d=deployment("assemblyai-batch"); r=cont~poll(d,j,"private-ref-3")
call check "D45", r~PATH_TEMPLATE=="/v2/transcript/{private_job_id}" & r~PATH_PARAMS["private_job_id"]~value=="private-ref-3"
call check "D46", cont~cancel(d,j,"private-ref-3")==.nil & cont~poll(deployment("openai-transcribe"),j,"private-ref-3")==.nil
msg=.table~of(.array~of("status","Running"),.array~of("self","https://untrusted.example"))
call check "D47a", .CmProviderStatusMapper~poll("AZURE_SPEECH_JOB",msg)=="PENDING"
msg["status"]="Succeeded"
call check "D47b", .CmProviderStatusMapper~poll("AZURE_SPEECH_JOB",msg)=="READY"
msg["status"]="failed"
call check "D47c", .CmProviderStatusMapper~poll("AZURE_DOCUMENT_JOB",msg)=="FAILED"
msg=.table~of(.array~of("TranscriptionJob",.table~of(.array~of("TranscriptionJobStatus","COMPLETED"))))
call check "D48a", .CmProviderStatusMapper~poll("AWS_TRANSCRIBE_JOB",msg)=="READY"
msg=.table~of(.array~of("status","processing"))
call check "D48b", .CmProviderStatusMapper~poll("ASSEMBLY_JOB",msg)=="PENDING"
call check "D49", .CmProviderStatusMapper~poll("AWS_TRANSCRIBE_JOB",msg)=="AMBIGUOUS" & .CmProviderStatusMapper~poll("ASSEMBLY_JOB",.table~new)=="AMBIGUOUS"
j~OPERATION="TRANSCRIBE"; d=deployment("openai-transcribe"); r=compiler~submit(d,j)
call check "D50a", r~BODY["language"]=="en" & r~BODY["language"]\==j~LANGUAGE
d~LANGUAGE_MAP=.table~new
call check "D50b", compiler~submit(d,j)==.nil
d=deployment("openai-transcribe"); r=compiler~submit(d,j)
call check "D51a", gate~checkIntent(inputs,r,route,route)=="OK"
d~ENDPOINT_ID="PROVIDER:other"; r=compiler~submit(d,j)
call check "D51b", gate~checkIntent(inputs,r,route,route)=="INTENT_ENDPOINT_MISMATCH"
say "PASS 64 dispatch assertions"
exit 0
deployment:
  use arg recipe
  p=adapters~recipe(recipe)
  d=.directory~new
  d~ADAPTER=recipe; d~SERVICE=p[2]; d~AUTH_KIND=p[5]; d~ENDPOINT_ID="PROVIDER:service"
  d~MODEL="synthetic-model"; d~API_VERSION="2023-06-01"; d~INPUT_BINDING="input-ref"; d~OUTPUT_BINDING="output-ref"; d~UPLOAD_BINDING="upload-ref"
  d~PROJECT="project"; d~LOCATION="location"; d~RECOGNIZER="recognizer"; d~VOICE="fixture-voice"
  lang="en-GB"
  select
    when recipe=="openai-transcribe" | recipe=="mistral-transcribe" then lang="en"
    when recipe=="assemblyai-batch" then lang="en_uk"
    when recipe=="deepl-text" then lang="EN-GB"
    otherwise nop
  end
  d~LANGUAGE_MAP=.table~of(.array~of("en-GB",lang))
  return d
check:
  use arg id, predicate
  if \predicate then do
    say "FAIL" id
    exit 1
  end
  say "PASS" id
  return
::class FixtureAuthority
::attribute allowed
::attribute zoneBook get
::method init
  expose zoneBook allowed
  use strict arg zoneBook
  allowed=.true
::method admitPhase
  expose allowed
  use strict arg job,phase,route
  return allowed
::requires "CornermanProviderRouting.cls"
::requires "CornermanProviderExecution.cls"

/* Architecture: Tom Dyer. Implementation: ChatGPT. Offline intent compiler.
 * All input directories are server projections. Never expose this class as MCP.
 * References, not bytes or bearer-like URLs, cross this boundary.
 */
::class CmProviderDataRef public
::attribute objectId get
::attribute digest get
::method init
  expose objectId digest
  use strict arg id,d
  if \id~isA(.String) | \d~isA(.String) then raise syntax 88.900 array("DATA_REF_REQUIRED")
  if id~length<1 | id~length>200 | id~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.:-")<>0 then raise syntax 88.900 array("DATA_ID_INVALID")
  d=d~lower
  if d~length<>71 | d~left(7)\=="sha256:" | d~substr(8)~verify("0123456789abcdef")<>0 then raise syntax 88.900 array("DATA_DIGEST_INVALID")
  objectId=id; digest=d

::class CmProviderBinding public
/* Transport-private materialisation instruction. Not an HTTP JSON value. */
::attribute kind get
::attribute value get
::attribute dataRef get
::method init
  expose kind value dataRef
  use strict arg kind,value,dataRef=.nil
  if words(kind)<>1 | wordpos(kind,"ARTIFACT AUDIO_BASE64 TEXT APPROVED_URL OUTPUT_BUCKET PRIVATE_UPLOAD PRIVATE_LOCATION PRIVATE_JOB_ID")=0 then raise syntax 88.900 array("BINDING_KIND")
  if wordpos(kind,"ARTIFACT AUDIO_BASE64 TEXT")>0 then do
    if \value~isA(.CmProviderDataRef) then raise syntax 88.900 array("ARTIFACT_REQUIRED")
    dataRef=value
  end
  else do
    if \value~isA(.String) then raise syntax 88.900 array("BINDING_ID_REQUIRED")
    if value~length<1 | value~length>200 | value~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.:-")<>0 then raise syntax 88.900 array("BINDING_ID_REQUIRED")
  end

::class CmAdapterCatalogue public
::method init
  expose recipes
  use strict arg path, discovery
  recipes=.table~new
  do line over .stream~new(path)~arrayIn
    if line~strip="" | line~left(1)="#" then iterate
    p=line~makeArray("|")
    if p~items<>10 then raise syntax 88.900 array("ADAPTER_ROW")
    if recipes~hasIndex(p[1]) | \discovery~supports(p[2],p[3]) then raise syntax 88.900 array("ADAPTER_ID_OR_OPERATION")
    if wordpos(p[4],"SYNC ASYNC")=0 | p[6]\=="POST" | p[7]~left(1)\=="/" then raise syntax 88.900 array("ADAPTER_ROUTE")
    if (p[4]=="SYNC" & p[10]\=="NONE") | (p[4]=="ASYNC" & p[10]=="NONE") then raise syntax 88.900 array("ADAPTER_LIFECYCLE")
    recipes[p[1]]=p
  end
::method size
  expose recipes
  return recipes~items
::method recipe
  expose recipes
  use strict arg id
  if \recipes~hasIndex(id) then return .nil
  return recipes[id]~copy

::class CmProviderIntentCompiler public
::method init
  expose catalogue
  use strict arg catalogue
::method submit
  expose catalogue
  use strict arg dep,job
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  p=catalogue~recipe(dep~ADAPTER)
  if p==.nil then return .nil
  if p[2]\==dep~SERVICE | p[3]\==job~OPERATION | p[5]\==dep~AUTH_KIND then return .nil
  if \self~token(dep~ENDPOINT_ID,200) | dep~ENDPOINT_ID~left(9)\=="PROVIDER:" then return .nil
  if \job~INPUT~isA(.CmProviderDataRef) then return .nil
  if \self~token(dep~MODEL,200) then return .nil
  out=.directory~new
  out~ADAPTER=p[1]; out~SERVICE=p[2]; out~OPERATION=p[3]; out~LIFECYCLE=p[4]
  out~AUTH_KIND=p[5]; out~METHOD=p[6]; out~PATH_TEMPLATE=p[7]; out~ENCODING=p[8]
  out~RESULT_MAPPING=p[9]; out~CONTINUATION=p[10]; out~ENDPOINT_ID=dep~ENDPOINT_ID
  out~BODY=.table~new; out~QUERY=.table~new; out~PATH_PARAMS=.table~new
  b=out~BODY; q=out~QUERY; v=out~PATH_PARAMS; input=job~INPUT
  if job~OPERATION=="TRANSCRIBE" | job~OPERATION=="TRANSLATE" then do
    if \self~locale(job~LANGUAGE) | \dep~LANGUAGE_MAP~isA(.Table) then return .nil
    lang=dep~LANGUAGE_MAP[job~LANGUAGE]
    if \self~locale(lang) then return .nil
  end
  select
    when p[1]=="openai-transcribe" | p[1]=="mistral-transcribe" then do
      b["model"]=dep~MODEL; b["file"]=.CmProviderBinding~new("ARTIFACT",input); b["language"]=lang
    end
    when p[1]=="openai-tts" then do
      if \self~token(dep~VOICE,100) then return .nil
      b["model"]=dep~MODEL; b["input"]=.CmProviderBinding~new("TEXT",input); b["voice"]=dep~VOICE; b["response_format"]="mp3"
    end
    when p[1]=="openai-opinion" | p[1]=="azure-opinion" then do
      if \self~cap(job~OUTPUT_CAP) then return .nil
      b["model"]=dep~MODEL; b["input"]=.CmProviderBinding~new("TEXT",input); b["max_output_tokens"]=job~OUTPUT_CAP; b["store"]=.false
    end
    when p[1]=="anthropic-opinion" then do
      if \self~cap(job~OUTPUT_CAP) | \self~token(dep~API_VERSION,50) then return .nil
      out~API_VERSION=dep~API_VERSION
      b["model"]=dep~MODEL; b["max_tokens"]=job~OUTPUT_CAP
      b["messages"]=.array~of(.table~of(.array~of("role","user"),.array~of("content",.CmProviderBinding~new("TEXT",input))))
    end
    when p[1]=="azure-speech-batch" then do
      b["contentUrls"]=.array~of(.CmProviderBinding~new("APPROVED_URL",dep~INPUT_BINDING,input))
      b["locale"]=lang
      if \self~token(job~JOB_ID,100) then return .nil
      b["displayName"]=job~JOB_ID
      b["properties"]=.table~of(.array~of("destinationContainerUrl",.CmProviderBinding~new("APPROVED_URL",dep~OUTPUT_BINDING)))
    end
    when p[1]=="azure-document" then do
      v["model"]=dep~MODEL; b["document"]=.CmProviderBinding~new("ARTIFACT",input)
    end
    when p[1]=="aws-transcribe" then do
      if \self~token(job~JOB_ID,100) then return .nil
      out~AWS_TARGET="Transcribe.StartTranscriptionJob"; out~SIGNING_SERVICE="transcribe"
      b["TranscriptionJobName"]=job~JOB_ID; b["LanguageCode"]=lang
      b["Media"]=.table~of(.array~of("MediaFileUri",.CmProviderBinding~new("APPROVED_URL",dep~INPUT_BINDING,input)))
      b["OutputBucketName"]=.CmProviderBinding~new("OUTPUT_BUCKET",dep~OUTPUT_BINDING)
    end
    when p[1]=="google-stt" then do
      do field over .array~of("PROJECT","LOCATION","RECOGNIZER")
        if \self~token(dep[field],100) then return .nil
        v[field~lower]=dep[field]
      end
      b["config"]=.table~of(.array~of("model",dep~MODEL),.array~of("languageCodes",.array~of(lang)),.array~of("autoDecodingConfig",.table~new))
      b["content"]=.CmProviderBinding~new("AUDIO_BASE64",input)
    end
    when p[1]=="deepgram-transcribe" then do
      if dep~REGIONAL_OPTOUT\==1 then return .nil
      q["model"]=dep~MODEL; q["language"]=lang; q["mip_opt_out"]="true"
      b["audio"]=.CmProviderBinding~new("ARTIFACT",input)
    end
    when p[1]=="assemblyai-batch" then do
      if \self~token(dep~UPLOAD_BINDING,200) then return .nil
      b["audio_url"]=.CmProviderBinding~new("PRIVATE_UPLOAD",dep~UPLOAD_BINDING,input)
      b["speech_models"]=.array~of(dep~MODEL); b["language_code"]=lang
    end
    when p[1]=="aws-bedrock-opinion" then do
      if \self~cap(job~OUTPUT_CAP) then return .nil
      out~SIGNING_SERVICE="bedrock"
      v["model"]=dep~MODEL
      b["messages"]=.array~of(.table~of(.array~of("role","user"),.array~of("content",.array~of(.table~of(.array~of("text",.CmProviderBinding~new("TEXT",input)))))))
      b["inferenceConfig"]=.table~of(.array~of("maxTokens",job~OUTPUT_CAP))
    end
    when p[1]=="deepl-text" then do
      b["text"]=.array~of(.CmProviderBinding~new("TEXT",input)); b["target_lang"]=lang
    end
    otherwise return .nil
  end
  return out
  denied: return .nil
::method token private
  use strict arg x,n
  if \x~isA(.String) then return .false
  return x~length>0 & x~length<=n & x~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.:-")=0
::method locale private
  use strict arg x
  if \x~isA(.String) then return .false
  return x~length>=2 & x~length<=35 & x~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_")=0
::method cap private
  use strict arg x
  if \x~isA(.String) then return .false
  if \datatype(x,"W") then return .false
  return x>0 & x<=1048576

::class CmProviderContinuationCompiler public
/* Internal status intent. Raw Location/asset URLs are never copied into a
 * generic job, catalogue or public diagnostic. The provider-specific private
 * service resolves each opaque binding and rechecks its full actual route. */
::method init
  expose catalogue
  use strict arg catalogue
::method poll
  expose catalogue
  use strict arg dep,job,privateId
  signal on syntax name denied
  signal on error name denied
  p=catalogue~recipe(dep~ADAPTER)
  if p==.nil then return .nil
  if p[2]\==dep~SERVICE | p[3]\==job~OPERATION | p[5]\==dep~AUTH_KIND | p[4]\=="ASYNC" then return .nil
  if \dep~ENDPOINT_ID~isA(.String) then return .nil
  if dep~ENDPOINT_ID~left(9)\=="PROVIDER:" then return .nil
  if dep~ENDPOINT_ID~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.:-")<>0 then return .nil
  out=.directory~new
  out~ADAPTER=p[1]; out~SERVICE=p[2]; out~AUTH_KIND=p[5]; out~ENDPOINT_ID=dep~ENDPOINT_ID
  out~PHASE="POLL"; out~RESULT_MAPPING=p[9]; out~BODY=.table~new; out~PATH_PARAMS=.table~new
  select
    when p[10]=="PRIVATE_LOCATION" then do
      out~METHOD="GET"; out~PATH_TEMPLATE="{private_location}"
      out~PATH_PARAMS["private_location"]=.CmProviderBinding~new("PRIVATE_LOCATION",privateId)
      out~ENCODING="NONE"
    end
    when p[10]=="SIGNED_JOB_NAME" then do
      if \job~JOB_ID~isA(.String) then return .nil
      if job~JOB_ID=="" | job~JOB_ID~length>100 | job~JOB_ID~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.:-")<>0 then return .nil
      out~METHOD="POST"; out~PATH_TEMPLATE="/"; out~ENCODING="AWS_JSON_1_1"
      out~AWS_TARGET="Transcribe.GetTranscriptionJob"; out~SIGNING_SERVICE="transcribe"
      out~BODY["TranscriptionJobName"]=job~JOB_ID
    end
    when p[10]=="PRIVATE_JOB_ID" then do
      out~METHOD="GET"; out~PATH_TEMPLATE="/v2/transcript/{private_job_id}"; out~ENCODING="NONE"
      out~PATH_PARAMS["private_job_id"]=.CmProviderBinding~new("PRIVATE_JOB_ID",privateId)
    end
    otherwise return .nil
  end
  return out
  denied: return .nil
::method cancel
  /* None of these four documented batch protocols has an authorised
   * cancel recipe in this release. Delete is never substituted for cancel. */
  use strict arg dep,job,privateId
  return .nil

::class CmProviderStatusMapper public
/* The provider worker parses bounded JSON and passes its exact-case map.
 * No URL, raw message, transcript, or provider job id leaves this mapper. */
::method poll class
  use strict arg mapping,body
  signal on syntax name unknown
  signal on error name unknown
  if \body~isA(.Table) then return "AMBIGUOUS"
  select
    when mapping=="AZURE_SPEECH_JOB" then do
      s=body["status"]
      if s=="NotStarted" | s=="Running" then return "PENDING"
      if s=="Succeeded" then return "READY"
      if s=="Failed" then return "FAILED"
    end
    when mapping=="AZURE_DOCUMENT_JOB" then do
      s=body["status"]
      if s=="notStarted" | s=="running" then return "PENDING"
      if s=="succeeded" then return "READY"
      if s=="failed" | s=="canceled" then return "FAILED"
    end
    when mapping=="AWS_TRANSCRIBE_JOB" then do
      s=body["TranscriptionJob"]["TranscriptionJobStatus"]
      if s=="QUEUED" | s=="IN_PROGRESS" then return "PENDING"
      if s=="COMPLETED" then return "READY"
      if s=="FAILED" then return "FAILED"
    end
    when mapping=="ASSEMBLY_JOB" then do
      s=body["status"]
      if s=="queued" | s=="processing" then return "PENDING"
      if s=="completed" then return "READY"
      if s=="error" then return "FAILED"
    end
    otherwise nop
  end
  return "AMBIGUOUS"
  unknown: return "AMBIGUOUS"

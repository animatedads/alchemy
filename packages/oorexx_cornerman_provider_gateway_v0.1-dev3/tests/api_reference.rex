/* Offline integrity checks; no HTTP, credentials, or qualification mutation. */
discovery = .set~new
s = .stream~new("providers.psv")
s~open("READ")
do while s~lines > 0
  l = s~linein
  if l~left(1) = "#" | l = "" then iterate
  parse var l id "|" rest
  discovery~put(id)
end
s~close
call check "A01", discovery~items = 79
records = .directory~new
seen = .set~new
valid = 1; sources = 1; unique = 1; documented = 0; estate = 0
s = .stream~new("api-provider-details.psv")
s~open("READ")
do while s~lines > 0
  l = s~linein
  if l~left(1) = "#" | l = "" then iterate
  if l~countStr("|") <> 10 then valid = 0
  fields = l~makeArray("|")
  do f over fields
    if f~strip = "" then valid = 0
  end
  id = fields[1]
  if seen~hasIndex(id) then unique = 0
  seen~put(id)
  records[id] = fields
  do url over fields[3]~makeArray(" ")
    if url~left(8) <> "https://" then sources = 0
  end
  select
    when fields[2] = "DOCUMENTED" then documented += 1
    when fields[2] = "ESTATE" then estate += 1
    otherwise valid = 0
  end
end
s~close
exact = 1
do id over discovery
  if \seen~hasIndex(id) then exact = 0
end
call check "A02", exact & unique & seen~items = 79
call check "A03", valid
call check "A04", sources
call check "A05", documented = 77 & estate = 2
a = records["azure-speech"]
call check "A06", a[5]~pos("Ocp-Apim-Subscription-Key") > 0 & a[7]~pos("transcriptions:submit?api-version=") > 0 & a[9]~pos("poll") > 0
a = records["aws-transcribe"]
call check "A07", a[5]~pos("SigV4") > 0 & a[6]~pos("S3") > 0 & a[8]~pos("OutputBucketName") > 0
a = records["perplexity"]
call check "A08", a[7]~pos("POST /search") > 0 & a[7]~pos("POST /v1/agent") > 0
a = records["deepgram"]
call check "A09", a[4]~pos("api.eu.deepgram.com") > 0 & a[11]~pos("mip_opt_out=true") > 0 & a[11]~pos("EU excludes Whisper") > 0
a = records["estate-gpu"]; b = records["estate-local"]
call check "A10", a[2] = "ESTATE" & b[2] = "ESTATE" & a[4]~pos("no third-party API endpoint") = 1 & b[4]~pos("no third-party API endpoint") = 1
say "PASS 10/10 API reference checks"
exit 0
check:
  use arg id, predicate
  if \predicate then do
    say "FAIL" id
    exit 1
  end
  say "PASS" id
  return

/* Trusted, optional estate Foreign Runtime provider. Architecture Tom Dyer.
   Program source never selects a library, metadata file, handle or symbol. */
::requires "foreign.cls"
::class CForeignLibc public
::method init
  expose lib closed identity
  use strict arg trustedRoot="."
  runtime=.foreign~runtimeInfo
  if runtime~runtimeVersion\=="0.22.6" | runtime~abiProfile\=="linux-x86_64-le-lp64" | \runtime~abiQualified then raise syntax 93.900 additional("FOREIGN_ABI: qualified Foreign Runtime 0.22.6 required")
  lib=.foreign~load(trustedRoot||"/src/c-libc-linux.bridge.json")
  closed=0
  if \lib~abiQualified | lib~abiProfile\==runtime~abiProfile then do
    self~close
    raise syntax 93.900 additional("FOREIGN_ABI: library profile mismatch")
  end
  identity="Foreign Runtime "||runtime~runtimeVersion||"/"||runtime~abiProfile||"/"||lib~providerPath
::attribute identity get
::method beginRun
  nop
::method invokeChecked
  expose lib closed
  use strict arg name,payload
  if closed then raise syntax 93.900 additional("FOREIGN_PROVIDER: closed")
  if wordpos(name,"abs labs llabs strlen strcmp memcmp strncmp strspn strcspn")=0 then raise syntax 93.900 additional("FOREIGN_PROVIDER: symbol not allowed")
  if wordpos(name,"abs labs llabs")>0 then return lib~invokeArray(name,payload)
  buffers=.array~new
  signal on syntax name failed
  count=2
  if name=="strlen" then count=1
  do i=1 to count
    content=payload[i]
    if length(content)>10001 then raise syntax 93.900 additional("FOREIGN_PROVIDER: buffer budget")
    buf=.foreign~buffer(max(1,length(content))); buffers~append(buf)
    if length(content)>0 then buf~putBytes(0,content)
    else buf~putBytes(0,"00"x)
  end
  args=buffers~copy
  if name=="memcmp" | name=="strncmp" then args~append(payload[3])
  answer=lib~invokeArray(name,args)
  do buf over buffers; buf~close; end
  return answer
  failed:
  msg=condition("O")~message
  signal off syntax
  do buf over buffers; buf~close; end
  raise syntax 93.900 additional("FOREIGN_PROVIDER: "||msg)
::method close
  expose lib closed
  if \closed then do
    closed=1
    lib~close
  end

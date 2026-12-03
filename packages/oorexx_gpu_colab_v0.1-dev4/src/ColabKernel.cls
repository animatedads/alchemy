/* Architecture: Tom Dyer. Implementation: ChatGPT (0.1-dev1); Claude (Opus 5.5) from 0.1-dev2.
   Rexx-driven resident object transport. No Python workload script.
   The trusted transport exposes run(code) -> Jupyter output Array. */
::class ColabKernel public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-03"
::method init
  expose transport prefix serial released
  use strict arg transport, namespace
  if \transport~hasMethod("RUN") then call ckError "Kernel transport required"
  if length(namespace)<8 | length(namespace)>64 | verify(namespace,"abcdefghijklmnopqrstuvwxyz0123456789")<>0 then call ckError "Invalid namespace"
  prefix="_rf_"||namespace||"_"
  serial=0
  released=.false
::method module
  use strict arg name
  if name \== "torch" then call ckError "Module not allowlisted"
  return self~bind("__import__('torch')")
::method attribute
  use strict arg receiver, name
  call ckMember name
  return self~bind(self~reference(receiver)||"."||name)
::method invoke
  use strict arg receiver, name, args=(.array~new), keywords=(.directory~new)
  call ckMember name
  return self~bind(self~reference(receiver)||"."||name||"("||self~arguments(args,keywords)||")")
::method timedMatmul
  use strict arg torch,a,b,startEvent,finishEvent
  /* A single Jupyter execute_request: events bracket the actual torch library call,
     rather than network roundtrips. The result remains a resident GPU reference. */
  t=self~reference(torch); a=self~reference(a); b=self~reference(b)
  s=self~reference(startEvent); f=self~reference(finishEvent)
  return self~bind("("||s||".record(), "||t||".matmul("||a||","||b||"), "||f||".record(), "||f||".synchronize())[1]")
::method value
  use strict arg receiver, asText=.false
  expr=self~reference(receiver)
  if asText then expr="str("||expr||")"
  marker="REXX_GPU_VALUE:"
  out=self~run("print('"||marker||"'+__import__('json').dumps("||expr||",allow_nan=False))")
  data=""
  do item over out
    if item["output_type"] == "stream" & item["name"] == "stdout" then data=data||item["text"]
  end
  data=strip(data,"T","0a"x)
  if left(data,length(marker))\==marker | pos("0a"x,data)>0 then call ckError "Missing or ambiguous scalar response"
  return .json~new~fromJSON(substr(data,length(marker)+1))
::method releaseAll
  expose prefix serial released
  use strict arg
  if released then return
  /* One kernel request; no per-reference network roundtrips, no global reset. */
  if serial>0 then self~run("[globals().pop('"||prefix||"'+str(i),None) for i in range(1,"||(serial+1)||")];")
  released=.true
::method bind
  expose prefix serial released
  use strict arg expression
  if released then call ckError "Kernel namespace released"
  serial+=1
  name=prefix||serial
  self~run(name||" = "||expression)
  return .ColabPythonRef~new(self,name)
::method reference
  expose prefix serial released
  use strict arg ref
  if released then call ckError "Kernel namespace released"
  if \ref~isA(.ColabPythonRef) then call ckError "Expected resident reference"
  if ref~kernel\==self then call ckError "Reference belongs to different runtime"
  n=ref~symbol
  if left(n,length(prefix))\==prefix then call ckError "Reference namespace mismatch"
  suffix=substr(n,length(prefix)+1)
  if verify(suffix,"0123456789")<>0 | suffix="" then call ckError "Invalid reference"
  if suffix<1 | suffix>serial then call ckError "Reference not allocated"
  return n
::method arguments
  use strict arg args, keywords
  if \args~isA(.array) | \keywords~isA(.directory) then call ckError "Invalid library arguments"
  parts=.array~new
  do i=1 to args~size
    if \args~hasIndex(i) then call ckError "Sparse argument array"
    parts~append(self~encode(args[i]))
  end
  names=keywords~allIndexes~sort
  do name over names
    call ckMember name
    parts~append(name||"="||self~encode(keywords[name]))
  end
  return ckJoin(parts,",")
::method encode
  use strict arg v
  numeric digits 30
  if v~isA(.ColabPythonRef) then return self~reference(v)
  if v==.nil then return "None"
  if v~isA(.JsonBoolean) then do
    if v~value=.true then return "True"
    return "False"
  end
  if v~isA(.array) then do
    parts=.array~new
    do i=1 to v~size
      if \v~hasIndex(i) then call ckError "Sparse input"
      parts~append(self~encode(v[i]))
    end
    return "["||ckJoin(parts,",")||"]"
  end
  if v~isA(.ColabBytes) then return "bytearray.fromhex('"||v~hex||"')"
  if \v~isA(.string) then call ckError "Unsupported Python argument type"
  /* A validated Rexx number goes as written: Python parses the decimal text itself
     (correctly rounded), with no Rexx arithmetic in between. Claude, 0.1-dev2. */
  if \v~isA(.JsonString) & datatype(v,"N") then return v~strip
  /* Hex transport prevents quoting, newlines and code injection. */
  return "bytes.fromhex('"||c2x(v)||"').decode('utf-8')"
::method run
  expose transport
  use strict arg code
  out=transport~run(code)
  if \out~isA(.array) then call ckError "Invalid Jupyter output"
  do item over out
    if \item~isA(.directory) then call ckError "Invalid Jupyter item"
    if item["output_type"]=="error" then call ckError "Remote library call failed"
  end
  return out

/* Raw bytes for the remote side, sent as hex: bytearray.fromhex('...').
   Hex digits only, so nothing in it can be read as code. Claude (Opus 5.5), 0.1-dev2. */
::class ColabBytes public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-03"
::attribute hex get
::method init
  expose hex
  use strict arg data
  hex = data~c2x

::class ColabPythonRef public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-03"
::attribute kernel get
::attribute symbol get
::method init
  expose kernel symbol
  use strict arg kernel,symbol
::method get
  expose kernel
  use strict arg name
  return kernel~attribute(self,name)
::method invoke
  expose kernel
  use strict arg name,args=(.array~new),kw=(.directory~new)
  return kernel~invoke(self,name,args,kw)
::method value
  expose kernel
  use strict arg
  return kernel~value(self)
::method text
  expose kernel
  use strict arg
  return kernel~value(self,.true)

::routine ckMember
  use strict arg name
  if \name~isA(.string) then call ckError "Invalid member name"
  if length(name)=0 | length(name)>128 then call ckError "Invalid member name"
  if verify(left(name,1),"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ")<>0 then call ckError "Invalid member name"
  if verify(name,"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_")<>0 then call ckError "Invalid member name"
::routine ckJoin
  use strict arg parts,sep
  out=""
  do part over parts
    if out<>"" then out=out||sep
    out=out||part
  end
  return out
::routine ckError
  use strict arg msg
  raise syntax 88.900 array(msg)

::requires "json.cls"

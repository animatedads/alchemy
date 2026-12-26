/* Rexxmas shared library connector v0.1; architecture Tom Dyer.
   Pure ooRexx. Trusted host contracts/providers; no guest pointers or native loading. */
::class ParamContract public
::attribute name get
::attribute kind get
::attribute options get
::method init
  expose name kind options
  use strict arg name,kind,options=(.directory~new)
  kind=translate(kind)
  if name=="" | \options~isA(.Directory) then raise syntax 93.900 additional("CONNECTOR_CONTRACT: parameter")
  options=options~copy
  if wordpos(kind,"INT BYTES_IN BYTES_OUT CSTRING_IN INT_OUT RETURN_ARG VOID HANDLE")=0 then raise syntax 93.900 additional("CONNECTOR_CONTRACT: kind" kind)
::method spec
  expose options
  use strict arg key,default=.nil
  if options~hasIndex(key) then return options[key]
  return default

::class FunctionContract public
::attribute name get
::attribute params get
::attribute returns get
::attribute stateful get
::method init
  expose name params returns stateful
  use strict arg name,params,returns,stateful=0
  if \params~isA(.Array) | \returns~isA(.ParamContract) then raise syntax 93.900 additional("CONNECTOR_CONTRACT: signature")
  params=params~copy
  seen=.directory~new
  do p over params
    if \p~isA(.ParamContract) then raise syntax 93.900 additional("CONNECTOR_CONTRACT: parameter object")
    if seen~hasIndex(p~name) then raise syntax 93.900 additional("CONNECTOR_CONTRACT: duplicate parameter")
    seen[p~name]=1
  end

::class LibraryContract public
::attribute library get
::attribute contractVersion get
::attribute headers get
::attribute functions get
::method init
  expose library contractVersion headers functions
  use strict arg library,contractVersion,headers=(.directory~new),functions=(.directory~new)
  if library=="" | contractVersion=="" then raise syntax 93.900 additional("CONNECTOR_CONTRACT: identity")
  headers=headers~copy; functions=functions~copy
::method addFunction
  expose functions
  use strict arg f
  if \f~isA(.FunctionContract) then raise syntax 93.900 additional("CONNECTOR_CONTRACT: function object")
  if functions~hasIndex(f~name) then raise syntax 93.900 additional("CONNECTOR_CONTRACT: duplicate function")
  functions[f~name]=f

::class LibraryProvider public
::attribute id get
::attribute kind get
::attribute abi get
::method init
  expose id kind abi
  use strict arg id,kind,abi
  kind=translate(kind)
  if id=="" | abi=="" | wordpos(kind,"NATIVE MODELLED DUMMY RECORDED")=0 then raise syntax 93.900 additional("CONNECTOR_PROVIDER: identity")
::method invoke abstract

::class GuestBridge public
::method guestAbi abstract
::method bytesIn abstract
::method bytesOut abstract
::method intIn abstract
::method site abstract

::class ConnectorResult public
::attribute returnValue get
::attribute outputs get
::method init
  expose returnValue outputs
  use strict arg returnValue="",outputs=(.directory~new)
  if \outputs~isA(.Directory) then raise syntax 93.900 additional("CONNECTOR_RESULT: outputs")
  outputs=outputs~copy

::class LibraryConnector public
::attribute contract get
::method init
  expose contract defaultProvider overrides events pending
  use strict arg contract,defaultProvider
  if \contract~isA(.LibraryContract) | \defaultProvider~isA(.LibraryProvider) then raise syntax 93.900 additional("CONNECTOR_CONTRACT: connector")
  overrides=.directory~new; events=.array~new; pending=0
::method override
  expose contract overrides
  use strict arg name,provider
  if \contract~functions~hasIndex(name) | \provider~isA(.LibraryProvider) then raise syntax 93.900 additional("CONNECTOR_PROVIDER: override")
  overrides[name]=provider
::method journal
  expose events
  return .ConnectorCodec~clone(events)
::method call
  expose contract defaultProvider overrides events pending
  use strict arg name,values,site
  if pending then raise syntax 93.900 additional("CONNECTOR_PENDING: finish guest writes first")
  event=.directory~new
  event["schema"]="rexxmas.connector.event/1"; event["seq"]=events~items+1
  event["library"]=contract~library; event["contractVersion"]=contract~contractVersion; event["function"]=name
  event["site"]=.directory~new; event["guestAbi"]=""; event["providerId"]=""; event["providerKind"]=""; event["providerAbi"]=""
  event["inputs"]=.array~new; event["outputs"]=.array~new; event["returnValue"]=""; event["status"]="REFUSED"; event["diagnostics"]=""
  event["writes"]=.array~new; event["redaction"]="NONE"; event["replayable"]=0
  signal on syntax name refused
  if \site~isA(.Directory) then self~deny("site not a directory")
  if \site~hasIndex("guestAbi") then self~deny("missing guest ABI")
  event["site"]=.ConnectorCodec~clone(site); event["guestAbi"]=.ConnectorCodec~clone(site["guestAbi"])
  if \contract~functions~hasIndex(name) then self~deny("function not allowed")
  f=contract~functions[name]
  if f~stateful then self~deny("stateful contract not supported")
  do p over f~params
    if p~spec("secret",0) then do
      event["redaction"]="REDACTED"; self~deny("secret capture unsupported")
    end
  end
  if f~returns~spec("secret",0) then do
    event["redaction"]="REDACTED"; self~deny("secret return unsupported")
  end
  p=f~returns
  select
    when p~kind=="INT" then dummy=self~integer(p,0)
    when p~kind=="VOID" then nop
    when p~kind=="RETURN_ARG" then do
      key=p~spec("argument")
      found=0
      do i=1 to f~params~items
        q=f~params[i]
        if key==q~name | key==i then do
          if wordpos(q~kind,"BYTES_IN BYTES_OUT INT_OUT CSTRING_IN")>0 then found=1
        end
      end
      if \found then self~deny("invalid return argument contract")
    end
    otherwise self~deny("unsupported return kind")
  end
  do p over f~params
    if p~spec("nullable",0) then self~deny("nullable contract unsupported")
    key=p~spec("lengthParam")
    if key\==.nil then do
      found=0
      do q over f~params
        if q~name==key & q~kind=="INT" then found=1
      end
      if \found then self~deny("length parameter must be INT")
    end
  end
  if \values~isA(.Directory) then self~deny("values must be named")
  if values~items\=f~params~items then self~deny("wrong parameter count")
  canonical=.directory~new
  do p over f~params
    if \values~hasIndex(p~name) then self~deny("missing parameter" p~name)
    v=values[p~name]
    select
      when p~kind=="INT" then v=self~integer(p,v)
      when p~kind=="BYTES_IN" then do
        self~string(v); if length(v)\=self~extent(p,values) then self~deny("input extent" p~name)
      end
      when p~kind=="CSTRING_IN" then do
        self~string(v); if pos("00"x,v)>0 | length(v)>p~spec("maxCount",1048576) then self~deny("C string extent/NUL")
      end
      when p~kind=="BYTES_OUT" then do
        if v\==self~extent(p,values) then self~deny("output capacity" p~name)
      end
      when p~kind=="INT_OUT" then do
        if v\=="1" then self~deny("INT_OUT requires capacity 1")
        dummy=self~integer(p,0)
      end
      otherwise self~deny("unsupported parameter kind" p~kind)
    end
    canonical[p~name]=v
    event["inputs"]~append(self~entry(p,v))
  end
  provider=defaultProvider
  if overrides~hasIndex(name) then provider=overrides[name]
  event["providerId"]=provider~id; event["providerKind"]=provider~kind; event["providerAbi"]=provider~abi
  event["status"]="FAULT"
  if provider~kind=="RECORDED" then event["status"]="REFUSED"
  if provider~kind=="RECORDED" then answer=provider~invokeRecorded(contract~library,contract~contractVersion,name,canonical,event["guestAbi"])
  else answer=provider~invoke(name,.ConnectorCodec~clone(canonical))
  if \answer~isA(.ConnectorResult) then self~deny("provider returned invalid result")
  outputs=.directory~new
  do p over f~params
    if wordpos(p~kind,"BYTES_OUT INT_OUT")=0 then iterate
    if \answer~outputs~hasIndex(p~name) then self~deny("missing output" p~name)
    v=answer~outputs[p~name]
    if p~kind=="INT_OUT" then v=self~integer(p,v)
    else do
      self~string(v)
      if length(v)>canonical[p~name] then self~deny("output exceeds capacity")
      if p~spec("exact",0) & length(v)\=canonical[p~name] then self~deny("output length differs")
    end
    outputs[p~name]=v; event["outputs"]~append(self~entry(p,v))
  end
  if outputs~items\=answer~outputs~items then self~deny("unexpected output")
  ret=answer~returnValue; p=f~returns
  select
    when p~kind=="INT" then ret=self~integer(p,ret)
    when p~kind=="VOID" then if ret\=="" then self~deny("nonempty void result")
    when p~kind=="RETURN_ARG" then do
      if ret\==p~spec("argument") then self~deny("invalid return argument")
      /* return identity was preflighted against signature */
    end
    otherwise self~deny("unsupported return kind")
  end
  if provider~kind=="RECORDED" then provider~accept
  event["returnValue"]=ret; event["status"]="OK"; event["replayable"]=1
  events~append(event)
  if outputs~items>0 then do
    pending=event["seq"]; event["replayable"]=0
  end
  return .ConnectorResult~new(ret,outputs)
  refused:
  event["diagnostics"]="CONNECTOR_REFUSED: "||condition("O")~message
  event["replayable"]=0; events~append(event)
  signal off syntax
  raise syntax 93.900 additional(event["diagnostics"])
::method finishWrites
  expose events pending
  use strict arg seq,writes,success=1
  if pending=0 | seq\=pending then self~deny("no matching pending call")
  if \writes~isA(.Array) then self~deny("writes must be audit ID array")
  e=events[pending]
  do id over writes
    if \datatype(id,"W") | id<1 then self~deny("invalid audit ID")
  end
  if success & writes~items=0 then self~deny("missing guest write evidence")
  e["writes"]=writes~copy
  if success then e["replayable"]=1
  else do
    e["status"]="FAULT"; e["diagnostics"]="guest commit failed"; e["replayable"]=0
  end
  pending=0
::method deny private
  use strict arg msg
  raise syntax 93.900 additional("CONNECTOR: "||msg)
::method string private
  use strict arg v
  if \v~isA(.String) then self~deny("expected canonical string")
  if length(v)>1048576 then self~deny("byte budget")
::method integer private
  numeric digits 40
  use strict arg p,v
  self~string(v)
  bits=p~spec("bits"); signed=p~spec("signed")
  if bits==.nil | signed==.nil then self~deny("integer contract missing width/sign")
  if \datatype(bits,"W") | bits<1 | bits>64 | (signed\==0 & signed\==1) then self~deny("integer contract width/sign")
  if \datatype(v,"W") then self~deny("integer required")
  if length(v)>24 then self~deny("integer text budget")
  hi=2**(bits-signed)-1; lo=0
  if signed then lo=-hi-1
  if v<lo | v>hi then self~deny("integer range" p~name)
  return format(v, ,0)
::method extent private
  numeric digits 40
  use strict arg p,values
  n=p~spec("count"); key=p~spec("lengthParam")
  if key\==.nil then do
    if n\==.nil | \values~hasIndex(key) then self~deny("invalid length contract")
    n=values[key]
  end
  if n==.nil then self~deny("missing extent")
  if \n~isA(.String) then self~deny("invalid extent type")
  if \datatype(n,"W") | n<0 | n>1048576 then self~deny("invalid extent")
  return format(n, ,0)
::method entry private
  use strict arg p,v
  d=.directory~new; d["name"]=p~name; d["kind"]=p~kind; d["count"]=length(v); d["sha256"]=.ConnectorHash~sha256(v); d["data"]=v
  return d

::class RecordedProvider public subclass LibraryProvider
::method init
  expose events cursor
  use strict arg events
  self~init:super("recorded","RECORDED","canonical")
  events=.ConnectorCodec~clone(events); cursor=1
::method invoke
  raise syntax 93.900 additional("CONNECTOR_REPLAY: use contextual invocation")
::method invokeRecorded
  expose events cursor
  use strict arg lib,version,name,values,guestAbi
  if cursor>events~items then self~diverge("end of recording")
  e=events[cursor]
  if e["schema"]\=="rexxmas.connector.event/1" | e["status"]\=="OK" | e["replayable"]\==1 then self~diverge("event not replayable")
  if e["library"]\==lib | e["contractVersion"]\==version | e["function"]\==name then self~diverge("function identity")
  if .ConnectorCodec~encode(e["guestAbi"])\==.ConnectorCodec~encode(guestAbi) then self~diverge("guest ABI")
  if e["inputs"]~items\=values~items then self~diverge("parameter count")
  seen=.directory~new
  do d over e["inputs"]
    k=d["name"]
    if seen~hasIndex(k) | \values~hasIndex(k) then self~diverge("input name")
    seen[k]=1; v=values[k]
    if v\==d["data"] | .ConnectorHash~sha256(v)\==d["sha256"] | length(v)\=d["count"] then self~diverge("input" k)
  end
  outputs=.directory~new
  do d over e["outputs"]
    k=d["name"]; v=d["data"]
    if outputs~hasIndex(k) | .ConnectorHash~sha256(v)\==d["sha256"] | length(v)\=d["count"] then self~diverge("output evidence")
    outputs[k]=v
  end
  return .ConnectorResult~new(e["returnValue"],outputs)
::method accept
  expose cursor
  cursor+=1
::method cursor
  expose cursor
  return cursor
::method diverge private
  expose cursor
  use strict arg reason
  raise syntax 93.900 additional("CONNECTOR_REPLAY: seq" cursor reason)

::class ConnectorCodec public
::method clone class
  use strict arg v
  if v~isA(.Directory) then do
    out=.directory~new
    do k over v~allIndexes
      out[k]=self~clone(v[k])
    end
    return out
  end
  if v~isA(.Array) then do
    out=.array~new
    do x over v; out~append(self~clone(x)); end
    return out
  end
  if \v~isA(.String) then raise syntax 93.900 additional("CONNECTOR_CODEC: unsupported object")
  return v
::method encode class
  use strict arg v
  if v~isA(.Directory) then do
    keys=v~allIndexes; keys~sort
    out="D"||keys~items||":"
    do k over keys; out=out||self~encode(k)||self~encode(v[k]); end
    return out
  end
  if v~isA(.Array) then do
    out="A"||v~items||":"
    do x over v; out=out||self~encode(x); end
    return out
  end
  if \v~isA(.String) then raise syntax 93.900 additional("CONNECTOR_CODEC: unsupported object")
  return "S"||length(v)||":"||c2x(v)
::method decode class
  use strict arg encoded
  return .ConnectorDecoder~new(encoded)~readAll
::method freeze class
  use strict arg events
  payload=self~encode(events)
  return "rexxmas.connector.freeze/1:"||.ConnectorHash~sha256(payload)||":"||payload
::method thaw class
  use strict arg frozen
  prefix="rexxmas.connector.freeze/1:"
  n=length(prefix)
  if left(frozen,n)\==prefix | substr(frozen,n+65,1)\==":" then raise syntax 93.900 additional("CONNECTOR_FREEZE: schema")
  digest=substr(frozen,n+1,64); payload=substr(frozen,n+66)
  if .ConnectorHash~sha256(payload)\==digest then raise syntax 93.900 additional("CONNECTOR_FREEZE: digest mismatch")
  v=self~decode(payload)
  if \v~isA(.Array) then raise syntax 93.900 additional("CONNECTOR_FREEZE: event array")
  return v

::class ConnectorDecoder
::method init
  expose source at
  use strict arg source
  at=1
  if length(source)>16777216 then self~bad
::method readAll
  expose source at
  v=self~read(0)
  if at\=length(source)+1 then self~bad
  return v
::method read
  expose source at
  use strict arg depth
  if depth>32 | at>length(source) then self~bad
  tag=substr(source,at,1); at+=1
  stop=pos(":",source,at)
  if stop=0 | stop-at>8 | stop=at then self~bad
  n=substr(source,at,stop-at)
  if verify(n,"0123456789")>0 then self~bad
  if n>1048576 then self~bad
  at=stop+1
  select
    when tag=="S" then do
      if 2*n>length(source)-at+1 then self~bad
      s=substr(source,at,2*n); at+=2*n
      if verify(s,"0123456789ABCDEF")>0 then self~bad
      return x2c(s)
    end
    when tag=="A" then do
      a=.array~new
      do n; a~append(self~read(depth+1)); end
      return a
    end
    when tag=="D" then do
      d=.directory~new
      do n
        k=self~read(depth+1)
        if \k~isA(.String) then self~bad
        if d~hasIndex(k) then self~bad
        d[k]=self~read(depth+1)
      end
      return d
    end
    otherwise self~bad
  end
::method bad private
  raise syntax 93.900 additional("CONNECTOR_CODEC: invalid encoding")

/* SHA-256 FIPS 180-4, pure integer and binary-string operations. */
::class ConnectorHash public
::method sha256 class
  numeric digits 40
  use strict arg data
  h=.array~new
  do x over "6A09E667 BB67AE85 3C6EF372 A54FF53A 510E527F 9B05688C 1F83D9AB 5BE0CD19"~makeArray(" ")
    h~append(x2d(x))
  end
  ks="428A2F98 71374491 B5C0FBCF E9B5DBA5 3956C25B 59F111F1 923F82A4 AB1C5ED5 D807AA98 12835B01 243185BE 550C7DC3 72BE5D74 80DEB1FE 9BDC06A7 C19BF174 E49B69C1 EFBE4786 0FC19DC6 240CA1CC 2DE92C6F 4A7484AA 5CB0A9DC 76F988DA 983E5152 A831C66D B00327C8 BF597FC7 C6E00BF3 D5A79147 06CA6351 14292967 27B70A85 2E1B2138 4D2C6DFC 53380D13 650A7354 766A0ABB 81C2C92E 92722C85 A2BFE8A1 A81A664B C24B8B70 C76C51A3 D192E819 D6990624 F40E3585 106AA070 19A4C116 1E376C08 2748774C 34B0BCB5 391C0CB3 4ED8AA4A 5B9CCA4F 682E6FF3 748F82EE 78A5636F 84C87814 8CC70208 90BEFFFA A4506CEB BEF9A3F7 C67178F2"
  k=.array~new
  do x over ks~makeArray(" "); k~append(x2d(x)); end
  bits=length(data)*8
  data=data||"80"x||copies("00"x,(56-((length(data)+1)//64)+64)//64)||d2c(bits,8)
  mod=4294967296
  do off=1 to length(data) by 64
    w=.array~new
    do i=0 to 15; w~append(c2d(substr(data,off+i*4,4))); end
    do i=17 to 64
      x=w[i-15]; y=w[i-2]
      s0=self~xor3(self~ror(x,7),self~ror(x,18),x%8)
      s1=self~xor3(self~ror(y,17),self~ror(y,19),y%1024)
      w~append((w[i-16]+s0+w[i-7]+s1)//mod)
    end
    a=h[1]; b=h[2]; c=h[3]; d=h[4]; e=h[5]; f=h[6]; g=h[7]; hh=h[8]
    do i=1 to 64
      s1=self~xor3(self~ror(e,6),self~ror(e,11),self~ror(e,25))
      ch=c2d(bitxor(bitand(d2c(e,4),d2c(f,4)),bitand(d2c(4294967295-e,4),d2c(g,4))))
      t1=(hh+s1+ch+k[i]+w[i])//mod
      s0=self~xor3(self~ror(a,2),self~ror(a,13),self~ror(a,22))
      maj=self~xor3(c2d(bitand(d2c(a,4),d2c(b,4))),c2d(bitand(d2c(a,4),d2c(c,4))),c2d(bitand(d2c(b,4),d2c(c,4))))
      t2=(s0+maj)//mod
      hh=g; g=f; f=e; e=(d+t1)//mod; d=c; c=b; b=a; a=(t1+t2)//mod
    end
    v=.array~of(a,b,c,d,e,f,g,hh)
    do i=1 to 8; h[i]=(h[i]+v[i])//mod; end
  end
  s=""
  do x over h; s=s||d2x(x,8); end
  return translate(s,"abcdef","ABCDEF")
::method ror class private
  numeric digits 40
  use strict arg x,n
  p=2**n
  return x%p+(x//p)*2**(32-n)
::method xor3 class private
  numeric digits 40
  use strict arg a,b,c
  return c2d(bitxor(bitxor(d2c(a,4),d2c(b,4)),d2c(c,4)))

::class ConnectorInteger public
::method encode class
  numeric digits 40
  use strict arg value,bits,signed,order
  self~validate(bits,signed,order)
  if \datatype(value,"W") then raise syntax 93.900 additional("CONNECTOR_ABI: integer expected")
  hi=2**(bits-signed)-1; lo=0
  if signed then lo=-hi-1
  if value<lo | value>hi then raise syntax 93.900 additional("CONNECTOR_ABI: integer range")
  if value<0 then value+=2**bits
  data=d2c(value,bits%8)
  if order=="LE" then data=reverse(data)
  return data
::method decode class
  numeric digits 40
  use strict arg bytes,bits,signed,order
  self~validate(bits,signed,order)
  if length(bytes)\=bits%8 then raise syntax 93.900 additional("CONNECTOR_ABI: width mismatch")
  if order=="LE" then bytes=reverse(bytes)
  n=c2d(bytes)
  if signed & n>=2**(bits-1) then n-=2**bits
  return format(n, ,0)
::method validate class private
  use strict arg bits,signed,order
  if wordpos(bits,"8 16 32 64")=0 | (signed\==0 & signed\==1) | wordpos(order,"LE BE")=0 then raise syntax 93.900 additional("CONNECTOR_ABI: unsupported representation")

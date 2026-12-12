/* Host-injected published text authority; no publication or URL selection. */
::class WireWindowsResourceText public
::method init
  expose authority
  use strict arg authority=.nil
::method field private
  use strict arg t,k,default=.nil
  if t==.nil then return default
  if \t~hasMethod("HASINDEX") then return default
  if t~hasIndex(k) then return t[k]
  return default
::method bindings private
  use strict arg d
  v=self~field(d,"resourceBindings",.nil)
  if v==.nil then return .nil
  if v~isA(.Array) | v~isA(.Table) | v~isA(.Directory) then do
    if v~items==0 then return .nil
  end
  return v
::method resolve
  expose authority
  use strict arg definition
  signal on syntax name unavailable
  meta=self~field(definition,"metadata",.nil)
  do owner over .array~of(definition,meta)
    if self~field(owner,"resourceRef",.nil)\==.nil | self~field(owner,"resourceBinding",.nil)\==.nil then signal unavailable
  end
  top=self~bindings(definition); nested=self~bindings(meta)
  if top\==.nil & nested\==.nil then signal unavailable
  bindings=top
  if bindings==.nil then bindings=nested
  if bindings==.nil then return .WireUIResult~success(.nil)
  if authority==.nil then signal unavailable
  if \bindings~isA(.Array) then signal unavailable
  if bindings~items\=1 then signal unavailable
  primitive=self~field(definition,"primitive","")
  if primitive\=="TEXT" & primitive\=="STATUS" then signal unavailable
  binding=bindings[1]
  if \(binding~isA(.Table) | binding~isA(.Directory)) then signal unavailable
  allowed=.array~of("role","required","resourceRef")
  do k over binding~allIndexes
    if \allowed~hasItem(k) then signal unavailable
  end
  if self~field(binding,"role","")\=="PRIMARY_CONTENT" then signal unavailable
  if self~field(binding,"required",.true)\==.true then signal unavailable
  supplied=self~field(binding,"resourceRef",.nil)
  if supplied==.nil then signal unavailable
  if \(supplied~isA(.Table) | supplied~isA(.Directory)) then signal unavailable
  keys=.array~of("resourceId","version","contentAddress","resourceClass","locale")
  if supplied~items\=keys~items then signal unavailable
  ref=.table~new; request=.table~new
  do k over keys
    v=self~field(supplied,k,.nil)
    if v==.nil then signal unavailable
    if \v~isA(.String) then signal unavailable
    ref[k]=v; request[k]=v
  end
  if ref["resourceId"]~strip=="" | ref["version"]~strip=="" | ref["resourceClass"]\=="TEXT" then signal unavailable
  addr=ref["contentAddress"]
  if length(addr)\=135 | left(addr,7)\=="sha512:" then signal unavailable
  if verify(substr(addr,8),"0123456789abcdef")\=0 then signal unavailable
  published=authority~resolve(request)
  actual=self~field(published,"reference",.nil)
  if actual==.nil then signal unavailable
  if \(actual~isA(.Table) | actual~isA(.Directory)) then signal unavailable
  if actual~items\=keys~items then signal unavailable
  do k over keys
    if \actual~hasIndex(k) then signal unavailable
    if actual[k]\==ref[k] then signal unavailable
  end
  if self~field(published,"mediaType","")\=="text/plain" then signal unavailable
  bytes=self~field(published,"bytes",.nil)
  if bytes==.nil then signal unavailable
  if \bytes~isA(.String) then signal unavailable
  if length(bytes)>1048576 then signal unavailable
  /* ABI6 single-line envelope; strict UTF-8 checked before native writes. */
  if pos("00"x,bytes)>0 | pos("0a"x,bytes)>0 | pos("0d"x,bytes)>0 then signal unavailable
  digest="sha512:"||.SHA512~new(bytes)~digest~lower
  if digest\==addr then signal unavailable
  return .WireUIResult~success(bytes)
unavailable:
  return .WireUIResult~failure("RESOURCE_AUTHORITY_UNAVAILABLE")
::requires "WireUIProtocol.cls"
::requires "crypto.cls"

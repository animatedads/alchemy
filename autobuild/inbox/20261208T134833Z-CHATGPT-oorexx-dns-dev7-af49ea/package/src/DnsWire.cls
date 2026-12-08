/* RexxOS DNS - small authoritative wire engine. No transport or store dependency. */
::class DnsWire public
::method u16 class unguarded
  use strict arg n
  return d2c(n,2)
::method u32 class unguarded
  numeric digits 20
  use strict arg n
  return d2c(n,4)
::method encodeName class unguarded
  /* Compile an absolute ASCII presentation name. No escapes or wildcards in dev1. */
  use strict arg name
  if name == "." then return "00"x
  if right(name,1) <> "." | pos("..",name) > 0 then return .nil
  text = left(name,length(name)-1)
  wire = ""
  do while text <> ""
    parse var text label "." text
    if length(label) < 1 | length(label) > 63 then return .nil
    if verify(label,"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_") > 0 then return .nil
    wire = wire || d2c(length(label),1) || translate(label)
  end
  if length(wire) > 254 then return .nil
  return wire || "00"x
::method readName class unguarded
  /* One linear pass over labels already in the question; no compression pointers. */
  use strict arg packet, offset
  start = offset
  starts = .array~new
  do while offset <= length(packet)
    n = c2d(substr(packet,offset,1))
    if n = 0 then do
      if offset-start+1 > 255 then return .nil
      out = .directory~new
      out["wire"] = substr(packet,start,offset-start+1)
      out["key"] = translate(out["wire"],"ABCDEFGHIJKLMNOPQRSTUVWXYZ","abcdefghijklmnopqrstuvwxyz")
      out["starts"] = starts
      out["next"] = offset+1
      return out
    end
    if n > 63 | offset+n >= length(packet) | offset+n-start+1 > 254 then return .nil
    starts~append(offset-start+1)
    offset += n+1
  end
  return .nil
::method inZone class unguarded
  use strict arg qname, zone
  delta = qname["starts"]~items - zone["starts"]~items
  if delta < 0 then return .false
  if zone["starts"]~items = 0 then return .true
  offset = qname["starts"][delta+1]
  return substr(qname["key"],offset) == zone["key"]
::method rr class unguarded
  use strict arg owner, typ, ttl, rdata
  return owner || d2c(typ,2) || "0001"x || self~u32(ttl) || d2c(length(rdata),2) || rdata
::method validRdata class unguarded
  /* Structural validation for known formats; RFC3597 uncompressed opaque
     bytes for other DATA types. Run only when compiling a zone. */
  use strict arg typ, data
  n = length(data)
  if \.DnsTypes~dataType(typ) then return .false
  select
    when typ = 1 then return n = 4
    when typ = 28 then return n = 16
    when typ = 10 then return .true
    when typ = 11 then return n >= 5
    when wordpos(typ,"2 3 4 5 7 8 9 12 23 39") > 0 then offset = 1
    when wordpos(typ,"15 18 21 36 107") > 0 then offset = 3
    when typ = 33 then offset = 7
    when typ = 6 then do
      mname = self~readName(data,1)
      if mname == .nil then return .false
      rname = self~readName(data,mname["next"])
      if rname == .nil then return .false
      return rname["next"]+19 = n
    end
    when wordpos(typ,"14 17 26 58") > 0 then do
      start = 1
      if typ = 26 then start = 3
      first = self~readName(data,start)
      if first == .nil then return .false
      second = self~readName(data,first["next"])
      if second == .nil then return .false
      return second["next"] = n+1
    end
    when wordpos(typ,"13 16 19 20 27 99") > 0 then do
      if n = 0 then return .false
      offset = 1; fields = 0
      do while offset <= n
        offset += c2d(substr(data,offset,1))+1
        fields += 1
      end
      if offset <> n+1 then return .false
      if typ = 13 then return fields=2
      if typ = 19 then return fields=1
      if typ = 20 then return fields=1 | fields=2
      if typ = 27 then return fields=3
      return .true
    end
    when typ = 35 then do
      /* NAPTR: order, preference, 3 counted strings, replacement name. */
      offset = 5
      do i=1 to 3
        if offset > n then return .false
        offset += c2d(substr(data,offset,1))+1
      end
    end
    when typ = 29 then do
      if n < 1 then return .false
      if left(data,1) == "00"x then return n = 16
      return .true /* future LOC versions opaque per RFC3597 */
    end
    when typ = 25 | typ = 48 | typ = 60 then return n >= 4
    when typ = 37 then return n >= 5
    when typ = 43 | typ = 59 then return n >= 4
    when typ = 44 then return n >= 3
    when typ = 46 then do
      signer = self~readName(data,19)
      if signer == .nil then return .false
      return signer["next"] <= n
    end
    when typ = 47 then do
      nextName = self~readName(data,1)
      if nextName == .nil then return .false
      return self~validBitmap(data,nextName["next"])
    end
    when typ = 50 then do
      if n < 6 then return .false
      saltLen = c2d(substr(data,5,1))
      pos = 6+saltLen
      if pos > n then return .false
      hashLen = c2d(substr(data,pos,1))
      if hashLen = 0 | pos+hashLen > n then return .false
      return self~validBitmap(data,pos+hashLen+1,.true)
    end
    when typ = 51 then do
      if n < 5 then return .false
      return n = 5+c2d(substr(data,5,1))
    end
    when typ = 52 | typ = 53 then return n >= 4
    when typ = 62 then do
      if n < 6 then return .false
      return self~validBitmap(data,7)
    end
    when typ = 63 then return n >= 7
    when typ = 64 | typ = 65 then do
      if n < 3 then return .false
      priority = c2d(left(data,2))
      target = self~readName(data,3)
      if target == .nil then return .false
      offset = target["next"]
      if priority=0 then return offset=n+1 & target["wire"] \== "00"x
      previous=-1
      do while offset <= n
        if offset+3 > n then return .false
        key=c2d(substr(data,offset,2))
        size=c2d(substr(data,offset+2,2))
        if key <= previous | offset+3+size > n then return .false
        /* Validate shape of well-known parameter payloads without interpreting
           application policy. Unknown SvcParamKeys are preserved exactly. */
        if key=0 & (size=0 | size//2<>0) then return .false
        if key=2 & size<>0 then return .false
        if key=3 & size<>2 then return .false
        if key=4 & (size=0 | size//4<>0) then return .false
        if key=6 & (size=0 | size//16<>0) then return .false
        previous=key
        offset+=4+size
      end
      return offset=n+1
    end
    when typ = 104 | typ = 106 then return n = 10
    when typ = 105 | typ = 108 then return n = 6
    when typ = 109 then return n = 8
    when typ = 256 then return n >= 5
    when typ = 257 then do
      if n < 3 then return .false
      tagLength = c2d(substr(data,2,1))
      if tagLength < 1 | tagLength+2 > n then return .false
      return verify(substr(data,3,tagLength),"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789") = 0
    end
    otherwise return .true /* no interpretation or compression of unfamiliar RDATA */
  end
  target = self~readName(data,offset)
  if target == .nil then return .false
  return target["next"] = n+1
::method validBitmap class unguarded
  use strict arg data, offset, allowEmpty=.false
  n=length(data)
  if offset=n+1 then return allowEmpty
  previous=-1
  do while offset <= n
    if offset+1>n then return .false
    window=c2d(substr(data,offset,1)); size=c2d(substr(data,offset+1,1))
    if window<=previous | size<1 | size>32 | offset+1+size>n then return .false
    if substr(data,offset+1+size,1) == "00"x then return .false
    previous=window
    offset+=2+size
  end
  return offset=n+1
::method header class unguarded
  use strict arg id, flags, qd, an, ns, ar
  return id || d2c(flags,2) || d2c(qd,2) || d2c(an,2) || d2c(ns,2) || d2c(ar,2)
::method opt class unguarded
  use strict arg extendedRcode=0, dnssecOK=.false
  /* Advertise 1232-byte UDP receive capacity; no reflected request options. */
  if dnssecOK then return "00002904d0"x || d2c(extendedRcode,1) || "0080000000"x
  return "00002904d0"x || d2c(extendedRcode,1) || "0000000000"x
::method parse class unguarded
  numeric digits 20
  use strict arg packet, detectDNSSEC=.false
  if length(packet) < 12 then return .nil
  q = .directory~new
  q["id"] = left(packet,2)
  flags = c2d(substr(packet,3,2))
  if flags >= 32768 then return .nil /* Never answer a response. */
  q["baseFlags"] = 32768 + ((flags % 256) // 2)*256 + ((flags % 2048) // 16)*2048
  q["code"] = 1
  q["question"] = ""
  q["qd"] = 0
  q["edns"] = .false
  q["badVersion"] = .false
  q["udp"] = 512
  if detectDNSSEC then q["do"] = .false
  if (flags % 2048) <> 0 then do
    q["code"] = 4
    return q
  end
  if c2d(substr(packet,5,2)) <> 1 then return q
  if c2d(substr(packet,7,2)) <> 0 | c2d(substr(packet,9,2)) <> 0 then return q
  additional = c2d(substr(packet,11,2))
  if additional > 1 then return q
  name = self~readName(packet,13)
  if name == .nil then return q
  pos = name["next"]
  if pos+3 > length(packet) then return q
  q["name"] = name
  q["type"] = c2d(substr(packet,pos,2))
  q["class"] = c2d(substr(packet,pos+2,2))
  q["question"] = substr(packet,13,pos+3-12)
  q["qd"] = 1
  pos += 4
  if additional = 0 then do
    if pos <> length(packet)+1 then return q
  end
  else do
    if pos+10 > length(packet) then return q
    if substr(packet,pos,3) \== "000029"x then return q
    advertised = c2d(substr(packet,pos+3,2))
    if c2d(substr(packet,pos+5,1)) <> 0 then return q
    version = c2d(substr(packet,pos+6,1))
    optionLength = c2d(substr(packet,pos+9,2))
    if pos+11+optionLength <> length(packet)+1 then return q
    optPos = pos+11
    do while optPos <= length(packet)
      if optPos+3 > length(packet) then return q
      optPos += 4+c2d(substr(packet,optPos+2,2))
      if optPos > length(packet)+1 then return q
    end
    q["edns"] = .true
    q["badVersion"] = version <> 0
    if detectDNSSEC then q["do"] = c2d(substr(packet,pos+7,1)) >= 128
    q["udp"] = min(1232,max(512,advertised))
  end
  q["code"] = 0
  return q

::requires "DnsTypes.cls"

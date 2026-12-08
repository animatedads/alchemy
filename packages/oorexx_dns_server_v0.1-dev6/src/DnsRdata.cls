/* Typed control-plane encoder. No parsing of text masterfile directives.
   Field arrays preserve spaces and octets in TXT and binary records. */
::class DnsRdata public
::method ipv4 class unguarded
  use strict arg address
  bytes=""
  do i=1 to 4
    if i<4 then do
      if pos(".",address)=0 then return .nil
      parse var address part "." address
    end
    else part=address
    if part="" | length(part)>3 | verify(part,"0123456789")>0 then return .nil
    if part>255 then return .nil
    bytes||=d2c(part+0,1)
  end
  return bytes
::method ipv6 class unguarded
  use strict arg address
  address=translate(address)
  if pos(".",address)>0 then do
    split=lastpos(":",address)
    if split=0 then return .nil
    v4=self~ipv4(substr(address,split+1))
    if v4==.nil then return .nil
    address=left(address,split)||c2x(left(v4,2))||":"||c2x(right(v4,2))
  end
  split=pos("::",address)
  if split=0 then do
    full=self~groups(address)
    if full==.nil then return .nil
    if length(full)<>16 then return .nil
    return full
  end
  if pos("::",address,split+2)>0 | pos(":::",address)>0 then return .nil
  lhs=self~groups(left(address,split-1))
  rhs=self~groups(substr(address,split+2))
  if lhs==.nil | rhs==.nil then return .nil
  if length(lhs)+length(rhs)>=16 then return .nil
  return lhs||copies("00"x,16-length(lhs)-length(rhs))||rhs
::method groups class private unguarded
  use strict arg text
  if text="" then return ""
  if left(text,1)=":" | right(text,1)=":" then return .nil
  bytes=""
  do while text<>""
    parse var text word ":" text
    if word="" | length(word)>4 | verify(word,"0123456789ABCDEF")>0 then return .nil
    bytes||=x2c(right(word,4,"0"))
    if length(bytes)>16 then return .nil
  end
  return bytes
::method uint class private unguarded
  numeric digits 20
  use strict arg value,width
  if value=="" | length(value)>10 | verify(value,"0123456789")>0 then raise syntax 88.900 array("Invalid unsigned field")
  if value>=256**width then raise syntax 88.900 array("Unsigned field out of range")
  return d2c(value+0,width)
::method name class private unguarded
  use strict arg value
  result=.DnsWire~encodeName(value)
  if result==.nil then raise syntax 88.900 array("Absolute DNS name required")
  return result
::method counted class private unguarded
  use strict arg value
  if length(value)>255 then raise syntax 88.900 array("Character-string exceeds 255 octets; supply multiple strings")
  return d2c(length(value),1)||value
::method hex class private unguarded
  use strict arg value
  if length(value)//2<>0 | verify(translate(value),"0123456789ABCDEF")>0 then raise syntax 88.900 array("Invalid binary hex")
  return x2c(value)
::method encode class unguarded
  use strict arg type,fields
  typ=.DnsTypes~code(type)
  if typ==.nil then raise syntax 88.900 array("Unknown type name")
  n=fields~items
  select
    when typ=1 & n=1 then data=self~ipv4(fields[1])
    when typ=28 & n=1 then data=self~ipv6(fields[1])
    when wordpos(typ,"2 3 4 5 7 8 9 12 23 39")>0 & n=1 then data=self~name(fields[1])
    when wordpos(typ,"15 18 21 36 107")>0 & n=2 then data=self~uint(fields[1],2)||self~name(fields[2])
    when wordpos(typ,"14 17 58")>0 & n=2 then data=self~name(fields[1])||self~name(fields[2])
    when typ=6 & n=7 then do
      data=self~name(fields[1])||self~name(fields[2])
      do i=3 to 7
        data||=self~uint(fields[i],4)
      end
    end
    when wordpos(typ,"13 16 19 20 27 99")>0 & n>0 then do
      data=""
      do string over fields
        data||=self~counted(string)
      end
    end
    when typ=33 & n=4 then data=self~uint(fields[1],2)||self~uint(fields[2],2)||self~uint(fields[3],2)||self~name(fields[4])
    when typ=35 & n=6 then do
      data=self~uint(fields[1],2)||self~uint(fields[2],2)
      do i=3 to 5
        data||=self~counted(fields[i])
      end
      data||=self~name(fields[6])
    end
    when typ=257 & n=3 then data=self~uint(fields[1],1)||self~counted(fields[2])||fields[3]
    when typ=256 & n=3 then data=self~uint(fields[1],2)||self~uint(fields[2],2)||fields[3]
    when wordpos(typ,"52 53")>0 & n=4 then data=self~uint(fields[1],1)||self~uint(fields[2],1)||self~uint(fields[3],1)||self~hex(fields[4])
    when typ=44 & n=3 then data=self~uint(fields[1],1)||self~uint(fields[2],1)||self~hex(fields[3])
    when wordpos(typ,"43 59 48 60")>0 & n=4 then data=self~uint(fields[1],2)||self~uint(fields[2],1)||self~uint(fields[3],1)||self~hex(fields[4])
    when wordpos(typ,"64 65")>0 & n>=2 then do
      data=self~uint(fields[1],2)||self~name(fields[2])
      do i=3 to n
        pair=fields[i]
        if pair~items<>2 then raise syntax 88.900 array("SvcParam requires key and raw hex")
        raw=self~hex(pair[2])
        data||=self~uint(pair[1],2)||self~uint(length(raw),2)||raw
      end
    end
    otherwise raise syntax 88.900 array("Use typed fields or encodeOpaque for this RR type")
  end
  if data==.nil then raise syntax 88.900 array("Invalid IP literal")
  if \.DnsWire~validRdata(typ,data) then raise syntax 88.900 array("Invalid RDATA")
  return data
::method encodeOpaque class unguarded
  use strict arg type,hex
  typ=.DnsTypes~code(type)
  if typ==.nil then raise syntax 88.900 array("Unknown RR type")
  data=self~hex(hex)
  if \.DnsWire~validRdata(typ,data) then raise syntax 88.900 array("Invalid RDATA")
  return data
::method record class unguarded
  use strict arg owner,type,ttl,fields
  data=self~encode(type,fields)
  return self~recordWire(owner,type,ttl,data)
::method recordWire class unguarded
  use strict arg owner,type,ttl,data
  numeric digits 20
  typ=.DnsTypes~code(type)
  if typ==.nil then raise syntax 88.900 array("Unknown RR type")
  if .DnsWire~encodeName(owner)==.nil then raise syntax 88.900 array("Invalid owner")
  ignore=self~uint(ttl,4)
  if ttl>2147483647 then raise syntax 88.900 array("TTL too large")
  if \.DnsWire~validRdata(typ,data) then raise syntax 88.900 array("Invalid RDATA")
  hex=c2x(data)
  if hex=="" then hex="-"
  return owner .DnsTypes~mnemonic(typ) ttl hex
::requires "DnsWire.cls"
::requires "DnsTypes.cls"

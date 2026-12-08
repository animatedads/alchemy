/* DNSSEC canonical names separate from the original uppercase lookup keys. */
::class DnsSecNames public
::method lower class unguarded
  use strict arg wire
  return translate(wire,"abcdefghijklmnopqrstuvwxyz","ABCDEFGHIJKLMNOPQRSTUVWXYZ")
::method canonicalData class unguarded
  use strict arg t,r
  select
    when wordpos(t,"2 5 6 12")>0 then start=1
    when t=15 then start=3
    when t=33 then start=7
    otherwise return
  end
  p=.DnsWire~readName(r,start)
  if p==.nil | p["wire"]\==.DnsSecNames~lower(p["wire"]) then raise syntax 88.900 array("Noncanonical signed RDATA")
  if t=6 then do
    p=.DnsWire~readName(r,p["next"])
    if p==.nil | p["wire"]\==.DnsSecNames~lower(p["wire"]) then raise syntax 88.900 array("Noncanonical SOA")
  end
::method order class unguarded
  use strict arg wire
  p=.DnsWire~readName(wire,1)
  if p==.nil then raise syntax 88.900 array("Invalid name")
  k="K"
  do i=p["starts"]~items to 1 by -1
    at=p["starts"][i]
    k ||= c2x(self~lower(substr(wire,at+1,c2d(substr(wire,at,1)))))||"/"
  end
  return k
::method floor class unguarded
  use strict arg array,k
  lo=1; hi=array~items; found=0
  do while lo<=hi
    mid=(lo+hi)%2
    if array[mid]>>k then hi=mid-1
    else do; found=mid;lo=mid+1;end
  end
  return found
::method ringFloor class unguarded
  use strict arg a,k
  i=self~floor(a,k)
  if i=0 then i=a~items
  return a[i]
::method base32hex class unguarded
  use strict arg bytes
  bits=x2b(c2x(bytes))
  out=""
  do i=1 to length(bits) by 5
    out ||= substr("0123456789abcdefghijklmnopqrstuv",x2d(b2x(substr(bits,i,5)))+1,1)
  end
  return out
::method bitmap class unguarded
  use strict arg types
  bits=.table~new
  windows=.set~new
  do t over types
    w=t%256; off=t//256; oct=off%8
    id=w||":"||oct
    if \bits~hasIndex(id) then bits[id]=0
    bits[id]+=2**(7-off//8)
    windows~put(w)
  end
  out=""
  do w=0 to 255
    if \windows~hasIndex(w) then iterate
    block=""
    do j=0 to 31
      id=w||":"||j
      if bits~hasIndex(id) then block ||= d2c(bits[id],1)
      else block ||= "00"x
    end
    do while right(block,1)=="00"x
      block=left(block,length(block)-1)
    end
    out ||= d2c(w,1)||d2c(length(block),1)||block
  end
  return out
/* Flat closest-encloser index (also retains original NSEC predecessor).
   All entries are compile-time names; no query history. */
::class DnsSecIntervals public
::method init
  expose markers bundles
  use strict arg existing,actual
  markers=.array~new; names=.table~new
  do w over existing
    k=.DnsSecNames~order(w)
    names[k]=w;markers~append(k);markers~append(k||"G")
  end
  markers~sort
  stack=.array~new;bundles=.array~new;cover=.nil
  do k over markers
    if right(k,1)=="G" then stack~delete(stack~items)
    else do
      w=names[k];stack~append(w)
      if actual~hasIndex(w) then cover=w
    end
    if stack~items=0 then bundles~append(.nil)
    else bundles~append(.array~of(cover,stack[stack~items]))
  end
::method select unguarded
  expose markers bundles
  use strict arg wire
  i=.DnsSecNames~floor(markers,.DnsSecNames~order(wire))
  if i=0 then return .nil
  b=bundles[i]
  if b==.nil then return .nil
  return b~copy
::requires "DnsWire.cls"

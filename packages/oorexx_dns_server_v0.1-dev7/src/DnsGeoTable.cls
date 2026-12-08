/* Compile a single immutable IPv4/IPv6 interval table, off the query path.
   Longest prefix wins, except BLOCK always wins over descendants. */
::class DnsGeoTable public
::method init
  expose starts policies labels
  numeric digits 45
  use strict arg rows
  starts=.array~new; policies=.array~new; labels=.directory~new
  labels['DEFAULT']=1
  ordered=.array~new; entries=.directory~new
  do row over rows
    parse var row family cidr policy extra
    parse var cidr address '/' width
    policy=translate(policy)
    if extra<>'' | policy='' | length(policy)>64 | verify(policy,'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-')>0 then signal invalid
    if family=='4' then do; raw=.DnsRdata~ipv4(address); bits=32; end
    else if family=='6' then do; raw=.DnsRdata~ipv6(address); bits=128; end
    else signal invalid
    if raw==.nil | width=='' | verify(width,'0123456789')>0 | length(width)>3 then signal invalid
    if width>bits then signal invalid
    if family=='6' & left(raw,12)=='00000000000000000000FFFF'x & width>=96 then signal invalid
    n=c2d(raw); span=2**(bits-width)
    if n//span<>0 then signal invalid
    first=family||':'||c2x(raw)
    last=n+span
    if last=2**bits then stop=family||':Z'
    else stop=family||':'||c2x(d2c(last,bits%8))
    key=first||':'||right(width+0,3,'0')
    if entries~hasIndex(key) then do
      prior=entries[key]
      if prior[3]\==policy then do
        if prior[3]=='BLOCK' | policy=='BLOCK' then prior[3]='BLOCK'
        else signal invalid
      end
    end
    else do
      entries[key]=.array~of(first,stop,policy)
      ordered~append(key)
    end
  end
  ordered~sort
  stack=.array~new
  do family over .array~of('4','6')
    self~boundary(family||':','DEFAULT')
    do key over ordered
      if left(key,1)\==family then iterate
      row=entries[key]; first=row[1]; stop=row[2]; policy=row[3]
      do while stack~items>0
        top=stack[stack~items]
        if top[1]>>first then leave
        stack~delete(stack~items)
        effective='DEFAULT'
        if stack~items>0 then effective=stack[stack~items][2]
        self~boundary(top[1],effective)
      end
      if stack~items>0 then if stack[stack~items][2]=='BLOCK' then policy='BLOCK'
      self~boundary(first,policy)
      stack~append(.array~of(stop,policy))
    end
    do while stack~items>0
      top=stack[stack~items]; stack~delete(stack~items)
      effective='DEFAULT'
      if stack~items>0 then effective=stack[stack~items][2]
      self~boundary(top[1],effective)
    end
  end
  do tag over policies
    if tag\=='BLOCK' then labels[tag]=1
  end
  return
invalid:
  raise syntax 88.900 array('Invalid or conflicting source prefix')
::method boundary private
  expose starts policies
  use strict arg key,policy
  n=starts~items
  if n>0 then do
    if starts[n]==key then do; policies[n]=policy; return; end
    if policies[n]==policy & left(starts[n],1)==left(key,1) then return
  end
  starts~append(key); policies~append(policy)
::method lookup unguarded
  use strict arg family,address
  if family=='4' then raw=.DnsRdata~ipv4(address)
  else if family=='6' then raw=.DnsRdata~ipv6(address)
  else return .nil
  if raw==.nil then return .nil
  if family=='6' & left(raw,12)=='00000000000000000000FFFF'x then do; family='4'; raw=right(raw,4); end
  return self~lookupRaw(family,raw)
::method lookupRaw unguarded
  expose starts policies
  use strict arg family,raw
  if family=='6' & length(raw)=16 then do
    if left(raw,12)=='00000000000000000000FFFF'x then do; family='4'; raw=right(raw,4); end
  end
  else if family\=='4' | length(raw)<>4 then return .nil
  key=family||':'||c2x(raw)
  lo=1; hi=starts~items
  do while lo<=hi
    mid=(lo+hi)%2
    if starts[mid]>>key then hi=mid-1
    else lo=mid+1
  end
  if hi<1 then return .nil
  return policies[hi]
::method labels unguarded
  expose labels
  return labels~copy
::method count unguarded
  expose starts
  return starts~items
::requires 'DnsRdata.cls'

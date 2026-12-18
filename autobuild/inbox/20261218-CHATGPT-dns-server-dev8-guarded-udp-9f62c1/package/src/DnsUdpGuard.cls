/* Architecture: Tom Dyer. Implementation and documentation: ChatGPT.
   Bounded outbound UDP policy. Worker-local, never on the TCP query path.
   Time and source literal must come from the receiving transport, not DNS.
   No per-name or per-query state; no storage/LDAP or name resolution. */
::class DnsUdpGuard public
::method init
  expose slots slotCount globalBucket prefixRate prefixBurst maxRatio allowed dropped truncated invalid cachedFamily cachedAddress cachedSlot
  numeric digits 20
  use strict arg prefixRateArg=256,prefixBurstArg=512,globalRateArg=4096,globalBurstArg=8192,slotCountArg=1024,maxRatioArg=8
  do value over .array~of(prefixRateArg,prefixBurstArg,globalRateArg,globalBurstArg,slotCountArg,maxRatioArg)
    if \datatype(value,"W") then raise syntax 88.900 array("Guard configuration must contain whole numbers")
    if value<1 | value>100000000 then raise syntax 88.900 array("Guard value outside bounded range")
  end
  if slotCountArg>65536 then raise syntax 88.900 array("Maximum 65536 rate slots")
  prefixRate=prefixRateArg
  prefixBurst=prefixBurstArg
  maxRatio=maxRatioArg
  slotCount=slotCountArg
  slots=.array~new(slotCount)
  globalBucket=.DnsCreditBucket~new(globalRateArg,globalBurstArg)
  allowed=0; dropped=0; truncated=0; invalid=0
  cachedFamily=""; cachedAddress=""; cachedSlot=0
::method prefixKey class unguarded
  use strict arg family,address
  select
    when family=="4" then do
      raw=.DnsRdata~ipv4(address)
      if raw==.nil then return .nil
      return "4"||left(raw,3)
    end
    when family=="6" then do
      raw=.DnsRdata~ipv6(address)
      if raw==.nil then return .nil
      /* IPv4 mapped addresses cannot bypass IPv4 prefix accounting. */
      if left(raw,12)=="00000000000000000000FFFF"x then return "4"||substr(raw,13,3)
      return "6"||left(raw,8)
    end
    otherwise return .nil
  end
::method slotFor private
  expose slotCount
  use strict arg key
  slot=0
  do i=1 to length(key)
    slot=(slot*131+c2d(substr(key,i,1)))//slotCount
  end
  return slot+1
::method filter
  expose slots globalBucket prefixRate prefixBurst maxRatio allowed dropped truncated invalid cachedFamily cachedAddress cachedSlot
  numeric digits 20
  use strict arg family,address,packet,response,now
  /* .nil is engine drop, not a response-rate event. */
  if response==.nil then return .nil
  if length(packet)<12 | length(response)<12 | length(response)>1232 then do
    invalid+=1
    return .nil
  end
  if \datatype(now,"N") then do; invalid+=1; return .nil; end
  if now<0 then do; invalid+=1; return .nil; end
  /* One fixed last-peer cache, useful for bursts from the same resolver.
     This is only a derived slot number, never tokens or mutable authority. */
  if cachedSlot>0 & family==cachedFamily & address==cachedAddress then slot=cachedSlot
  else do
    key=.DnsUdpGuard~prefixKey(family,address)
    if key==.nil then do; invalid+=1; return .nil; end
    slot=self~slotFor(key)
    cachedFamily=family; cachedAddress=address; cachedSlot=slot
  end
  shrunk=.false
  if length(response)>length(packet)*maxRatio then do
    response=self~retryResponse(packet,response)
    if response==.nil then do; invalid+=1; return .nil; end
    if length(response)>length(packet)*maxRatio then do; invalid+=1; return .nil; end
    shrunk=.true
  end
  /* One credit per started 128 wire octets; even a small answer costs one.
     A fixed-slot prefix hash does NOT evict on collisions: colliding sources
     share a budget. Prefix rotation cannot reset a slot. The global budget
     independently bounds aggregate reflected packet count and payload bytes. */
  cost=(length(response)+127)%128
  if \globalBucket~ready(now,cost) then do; dropped+=1; return .nil; end
  bucket=slots[slot]
  if bucket==.nil then do
    bucket=.DnsCreditBucket~new(prefixRate,prefixBurst)
    slots[slot]=bucket
  end
  if \bucket~charge(now,cost) then do; dropped+=1; return .nil; end
  globalBucket~debit(cost)
  allowed+=1
  if shrunk then truncated+=1
  return response
::method retryResponse private
  /* Only the exceptional amplification path parses the question again.
     TC = 1, zero answer/authority, same question, flags and standard OPT.
     Never emit partial RRs or reflect EDNS options. */
  use strict arg packet,response
  q=.DnsWire~parse(packet)
  if q==.nil then return .nil
  if q["code"]<>0 | q["badVersion"] then return .nil
  if q["qd"]<>1 then return .nil
  if left(packet,2)\==left(response,2) then return .nil
  flags=c2d(substr(response,3,2))
  if flags<32768 then return .nil
  if (flags%512)//2=0 then flags+=512
  opt=""; additional=0
  if q["edns"] then do; opt=.DnsWire~opt(); additional=1; end
  return .DnsWire~header(q["id"],flags,1,0,0,additional)||q["question"]||opt
::method stats
  expose slots slotCount allowed dropped truncated invalid
  /* Caller cannot modify accounting state. Counters are emitted-policy
     decisions, not kernel-delivery confirmations. */
  return .array~of(allowed,dropped,truncated,invalid,slots~items,slotCount)

::class DnsCreditBucket
::method init
  expose rate burst tokens last
  use strict arg rateArg,burstArg
  rate=rateArg; burst=burstArg; tokens=burst; last=.nil
::method ready unguarded
  expose rate burst tokens last
  numeric digits 20
  use strict arg now,cost
  if last==.nil then last=now
  if now<last then return .false
  if now>last then do
    tokens=min(burst,tokens+(now-last)*rate)
    last=now
  end
  return tokens>=cost
::method charge unguarded
  expose tokens
  numeric digits 20
  use strict arg now,cost
  if \self~ready(now,cost) then return .false
  tokens-=cost
  return .true
::method debit unguarded
  expose tokens
  numeric digits 20
  use strict arg cost
  tokens-=cost
::requires "DnsRdata.cls"

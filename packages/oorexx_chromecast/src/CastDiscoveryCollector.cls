/* Short-window DNS-SD record collector.  Socket Provider owns I/O and multicast
   lifetime; this class accumulates separate mDNS answers for one discovery turn.
   TTL ageing across turns is deliberately not claimed. */
::class CastDiscoveryCollector public
::method init
  expose records
  records=.directory~new
::method reset
  expose records
  records=.directory~new
::method ingestPacket
  use strict arg packet
  return self~ingestMessage(.MdnsCodec~decode(packet))
::method ingestMessage
  expose records
  use strict arg message
  do r over message~allRecords
    name=lower(r~name)
    select
      when r~type=.MdnsRecordType~PTR then key=name||':PTR:'||lower(r~data)
      when r~type=.MdnsRecordType~A then key=name||':A:'||c2x(r~raw)
      when r~type=.MdnsRecordType~AAAA then key=name||':AAAA:'||c2x(r~raw)
      when r~type=.MdnsRecordType~SRV then key=name||':SRV'
      when r~type=.MdnsRecordType~TXT then key=name||':TXT'
      otherwise iterate
    end
    if r~ttl=0 then do
      if records~hasIndex(key) then records~remove(key)
    end
    else records[key]=r
  end
  return self~services
::method services
  expose records
  all=.array~new
  do key over records~allIndexes
    all~append(records[key])
  end
  empty=.array~new
  message=.MdnsMessage~new(0,0,empty,all,empty,empty)
  return .CastDiscovery~servicesFromMessage(message)
::method recordCount
  expose records
  return records~items
::requires 'CastDiscovery.cls'

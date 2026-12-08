/* Compiled flat zone. After construction no public mutation or backing-store access. */
::class DnsSnapshot public
::method init
  expose zone rrsets owners counts negative riskReport
  numeric digits 20
  use strict arg zoneName, lines, recordLab=.false
  zoneWire = .DnsWire~encodeName(zoneName)
  if zoneWire == .nil | zoneWire == "00"x then raise syntax 88.900 array("Invalid non-root zone")
  zone = .DnsWire~readName(zoneWire,1)
  rrsets = .directory~new
  owners = .directory~new
  counts = .directory~new
  ttls = .directory~new
  seen = .directory~new
  zoneKey = c2x(zoneWire)
  soaData = .nil
  if lines~items > 100000 then raise syntax 88.900 array("Lab record limit exceeded")
  do line over lines
    if strip(line) == "" then iterate
    if left(strip(line),1) == "#" then iterate
    if words(line) <> 4 then raise syntax 88.900 array("Expected owner type TTL wire-hex")
    parse var line ownerText typ ttl hexData .
    owner = .DnsWire~encodeName(ownerText)
    if owner == .nil then raise syntax 88.900 array("Invalid owner" ownerText)
    parsed = .DnsWire~readName(owner,1)
    if \.DnsWire~inZone(parsed,zone) then raise syntax 88.900 array("Owner outside zone" ownerText)
    typ = .DnsTypes~code(typ)
    if typ == .nil | verify(ttl,"0123456789") > 0 then raise syntax 88.900 array("Invalid type or TTL")
    if \.DnsTypes~dataType(typ) then raise syntax 88.900 array("Not a DATA RR type" typ)
    if \recordLab & .DnsTypes~specialSemantics(typ) then raise syntax 88.900 array("Zone feature requires dedicated qualification" typ)
    if typ < 1 | typ > 65535 | ttl < 0 | ttl > 2147483647 then raise syntax 88.900 array("Invalid type or TTL")
    typ = typ+0
    ttl = ttl+0
    if hexData == "-" then rdata = ""
    else do
      if length(hexData) // 2 <> 0 | verify(translate(hexData),"0123456789ABCDEF") > 0 then raise syntax 88.900 array("Invalid RDATA hex")
      if length(hexData) > 128000 then raise syntax 88.900 array("RDATA cannot fit lab TCP message")
      rdata = x2c(hexData)
    end
    if \.DnsWire~validRdata(typ,rdata) then raise syntax 88.900 array("Malformed or unsupported RDATA" typ)
    key = c2x(owner)
    if typ = 6 | typ = 2 then do
      if key \== zoneKey then raise syntax 88.900 array("Child delegation/SOA unsupported")
    end
    if typ = 5 & key == zoneKey then raise syntax 88.900 array("Zone apex CNAME prohibited")
    setKey = key || ":" || typ
    if \rrsets~hasIndex(setKey) then do
      rrsets[setKey] = ""
      counts[setKey] = 0
      ttls[setKey] = ttl
    end
    if ttls[setKey] <> ttl then raise syntax 88.900 array("Mixed RRset TTL")
    uniqueKey = setKey || ":" || c2x(rdata)
    if seen~hasIndex(uniqueKey) then raise syntax 88.900 array("Duplicate RR")
    seen[uniqueKey] = .true
    /* The names below the apex are recorded on the control path, including
       empty non-terminals. Query handling never constructs this ancestry. */
    do i = 1 to parsed["starts"]~items-zone["starts"]~items+1
      owners[c2x(substr(owner,parsed["starts"][i]))] = .true
    end
    if typ = 5 & counts[setKey] > 0 then raise syntax 88.900 array("Multiple CNAME values")
    if typ = 6 then do
      if soaData <> .nil then raise syntax 88.900 array("Multiple SOA values")
      soaData = rdata
      negative = .DnsWire~rr(owner,6,min(ttl,c2d(right(rdata,4))),rdata)
    end
    rrsets[setKey] = rrsets[setKey] || .DnsWire~rr(owner,typ,ttl,rdata)
    counts[setKey] = counts[setKey] + 1
    if length(rrsets[setKey]) > 64000 then raise syntax 88.900 array("RRset exceeds lab TCP limit")
  end
  if soaData == .nil | \rrsets~hasIndex(zoneKey || ":2") then raise syntax 88.900 array("Apex SOA and NS required")
  do setKey over rrsets~allIndexes
    parse var setKey ownerKey ":" typ
    if typ <> 5 & rrsets~hasIndex(ownerKey || ":5") then raise syntax 88.900 array("CNAME coexists with other data")
  end
  /* Compute conservative wire-payload amplification bounds only at compile
     time. All possible ordinary RRset responses and the negative SOA are
     bounded; no per-query audit and no scan of the zone at query time. */
  riskReport = .array~of(.array~of("UDP512","BASELINE","-",12,12), -
                        .array~of("UDP1232","BASELINE","-",12,12), -
                        .array~of("TCP","BASELINE","-",12,12))
  do setKey over rrsets~allIndexes
    parse var setKey ownerKey ":" typ
    self~considerRisk(riskReport,"RRSET",setKey,16+(length(ownerKey)%2),length(rrsets[setKey]))
  end
  /* The apex provides the shortest possible in-zone question. This is a
     conservative bound for negative NODATA and NXDOMAIN answers. */
  self~considerRisk(riskReport,"NEGATIVE_BOUND",zoneKey,16+length(zoneWire),length(negative))
::method considerRisk private
  numeric digits 20
  use strict arg report,kind,key,questionBytes,payloadBytes
  do i=1 to 3
    extra = 0
    cap = 512
    if i=2 then do; extra = 11; cap=1232; end
    if i=3 then cap=65535
    request = questionBytes+extra
    response = request+payloadBytes
    /* Oversize UDP responses omit the whole RRset. EDNS OPT is retained. */
    if response>cap then response=request
    prior=report[i]
    if response*prior[4]>prior[5]*request then report[i]=.array~of(prior[1],kind,key,request,response)
  end
::method amplification unguarded
  expose riskReport
  /* Never return a reference into the immutable snapshot. Each row is:
     mode, cause, source key, minimum request bytes, maximum reply bytes. */
  out=.array~new
  do row over riskReport
    out~append(row~copy)
  end
  return out
::method answer unguarded
  expose zone rrsets owners counts negative
  use strict arg packet, tcp=.false
  q = .DnsWire~parse(packet)
  if q == .nil then return .nil
  flags = q["baseFlags"]
  ans = ""
  authority = ""
  anCount = 0
  nsCount = 0
  opt = ""
  arCount = 0
  code = q["code"]
  if q["edns"] then do
    arCount = 1
    if q["badVersion"] then opt = .DnsWire~opt(1)
    else opt = .DnsWire~opt()
  end
  if code = 0 & \q["badVersion"] then do
    typ = q["type"]
    select
      when q["class"] <> 1 then code = 5
      when \.DnsTypes~dataType(typ) then code = 5
      when \.DnsWire~inZone(q["name"],zone) then code = 5
      otherwise do
        flags += 1024
        key = c2x(q["name"]["key"])
        setKey = key || ":" || typ
        if \rrsets~hasIndex(setKey) & rrsets~hasIndex(key || ":5") then setKey = key || ":5"
        if rrsets~hasIndex(setKey) then do
          ans = rrsets[setKey]
          anCount = counts[setKey]
        end
        else do
          if \owners~hasIndex(key) then code = 3
          authority = negative
          nsCount = 1
        end
      end
    end
  end
  question = q["question"]
  limit = 65535
  if \tcp then limit = q["udp"]
  if length(question)+length(ans)+length(authority)+length(opt)+12 > limit then do
    /* Whole RRsets are omitted. Never emit a partial RR. TCP can retry. */
    flags += 512
    ans = ""; authority = ""
    anCount = 0; nsCount = 0
  end
  return .DnsWire~header(q["id"],flags+code,q["qd"],anCount,nsCount,arCount) || question || ans || authority || opt

::requires "DnsWire.cls"

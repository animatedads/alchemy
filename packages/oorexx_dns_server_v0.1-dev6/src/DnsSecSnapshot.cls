/* Signed leaf-zone candidate. No signing key or query-time verification.
   crypto: injected P256 verifier and NSEC3 SHA-1 adapter; clock bounds
   supplied by trusted controller. This profile accepts one pinned CSK. */
::class DnsSecSnapshot public
::method init
  expose zone mode data signed ordinarySig negative proof exact wild intervals hashKeys hashMap crypto expiry riskReport
  numeric digits 20
  use strict arg zoneName, lines, mode, trustKey, crypto, nowLower, nowUpper
  if mode<>"NSEC" & mode<>"NSEC3" then raise syntax 88.900 array("DNSSEC proof mode")
  if crypto==.nil | nowLower>nowUpper | nowLower<0 | nowUpper>=4294967296 then raise syntax 88.900 array("Invalid trusted clock/crypto")
  zoneWire=.DnsWire~encodeName(zoneName)
  if zoneWire==.nil | zoneWire=="00"x then raise syntax 88.900 array("Invalid signed zone")
  zoneWire=.DnsSecNames~lower(zoneWire)
  zone=.DnsWire~readName(zoneWire,1)
  actual=.set~new;existing=.set~new;types=.table~new;sets=.table~new;ttls=.table~new;sigs=.table~new
  ordinary=.array~new; proof=.table~new; data=.table~new;signed=.table~new;ordinarySig=.table~new
  if lines~items>100000 then raise syntax 88.900 array("Signed zone too large")
  do line over lines
    if strip(line)=="" then iterate
    if words(line)<>4 then raise syntax 88.900 array("Malformed signed line")
    parse var line name t ttl hex .
    t=.DnsTypes~code(t)
    w=.DnsWire~encodeName(name)
    if w==.nil | t==.nil then raise syntax 88.900 array("Invalid signed owner/type")
    w=.DnsSecNames~lower(w); parsed=.DnsWire~readName(w,1)
    if \.DnsWire~inZone(parsed,zone) then raise syntax 88.900 array("Outside signed zone")
    if \datatype(ttl,"W") then raise syntax 88.900 array("Invalid TTL")
    if ttl<0 | ttl>2147483647 then raise syntax 88.900 array("Invalid TTL")
    if hex="-" then r=""
    else do
      if length(hex)//2<>0 | verify(translate(hex),"0123456789ABCDEF")<>0 then raise syntax 88.900 array("Signed hex")
      r=x2c(hex)
    end
    if \.DnsWire~validRdata(t,r) then raise syntax 88.900 array("Malformed signed RDATA")
    if t=46 then do
      k=w||":"||c2d(left(r,2))
      if sigs~hasIndex(k) then raise syntax 88.900 array("Only one signature per covered RRset in profile")
      sigs[k]=.array~of(ttl+0,r)
      iterate
    end
    if t=48 | t=51 then do
      if w\==zoneWire then raise syntax 88.900 array("Apex-only DNSSEC data")
    end
    else if t<>47 & t<>50 then do
      /* Explicit qualified ordinary RR profile; unsigned compiler retains its broader registry. */
      if wordpos(t,"1 2 5 6 12 13 15 16 28 33 44 52 53 257")=0 then raise syntax 88.900 array("Unsupported signed RR profile" t)
      .DnsSecNames~canonicalData(t,r)
      ordinary~append(line)
    end
    if (t=47 & mode<>"NSEC") | (t=50 & mode<>"NSEC3") | (t=51 & mode<>"NSEC3") then raise syntax 88.900 array("Mixed denial mode")
    k=w||":"||t
    if \sets~hasIndex(k) then do; sets[k]=.array~new;ttls[k]=ttl+0;end
    if ttls[k]<>ttl then raise syntax 88.900 array("Mixed TTL")
    do prior over sets[k]; if prior==r then raise syntax 88.900 array("Duplicate RR");end
    sets[k]~append(r)
    if t<>47 & t<>50 then do
      actual~put(w)
      if \types~hasIndex(w) then types[w]=.set~new
      types[w]~put(t);types[w]~put(46)
      do i=1 to parsed["starts"]~items-zone["starts"]~items+1
        existing~put(substr(w,parsed["starts"][i]))
      end
    end
  end
  /* Reuse established ordinary zone invariants, no signed metadata in CNAME test. */
  validated=.DnsSnapshot~new(zoneName,ordinary)
  dk=zoneWire||":48"
  if \sets~hasIndex(dk) then raise syntax 88.900 array("Missing DNSKEY")
  if sets[dk]~items<>1 then raise syntax 88.900 array("Single CSK profile")
  key=sets[dk][1]
  if key\==trustKey | length(key)<>68 | left(key,4)\=="0101030d"x then raise syntax 88.900 array("Untrusted CSK")
  keyTag=self~keytag(key)
  expiry=4294967295
  maxBytes=0
  do k over sets~allIndexes
    /* The wire name is self-delimiting, even if an octet contains a colon. */
    pn=.DnsWire~readName(k,1);w=pn["wire"];t=substr(k,pn["next"]+1)+0
    if \sigs~hasIndex(k) then raise syntax 88.900 array("Unsigned RRset")
    s=sigs[k][2];ttl=ttls[k]
    signer=.DnsWire~readName(s,19)
    if signer==.nil then raise syntax 88.900 array("Bad signer")
    if signer["wire"]\==zoneWire | length(s)-signer["next"]+1<>64 then raise syntax 88.900 array("Signer or signature size")
    if c2d(substr(s,3,1))<>13 | c2d(substr(s,4,1))<>pn["starts"]~items | c2d(substr(s,5,4))<>ttl | sigs[k][1]<>ttl | c2d(substr(s,17,2))<>keyTag then raise syntax 88.900 array("RRSIG fields")
    exp=c2d(substr(s,9,4)); inc=c2d(substr(s,13,4))
    /* Bound profile to non-wrap 32-bit era, fail closed on uncertainty. */
    if inc>nowLower | exp<=nowUpper+ttl | exp<=inc | exp-inc>=2147483648 then raise syntax 88.900 array("Signature validity/TTL margin")
    expiry=min(exp-ttl,expiry)
    rs=sets[k];rs~sort
    bytes=""
    do r over rs;bytes||=.DnsWire~rr(w,t,ttl,r);end
    material=left(s,signer["next"]-1)||bytes
    if \crypto~verifyP256(substr(key,5),material,right(s,64)) then raise syntax 88.900 array("Bad DNSSEC signature")
    sigBytes=.DnsWire~rr(w,46,ttl,s)
    data[k]=.array~of(bytes,rs~items)
    signed[k]=.array~of(bytes||sigBytes,rs~items+1)
    if t<>50 then do
      if \ordinarySig~hasIndex(w) then ordinarySig[w]=.array~of("",0)
      ordinarySig[w][1] ||= sigBytes;ordinarySig[w][2]+=1
    end
    maxBytes=max(maxBytes,length(signed[k][1]))
  end
  if sigs~items<>sets~items then raise syntax 88.900 array("Orphan signature")
  /* Pinned snapshot validity horizon is consumed by trusted controller. */
  soa=sets[zoneWire||":6"][1]
  negTTL=min(ttls[zoneWire||":6"],c2d(right(soa,4)))
  negative=.DnsWire~rr(zoneWire,6,negTTL,soa)
  negSigned=negative||.DnsWire~rr(zoneWire,46,negTTL,sigs[zoneWire||":6"][2])
  negative=.array~of(negative,negSigned)
  intervals=.DnsSecIntervals~new(existing,actual)
  exact=.table~new;wild=.table~new;hashKeys=.array~new;hashMap=.table~new
  maxProof=0
  if mode="NSEC" then do
    orders=.array~new;orderNames=.table~new
    do w over actual
      order=.DnsSecNames~order(w);orders~append(order);orderNames[order]=w
    end
    orders~sort
    do i=1 to orders~items
      w=orderNames[orders[i]];next=orderNames[orders[i//orders~items+1]]
      k=w||":47";types[w]~put(47)
      expected=next||.DnsSecNames~bitmap(types[w])
      self~verifyProof(sets,ttls,k,expected,negTTL)
      proof[w]=signed[k];maxProof=max(maxProof,length(proof[w][1]))
    end
    do w over existing
      exact[w]=orderNames[.DnsSecNames~ringFloor(orders,.DnsSecNames~order(w))]
      wild[w]=orderNames[.DnsSecNames~ringFloor(orders,.DnsSecNames~order("012a"x||w))]
    end
  end
  else do
    pk=zoneWire||":51"
    if \sets~hasIndex(pk) then raise syntax 88.900 array("Missing NSEC3PARAM")
    if sets[pk]~items<>1 | sets[pk][1]\=="0100000000"x then raise syntax 88.900 array("NSEC3 policy: SHA1 no salt/iterations/opt-out")
    do w over existing
      h=self~hash(w)
      if h==.nil then raise syntax 88.900 array("NSEC3 hash provider failure")
      if hashMap~hasIndex(h) then raise syntax 88.900 array("NSEC3 collision")
      hashMap[h]=w;hashKeys~append(h);exact[w]=h
    end
    hashKeys~sort
    do i=1 to hashKeys~items
      h=hashKeys[i];w=hashMap[h]
      next=hashKeys[i//hashKeys~items+1]
      hashed="20"x||.DnsSecNames~base32hex(x2c(substr(h,2)))||zoneWire
      k=hashed||":50"
      if actual~hasIndex(hashed) then raise syntax 88.900 array("NSEC3 synthetic owner collision")
      bm=""
      if types~hasIndex(w) then bm=.DnsSecNames~bitmap(types[w])
      expected="010000000014"x||x2c(substr(next,2))||bm
      self~verifyProof(sets,ttls,k,expected,negTTL)
      proof[h]=signed[k];maxProof=max(maxProof,length(proof[h][1]))
    end
    do w over existing
      h=self~hash("012a"x||w)
      if h==.nil then raise syntax 88.900 array("NSEC3 hash provider failure")
      if hashMap~hasIndex(h) then raise syntax 88.900 array("Wildcard hash collision")
      wild[w]=.DnsSecNames~ringFloor(hashKeys,h)
    end
  end
  /* Reject extra denial records outside the complete expected chain. */
  proofs=0
  do k over sets~allIndexes
    p=.DnsWire~readName(k,1);t=substr(k,p["next"]+1)+0
    if t=47 | t=50 then proofs+=1
  end
  if proofs<>proof~items then raise syntax 88.900 array("Unexpected denial RR")
  do w over ordinarySig~allIndexes;maxBytes=max(maxBytes,length(ordinarySig[w][1]));end
  maxBytes=max(maxBytes,length(negSigned)+3*maxProof)
  if maxBytes>65252 then raise syntax 88.900 array("Signed response exceeds bounded TCP profile")
  riskReport=.array~new
  do modeName over .array~of("UDP512","UDP1232","TCP")
    cap=65535;extra=0
    if modeName="UDP512" then cap=512
    if modeName="UDP1232" then do;cap=1232;extra=11;end
    qbytes=16+length(zoneWire)+extra
    riskReport~append(.array~of(modeName,"SIGNED_CONSERVATIVE","-",qbytes,min(cap,qbytes+maxBytes)))
  end
::method expiry unguarded
  expose expiry
  return expiry
::method amplification unguarded
  expose riskReport
  result=.array~new
  do r over riskReport;result~append(r~copy);end
  return result
::method verifyProof private
  use strict arg sets,ttls,k,expected,ttl
  if \sets~hasIndex(k) then raise syntax 88.900 array("Missing denial RR")
  if sets[k]~items<>1 | sets[k][1]\==expected | ttls[k]<>ttl then raise syntax 88.900 array("Invalid denial chain/bitmap/TTL")
::method keytag private
  use strict arg key
  n=0
  do i=1 to length(key)
    b=c2d(substr(key,i,1));if i//2=1 then b=b*256
    n+=b
  end
  return (n+n%65536)//65536
::method hash private unguarded
  expose crypto
  use strict arg w
  signal on syntax name hashFailed
  h=crypto~sha1(w)
  if h==.nil | length(h)<>20 then return .nil
  return "H"||c2x(h)
hashFailed:
  return .nil
::method answer unguarded
  expose zone mode data signed ordinarySig negative proof exact wild intervals hashKeys hashMap
  use strict arg packet,tcp=.false
  q=.DnsWire~parse(packet,.true)
  if q==.nil then return .nil
  flags=q["baseFlags"];code=q["code"];opt="";ar=0;an=0;ns=0;ans="";auth=""
  doFlag=q["do"]
  if q["edns"] then do
    ar=1
    opt=.DnsWire~opt(q["badVersion"]+0,doFlag)
  end
  if code=0 & \q["badVersion"] then do
    t=q["type"]
    if q["class"]<>1 | \.DnsTypes~dataType(t) | \.DnsWire~inZone(q["name"],zone) then code=5
    else do
      flags+=1024
      w=.DnsSecNames~lower(q["name"]["wire"])
      k=w||":"||t
      if t=46 & ordinarySig~hasIndex(w) then do
        ans=ordinarySig[w][1];an=ordinarySig[w][2]
      end
      else do
        /* RFC5155: hashed-owner NSEC3/RRSIG are not directly served. */
        if t=50 then k=""
        if \data~hasIndex(k) & data~hasIndex(w||":5") then k=w||":5"
        if data~hasIndex(k) then do
          if doFlag then a=signed[k]
          else a=data[k]
          ans=a[1];an=a[2]
        end
        else do
          if \exact~hasIndex(w) then code=3
          auth=negative[1];ns=1
          if doFlag then do
            auth=negative[2];ns=2
            ids=.set~new
            if code=0 then ids~put(exact[w])
            else do
              b=intervals~select(w)
              if b==.nil then return .nil
              ce=b[2]
              ids~put(wild[ce])
              if mode="NSEC" then ids~put(b[1])
              else do
                ids~put(exact[ce])
                /* Next closer is one label longer than the known enclosing name.
                   Only that unknown name and (if different) QNAME are hashed. */
                p=q["name"];cep=.DnsWire~readName(ce,1)
                idx=p["starts"]~items-cep["starts"]~items
                nc=substr(w,p["starts"][idx])
                h=self~hash(nc)
                if h==.nil then code=2
                else if hashMap~hasIndex(h) then code=2
                if code<>2 & nc\==w then do
                  qh=self~hash(w)
                  if qh==.nil then code=2
                  else if hashMap~hasIndex(qh) then code=2
                end
                if code<>2 then ids~put(.DnsSecNames~ringFloor(hashKeys,h))
              end
            end
            if code=2 then do;auth="";ns=0;flags-=1024;end
            else do id over ids
              a=proof[id];auth||=a[1];ns+=a[2]
            end
          end
        end
      end
    end
  end
  question=q["question"];limit=65535
  if \tcp then limit=q["udp"]
  if 12+length(question)+length(ans)+length(auth)+length(opt)>limit then do
    flags+=512;ans="";auth="";an=0;ns=0
  end
  return .DnsWire~header(q["id"],flags+code,q["qd"],an,ns,ar)||question||ans||auth||opt
::requires "DnsSecNames.cls"
::requires "DnsSnapshot.cls"

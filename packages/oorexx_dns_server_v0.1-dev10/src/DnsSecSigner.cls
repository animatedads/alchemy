/* Offline zone compiler. No private material in Rexx. Inject a write-authorized
   signer with an opaque key capability, plus approved crypto verifier/hash.
   This class does not grant authority to sign. Output must be committed via
   existing Auth/epoch/durable generation controls, never directly published. */
::class DnsSecSigner public
::method init
  expose signer crypto
  use strict arg signer,crypto
  if signer==.nil | crypto==.nil then raise syntax 88.900 array("Authorized signing capability required")
::method build
  expose signer crypto
  numeric digits 20
  use strict arg zoneName,ordinary,mode,inception,expiration,nowLower,nowUpper,previous=.nil,lease=.nil
  if lease<>.nil then if lease~stillLeased\==.true then return .nil
  if mode<>"NSEC" & mode<>"NSEC3" then raise syntax 88.900 array("Invalid signing mode")
  validated=.DnsSnapshot~new(zoneName,ordinary)
  zoneWire=.DnsSecNames~lower(.DnsWire~encodeName(zoneName))
  zone=.DnsWire~readName(zoneWire,1)
  key=signer~publicKey
  if length(key)<>68 | left(key,4)\=="0101030d"x then raise syntax 88.900 array("Signer CSK profile")
  if inception>nowLower | expiration<=nowUpper | expiration>=4294967296 | inception<0 | expiration-inception>=2147483648 then raise syntax 88.900 array("Signature window")
  tag=self~keytag(key)
  sets=.table~new;types=.table~new;ttls=.table~new;names=.table~new;existing=.set~new
  do line over ordinary
    line=strip(line)
    if line="" | left(line,1)="#" then iterate
    parse var line n t ttl hx .
    t=.DnsTypes~code(t)
    w=.DnsSecNames~lower(.DnsWire~encodeName(n))
    if hx="-" then r=""
    else r=x2c(hx)
    if wordpos(t,"1 2 5 6 12 13 15 16 28 33 44 52 53 257")=0 then raise syntax 88.900 array("Unsupported signed RR profile")
    .DnsSecNames~canonicalData(t,r)
    if expiration<=nowUpper+ttl then raise syntax 88.900 array("Signature window shorter than TTL")
    self~add(sets,ttls,types,names,w,n,t,ttl,r)
  end
  self~add(sets,ttls,types,names,zoneWire,zoneName,48,ttls[zoneWire||":6"],key)
  if mode="NSEC3" then self~add(sets,ttls,types,names,zoneWire,zoneName,51,ttls[zoneWire||":6"],"0100000000"x)
  actual=types~allIndexes
  do w over actual
    p=.DnsWire~readName(w,1)
    do i=1 to p["starts"]~items-zone["starts"]~items+1
      existing~put(substr(w,p["starts"][i]))
    end
  end
  negTTL=min(ttls[zoneWire||":6"],c2d(right(sets[zoneWire||":6"][1],4)))
  sorted=.array~new;mapping=.table~new
  if mode="NSEC" then do
    do w over actual
      k=.DnsSecNames~order(w);sorted~append(k);mapping[k]=w
    end
    sorted~sort
    do i=1 to sorted~items
      w=mapping[sorted[i]]
      nxt=mapping[sorted[i//sorted~items+1]]
      ts=types[w]~copy;ts~put(47)
      self~add(sets,ttls,types,names,w,names[w],47,negTTL,nxt||.DnsSecNames~bitmap(ts))
    end
  end
  else do
    do w over existing
      if lease<>.nil then if lease~stillLeased\==.true then return .nil
      h=crypto~sha1(w)
      if length(h)<>20 then raise syntax 88.900 array("Hash provider failure")
      k="H"||c2x(h)
      if mapping~hasIndex(k) then raise syntax 88.900 array("NSEC3 hash collision")
      mapping[k]=w;sorted~append(k)
    end
    sorted~sort
    do i=1 to sorted~items
      k=sorted[i];w=mapping[k];next=sorted[i//sorted~items+1]
      name=.DnsSecNames~base32hex(x2c(substr(k,2)))||"."||zoneName
      hw=.DnsSecNames~lower(.DnsWire~encodeName(name))
      if types~hasIndex(hw) then raise syntax 88.900 array("NSEC3 synthetic owner collision")
      bm=""
      if types~hasIndex(w) then bm=.DnsSecNames~bitmap(types[w])
      self~add(sets,ttls,types,names,hw,name,50,negTTL,"010000000014"x||x2c(substr(next,2))||bm)
    end
  end
  /* Reuse only individually verified signatures for the exact canonical
     material and requested validity window; no unsafe metadata reliance.
     A refresh with a new window explicitly regenerates signatures. */
  old=.table~new
  if previous<>.nil then do line over previous
    parse var line n t ttl hx .
    if .DnsTypes~code(t)<>46 then iterate
    r=x2c(hx)
    if length(r)<18 then iterate
    w=.DnsWire~encodeName(n)
    if w==.nil then iterate
    k=.DnsSecNames~lower(w)||":"||c2d(left(r,2))
    old[k]=r
  end
  output=.array~new;created=0;reused=0
  keys=sets~allIndexes;keys~sort
  do k over keys
    if lease<>.nil then if lease~stillLeased\==.true then return .nil
    p=.DnsWire~readName(k,1);w=p["wire"];t=substr(k,p["next"]+1)+0;ttl=ttls[k]
    rs=sets[k];rs~sort
    material=""
    do r over rs
      hx="-";if length(r)>0 then hx=c2x(r)
      output~append(names[w] t ttl hx)
      material||=.DnsWire~rr(w,t,ttl,r)
    end
    head=d2c(t,2)||"0d"x||d2c(p["starts"]~items,1)||d2c(ttl,4)||d2c(expiration,4)||d2c(inception,4)||d2c(tag,2)||zoneWire
    reuse=.false
    if old~hasIndex(k) then do
      prior=old[k]
      if length(prior)=length(head)+64 & left(prior,length(head))==head then
        reuse=crypto~verifyP256(substr(key,5),head||material,right(prior,64))
    end
    if reuse then do;sig=right(prior,64);reused+=1;end
    else do
      if lease<>.nil then if lease~stillLeased\==.true then return .nil
      sig=signer~signP256(head||material)
      if length(sig)<>64 then raise syntax 88.900 array("Signature provider failure")
      created+=1
    end
    output~append(names[w] 46 ttl c2x(head||sig))
  end
  /* Mandatory complete verification before leaving the compiler. */
  if lease<>.nil then if lease~stillLeased\==.true then return .nil
  snap=.DnsSecSnapshot~new(zoneName,output,mode,key,crypto,nowLower,nowUpper)
  if lease<>.nil then if lease~stillLeased\==.true then return .nil
  return .array~of(output,created,reused,snap)
::method add private
  use strict arg sets,ttls,types,names,w,n,t,ttl,r
  k=w||":"||t
  if \sets~hasIndex(k) then do;sets[k]=.array~new;ttls[k]=ttl+0;end
  sets[k]~append(r)
  if \types~hasIndex(w) then types[w]=.set~new
  types[w]~put(t);types[w]~put(46)
  names[w]=n
::method keytag private
  use strict arg key
  n=0
  do i=1 to length(key)
    b=c2d(substr(key,i,1));if i//2=1 then b=b*256
    n+=b
  end
  return (n+n%65536)//65536
::requires "DnsSecSnapshot.cls"

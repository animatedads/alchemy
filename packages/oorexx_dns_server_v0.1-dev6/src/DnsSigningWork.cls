/* Off-path signing unit kernel; NOT a scheduler, EstateApp subclass, role
   validator, Storage Fabric client, lease issuer or publisher.
   The trusted estate composition root binds one zone/mode/pinned public key,
   an already authorized key capability, native provider, digest and clock.
   The draft EstateApp runner must supply an admitted unit and live lease.
   Output bytes are staging material only, not a committed DNS generation. */
::class DnsSigningWork public
::method init
  expose zone mode pinned signer crypto digest clock
  use strict arg zone,mode,pinned,signer,crypto,digest,clock
  if zone=="" | mode<>"NSEC" & mode<>"NSEC3" then raise syntax 88.900 array("Zone/mode required")
  if length(pinned)<>68 | signer==.nil | crypto==.nil | digest==.nil | clock==.nil then raise syntax 88.900 array("Trusted host dependencies required")
  if signer~publicKey\==pinned then raise syntax 88.900 array("Unpinned signer")
  zoneWire=.DnsWire~encodeName(zone)
  if zoneWire==.nil | zoneWire=="00"x then raise syntax 88.900 array("Zone required")
  zone=translate(zone)
::method prepare
  expose zone mode pinned signer crypto digest clock
  numeric digits 20
  use strict arg spec,ordinary,previous,lease
  signal on syntax name failed
  if lease==.nil then return self~failure("REFUSED","LEASE_REQUIRED")
  if lease~stillLeased\==.true then return self~failure("REFUSED","LEASE_LOST")
  /* Snapshot scalar fields from the trusted admitted plan. Exact input
     digests are part of that plan; no path or caller-selected key. */
  if spec~class\==.directory then return self~failure("REFUSED","INVALID_PLAN")
  unit=spec["unitId"];plan=spec["planId"];source=spec["sourceSHA256"];prior=spec["previousSHA256"]
  epoch=spec["epoch"];revision=spec["revision"];base=spec["baseDigest"]
  inc=spec["inception"];exp=spec["expiration"]
  if unit==.nil | plan==.nil | unit=="" | plan=="" then return self~failure("REFUSED","INVALID_PLAN")
  if length(unit)>256 | length(plan)>256 then return self~failure("REFUSED","INVALID_PLAN")
  if \datatype(epoch,"W") | \datatype(revision,"W") | \datatype(inc,"W") | \datatype(exp,"W") then return self~failure("REFUSED","INVALID_PLAN")
  if epoch<0 | revision<0 | inc<0 | exp<=inc then return self~failure("REFUSED","INVALID_PLAN")
  if \self~isDigest(source) | \self~isDigest(base) then return self~failure("REFUSED","INVALID_PLAN")
  if spec["zone"]==.nil | translate(spec["zone"])\==zone | spec["mode"]\==mode then return self~failure("REFUSED","WRONG_ZONE_OR_MODE")
  if ordinary~class\==.String | length(ordinary)<1 | length(ordinary)>16777216 then return self~failure("REFUSED","SOURCE_SIZE")
  if translate(digest~sha256(ordinary))\==translate(source) then return self~failure("REFUSED","SOURCE_DIGEST")
  old=.nil
  if prior==.nil then do
    if previous\==.nil then return self~failure("REFUSED","UNBOUND_PREVIOUS")
  end
  else do
    if \self~isDigest(prior) | previous==.nil then return self~failure("REFUSED","PREVIOUS_REQUIRED")
    if previous~class\==.String | length(previous)<1 | length(previous)>16777216 then return self~failure("REFUSED","PREVIOUS_SIZE")
    if translate(digest~sha256(previous))\==translate(prior) then return self~failure("REFUSED","PREVIOUS_DIGEST")
    old=.DnsSigningMaterial~parse(previous,zone)
    if old==.nil then return self~failure("REFUSED","PREVIOUS_FORMAT")
  end
  rows=.DnsSigningMaterial~parse(ordinary,zone)
  if rows==.nil then return self~failure("REFUSED","SOURCE_FORMAT")
  if lease~stillLeased\==.true then return self~failure("REFUSED","LEASE_LOST")
  bounds=clock~bounds
  if \self~validBounds(bounds) then return self~failure("REFUSED","CLOCK_UNCERTAIN")
  if inc>bounds[1] | exp<=bounds[2] then return self~failure("REFUSED","SIGNATURE_WINDOW")
  if signer~publicKey\==pinned then return self~failure("REFUSED","KEY_CHANGED")
  built=.DnsSecSigner~new(signer,crypto)~build(zone,rows,mode,inc,exp,bounds[1],bounds[2],old,lease)
  if built==.nil then return self~failure("REFUSED","LEASE_LOST")
  /* Compile result with current time again, and require same pinned key. */
  bounds=clock~bounds
  if \self~validBounds(bounds) then return self~failure("REFUSED","CLOCK_UNCERTAIN")
  if bounds[1]<inc | bounds[2]>=built[4]~expiry | signer~publicKey\==pinned then return self~failure("REFUSED","EXPIRED_OR_KEY_CHANGED")
  /* Serialize deterministic record ordering; ECDSA signatures may differ on
     retry. Exactly one accepted staged result must win at the estate commit. */
  lines=built[1]~copy;lines~sort
  buffer=.MutableBuffer~new(zone||"0a"x)
  do line over lines
    if buffer~length+length(line)+1>16777216 then return self~failure("REFUSED","OUTPUT_SIZE")
    buffer~append(line||"0a"x)
  end
  bytes=buffer~string
  outDigest=digest~sha256(bytes)
  if \self~isDigest(outDigest) then return self~failure("FAILED","DIGEST_PROVIDER")
  bounds=clock~bounds
  if \self~validBounds(bounds) then return self~failure("REFUSED","CLOCK_UNCERTAIN")
  if bounds[1]<inc | bounds[2]>=built[4]~expiry then return self~failure("REFUSED","SIGNATURE_WINDOW")
  if lease~stillLeased\==.true then return self~failure("REFUSED","LEASE_LOST")
  ans=.directory~new
  ans["status"]="STAGED";ans["planId"]=plan;ans["unitId"]=unit
  ans["zone"]=zone;ans["mode"]=mode;ans["epoch"]=epoch;ans["revision"]=revision
  ans["baseDigest"]=translate(base);ans["sourceSHA256"]=translate(source)
  ans["previousSHA256"]=prior;ans["inception"]=inc;ans["expiration"]=exp
  ans["publicKey"]=pinned;ans["payloadSHA256"]=translate(outDigest)
  ans["bytes"]=bytes;ans["sizeBytes"]=length(bytes);ans["safeUntil"]=built[4]~expiry
  ans["regenerated"]=built[2];ans["reused"]=built[3]
  return ans
failed:
  return self~failure("FAILED","COMPILATION_OR_PROVIDER")
::method isDigest private
  use strict arg value
  if value==.nil then return .false
  if value~class\==.String then return .false
  return length(value)=64 & verify(translate(value),"0123456789ABCDEF")=0
::method validBounds private
  numeric digits 20
  use strict arg bounds
  if bounds==.nil then return .false
  if bounds~class\==.array then return .false
  if bounds~items<>2 | bounds~size<>2 then return .false
  if \datatype(bounds[1],"W") | \datatype(bounds[2],"W") then return .false
  return bounds[1]>=0 & bounds[2]>=bounds[1] & bounds[2]<4294967296
::method failure private
  use strict arg status,reason
  ans=.directory~new;ans["status"]=status;ans["reason"]=reason
  return ans
::class DnsSigningMaterial public
::method parse class
  use strict arg bytes,zone
  if right(bytes,1)\=="0a"x | pos("0d"x,bytes)>0 | pos("00"x,bytes)>0 then return .nil
  rows=bytes~makeArray("0a"x)
  if rows~items<2 | rows~items>100002 then return .nil
  if translate(rows[1])\==zone then return .nil
  records=.array~new
  do i=2 to rows~items
    row=rows[i]
    if row=="" then iterate
    if words(row)<>4 then return .nil
    records~append(row)
  end
  return records
::method ordinaryIndex class
  numeric digits 20
  use strict arg rows,includeDnssec=.false
  keys=.array~new
  do row over rows
    parse var row owner t ttl hex .
    typ=.DnsTypes~code(t)
    if typ==.nil then return .nil
    if wordpos(typ,"46 47 48 50 51")>0 then do
      if includeDnssec then iterate
      return .nil
    end
    w=.DnsWire~encodeName(owner)
    if w==.nil then return .nil
    keys~append(c2x(w)||":"||typ||":"||(ttl+0)||":"||translate(hex))
  end
  keys~sort
  return keys
::requires "DnsSecSigner.cls"

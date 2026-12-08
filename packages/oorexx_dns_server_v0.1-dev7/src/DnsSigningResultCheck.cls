/* Publication preflight: independent public-key validation and exact content
   binding. NO signing key, writing authority, Storage Fabric or LDAP mutation.
   Host must obtain admitted plan, current committed base and current allocator
   lease from estate authorities; CAS commit and nudge remain outside this class. */
::class DnsSigningResultCheck public
::method init
  expose zone mode key crypto digest clock
  use strict arg zone,mode,key,crypto,digest,clock
  if mode<>"NSEC" & mode<>"NSEC3" then raise syntax 88.900 array("Denial mode required")
  if length(key)<>68 | crypto==.nil | digest==.nil | clock==.nil then raise syntax 88.900 array("Trusted public verifier, digest and clock required")
  zone=translate(zone)
::method check
  expose zone mode key crypto digest clock
  numeric digits 20
  use strict arg plan,ordinary,staged,currentBase,lease
  signal on syntax name invalid
  if lease==.nil then return "LEASE_REQUIRED"
  if lease~stillLeased\==.true then return "LEASE_LOST"
  if plan~class\==.Directory | staged~class\==.Directory then return "BAD_RESULT"
  if staged["status"]\=="STAGED" then return "BAD_RESULT"
  do value over .array~of(plan["baseDigest"],plan["sourceSHA256"],currentBase,staged["payloadSHA256"])
    if \self~isDigest(value) then return "BAD_DIGEST"
  end
  if plan["previousSHA256"]<>.nil then if \self~isDigest(plan["previousSHA256"]) then return "BAD_DIGEST"
  if translate(plan["baseDigest"])\==translate(currentBase) then return "STALE_BASE"
  if translate(plan["zone"])\==zone | plan["mode"]\==mode | staged["publicKey"]\==key then return "WRONG_CONFIGURATION"
  if translate(staged["zone"])\==zone | staged["mode"]\==mode then return "WRONG_CONFIGURATION"
  do field over .array~of("planId","unitId","epoch","revision","inception","expiration","previousSHA256")
    if staged[field]\==plan[field] then return "RESULT_IDENTITY"
  end
  do field over .array~of("sourceSHA256","baseDigest")
    if translate(staged[field])\==translate(plan[field]) then return "RESULT_IDENTITY"
  end
  if ordinary~class\==.String | length(ordinary)<1 | length(ordinary)>16777216 then return "SOURCE_SIZE"
  if translate(digest~sha256(ordinary))\==translate(plan["sourceSHA256"]) then return "SOURCE_DIGEST"
  bytes=staged["bytes"]
  if bytes~class\==.String | length(bytes)<1 | length(bytes)>16777216 then return "RESULT_SIZE"
  if length(bytes)<>staged["sizeBytes"] then return "RESULT_SIZE"
  if translate(digest~sha256(bytes))\==translate(staged["payloadSHA256"]) then return "RESULT_DIGEST"
  sourceRows=.DnsSigningMaterial~parse(ordinary,zone)
  signedRows=.DnsSigningMaterial~parse(bytes,zone)
  if sourceRows==.nil | signedRows==.nil then return "BAD_FORMAT"
  /* Must match the requested ordinary zone. A valid signature on a changed
     record is not an authorization to publish it. */
  sourceSnapshot=.DnsSnapshot~new(zone,sourceRows)
  wanted=.DnsSigningMaterial~ordinaryIndex(sourceRows)
  actual=.DnsSigningMaterial~ordinaryIndex(signedRows,.true)
  if wanted==.nil | actual==.nil then return "BAD_RECORDS"
  if wanted~items<>actual~items then return "RECORD_MISMATCH"
  do i=1 to wanted~items
    if wanted[i]\==actual[i] then return "RECORD_MISMATCH"
  end
  /* Do not trust the staged window or expiry claim. Validate each RRSIG. */
  do row over signedRows
    parse var row owner t ttl hx .
    if .DnsTypes~code(t)<>46 then iterate
    r=x2c(hx)
    if c2d(substr(r,9,4))<>plan["expiration"] | c2d(substr(r,13,4))<>plan["inception"] then return "SIGNATURE_WINDOW"
  end
  bounds=clock~bounds
  if bounds==.nil then return "CLOCK_UNCERTAIN"
  if bounds~class\==.Array then return "CLOCK_UNCERTAIN"
  if bounds~items<>2 | bounds~size<>2 then return "CLOCK_UNCERTAIN"
  if \datatype(bounds[1],"W") | \datatype(bounds[2],"W") then return "CLOCK_UNCERTAIN"
  compiled=.DnsSecSnapshot~new(zone,signedRows,mode,key,crypto,bounds[1],bounds[2])
  if compiled~expiry<>staged["safeUntil"] then return "EXPIRY_MISMATCH"
  bounds=clock~bounds
  if bounds==.nil then return "CLOCK_UNCERTAIN"
  if bounds~class\==.Array then return "CLOCK_UNCERTAIN"
  if bounds~items<>2 | bounds~size<>2 then return "CLOCK_UNCERTAIN"
  if \datatype(bounds[1],"W") | \datatype(bounds[2],"W") then return "CLOCK_UNCERTAIN"
  if bounds[1]<plan["inception"] | bounds[1]>bounds[2] | bounds[2]>=compiled~expiry then return "SIGNATURE_WINDOW"
  if lease~stillLeased\==.true then return "LEASE_LOST"
  /* Means preflight passed, NOT a durable commit or grant. */
  return "READY_TO_COMMIT"
invalid:
  return "INVALID_RESULT"
::method isDigest private
  use strict arg value
  if value==.nil then return .false
  if value~class\==.String then return .false
  return length(value)=64 & verify(translate(value),"0123456789ABCDEF")=0
::requires "DnsSigningWork.cls"

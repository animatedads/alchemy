/* Isolated kernel evidence; these are not Estate Jobs leases or authority. */
numeric digits 20
f=.stream~new("fixtures/lab.zone");f~open("READ");zone=strip(f~linein)
ordinary=zone||"0a"x
do i=1 to 13;ordinary||=strip(f~linein)||"0a"x;end
f~close
do mode over .array~of("NSEC","NSEC3")
  crypto=.DnsLabCrypto~new
  raw=.DnsLabSigner~new
  signer=.CountSigner~new(raw)
  clock=.LabClock~new(1796666400,1796666401)
  work=.DnsSigningWork~new(zone,mode,raw~publicKey,signer,crypto,crypto,clock)
  spec=.directory~new
  spec["planId"]="P1";spec["unitId"]="U1";spec["zone"]=zone;spec["mode"]=mode
  spec["epoch"]=5;spec["revision"]=11;spec["baseDigest"]=copies("A",64)
  spec["sourceSHA256"]=crypto~sha256(ordinary);spec["previousSHA256"]=.nil
  spec["inception"]=1767225600;spec["expiration"]=1893456000
  gate=.LabLease~new(100000)
  denied=work~prepare(spec,ordinary,.nil,.nil)
  call check denied["status"]=="REFUSED" & denied["reason"]=="LEASE_REQUIRED","missing lease"
  denied=work~prepare(spec,ordinary,.nil,.LabLease~new(0))
  call check denied["status"]=="REFUSED" & denied["reason"]=="LEASE_LOST","expired initial lease"
  denied=work~prepare(spec,ordinary||"x",.nil,gate)
  call check denied["reason"]=="SOURCE_DIGEST","tampered material"
  orig=spec["zone"];spec["zone"]="other.test."
  denied=work~prepare(spec,ordinary,.nil,gate)
  call check denied["reason"]=="WRONG_ZONE_OR_MODE","wrong zone"
  spec["zone"]=orig
  denied=work~prepare(spec,ordinary,ordinary,gate)
  call check denied["reason"]=="UNBOUND_PREVIOUS","unbound input"
  call check signer~calls=0,"no private operation before checks"
  staged=work~prepare(spec,ordinary,.nil,gate)
  call check staged["status"]=="STAGED","valid complete unit"
  call check staged["payloadSHA256"]==crypto~sha256(staged["bytes"]),"result exact digest"
  call check staged["baseDigest"]==spec["baseDigest"] & staged["revision"]=11,"generation bound"
  call check staged["regenerated"]>0 & staged["reused"]=0,"initial signing"
  call check staged["sizeBytes"]=length(staged["bytes"]),"exact size"
  verifier=.DnsSigningResultCheck~new(zone,mode,raw~publicKey,crypto,crypto,clock)
  call check verifier~check(spec,ordinary,staged,spec["baseDigest"],gate)=="READY_TO_COMMIT","independent preflight"
  call check verifier~check(spec,ordinary,staged,copies("B",64),gate)=="STALE_BASE","stale result fenced"
  call check verifier~check(spec,ordinary,staged,spec["baseDigest"],.LabLease~new(0))=="LEASE_LOST","late result lease"
  altered=staged~copy;altered["bytes"]||="x";altered["sizeBytes"]+=1
  call check verifier~check(spec,ordinary,altered,spec["baseDigest"],gate)=="RESULT_DIGEST","corrupt stage"
  altered=staged~copy
  rows=staged["bytes"]~makeArray("0a"x)
  output=.MutableBuffer~new
  changedSig=.false
  do row over rows
    if row=="" then iterate
    if word(row,2)="46" & \changedSig then do
      byte=right(row,2);row=left(row,length(row)-2)||c2x(bitxor(x2c(byte),"01"x))
      changedSig=.true
    end
    output~append(row||"0a"x)
  end
  altered["bytes"]=output~string;altered["sizeBytes"]=length(altered["bytes"])
  altered["payloadSHA256"]=crypto~sha256(altered["bytes"])
  call check verifier~check(spec,ordinary,altered,spec["baseDigest"],gate)=="INVALID_RESULT","bad signature despite correct stage hash"
  altered=staged~copy;altered["safeUntil"]+=1
  call check verifier~check(spec,ordinary,altered,spec["baseDigest"],gate)=="EXPIRY_MISMATCH","forged expiry"
  altered=staged~copy;altered["unitId"]="other"
  call check verifier~check(spec,ordinary,altered,spec["baseDigest"],gate)=="RESULT_IDENTITY","wrong unit identity"
  changed=changestr("c000020a",ordinary,"c0000219")
  other=spec~copy;other["sourceSHA256"]=crypto~sha256(changed)
  different=work~prepare(other,changed,.nil,gate)
  call check different["status"]=="STAGED","different zone independently signed"
  different["sourceSHA256"]=spec["sourceSHA256"]
  call check verifier~check(spec,ordinary,different,spec["baseDigest"],gate)=="RECORD_MISMATCH","valid signature cannot change authorized data"
  spec["previousSHA256"]=staged["payloadSHA256"]
  denied=work~prepare(spec,ordinary,staged["bytes"]||"x",gate)
  call check denied["reason"]=="PREVIOUS_DIGEST","tampered previous"
  oldcalls=signer~calls
  reused=work~prepare(spec,ordinary,staged["bytes"],gate)
  call check reused["status"]=="STAGED","reused stage"
  call check reused["regenerated"]=0 & signer~calls=oldcalls,"reuse without private operations"
  call check reused["payloadSHA256"]==staged["payloadSHA256"],"deterministic bytes with exact reused signatures"
  spec["previousSHA256"]=.nil
  gate=.LabLease~new(100000)
  signer~revocation=gate
  denied=work~prepare(spec,ordinary,.nil,gate)
  signer~revocation=.nil
  call check denied["status"]=="REFUSED" & denied["reason"]=="LEASE_LOST","mid-sign revocation"
  call check signer~calls=oldcalls+1,"no second private operation after revocation"
  call check \denied~hasIndex("bytes"),"no result on lost lease"
  gate=.LabLease~new(100000)
  clock~high=1893455700
  denied=work~prepare(spec,ordinary,.nil,gate)
  call check denied["status"]<>"STAGED","too little validity remaining"
  clock~high=1796666401
  clock~low=.nil
  denied=work~prepare(spec,ordinary,.nil,gate)
  call check denied["reason"]=="CLOCK_UNCERTAIN","invalid trusted clock"
  say "PASS" mode "admission, tamper, stage, exact reuse, revocation, expiry; private calls" signer~calls
  raw~close
end
say "PASS" checks "isolated signing-unit assertions"
exit 0
check: procedure expose checks
  use strict arg ok,label
  if symbol("checks")<>"VAR" then checks=0
  if \ok then do;say "FAIL" label;exit 1;end
  checks+=1
  return
::class LabLease
::method init
  expose remaining
  use strict arg remaining
::method stillLeased
  expose remaining
  if remaining<=0 then return .false
  remaining-=1
  return .true
::method revoke
  expose remaining
  remaining=0
::class LabClock
::attribute low
::attribute high
::method init
  expose low high
  use strict arg low,high
::method bounds
  expose low high
  if low==.nil then return .nil
  return .array~of(low,high)
::class CountSigner
::attribute calls get
::attribute revocation
::method init
  expose inner calls revocation
  use strict arg inner
  calls=0;revocation=.nil
::method publicKey
  expose inner
  return inner~publicKey
::method signP256
  expose inner calls revocation
  use strict arg material
  calls+=1
  sig=inner~signP256(material)
  if revocation<>.nil then revocation~revoke
  return sig
::requires "DnsSigningWork.cls"
::requires "DnsSigningResultCheck.cls"
::requires "DnsLabCrypto.cls"
::requires "DnsLabSigner.cls"

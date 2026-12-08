/* Offline signer test. Ephemeral native key, no private key stored or exported. */
numeric digits 20
file=.stream~new("fixtures/lab.zone");file~open("READ");zone=strip(file~linein)
ordinary=.array~new
do i=1 to 13;ordinary~append(strip(file~linein));end
file~close
do mode over .array~of("NSEC","NSEC3")
  signer=.DnsLabSigner~new
  crypto=.DnsLabCrypto~new
  compiler=.DnsSecSigner~new(signer,crypto)
  inc=1767225600;exp=1893456000;lo=1796666400;hi=lo+1
  initial=compiler~build(zone,ordinary,mode,inc,exp,lo,hi)
  call check initial[2]>0 & initial[3]=0,"initial signatures"
  repeated=compiler~build(zone,ordinary,mode,inc,exp,lo,hi,initial[1])
  call check repeated[2]=0 & repeated[3]=initial[2],"all unchanged signatures reused"
  query="43210100000100000000000103577757074578616d706c650454657374000001000100002904d0000080000000"x
  old=initial[4]~answer(query)
  changed=ordinary~copy
  changed[5]="www.example.test. 1 120 c0000214"
  line=changed[1];parse var line n t ttl hx
  r=x2c(hx);r=left(r,length(r)-20)||d2c(2,4)||right(r,16)
  changed[1]=n t ttl c2x(r)
  next=compiler~build(zone,changed,mode,inc,exp,lo,hi,initial[1])
  call check next[2]=2 & next[3]=initial[2]-2,"only changed A and SOA re-signed"
  call check next[4]~answer(query)<>old,"changed signed answer"
  acme=changed~copy;acme~append("_acme-challenge.example.test. 16 60 0474657374")
  added=compiler~build(zone,acme,mode,inc,exp,lo,hi,next[1])
  call check added[2]>2 & added[3]>0,"denial-chain change reuses unaffected signatures"
  /* All crypto off the NSEC query path, and bounded hashing for NSEC3. */
  vh=crypto~verifications;hh=crypto~hashes
  absent="43210100000100000000000103666f6f03626172076578616d706c650474657374000001000100002904d0000080000000"x
  before=crypto~hashes
  do i=1 to 20;positive=next[4]~answer(query);negative=next[4]~answer(absent);end
  call check crypto~verifications=vh,"zero online signature verification"
  if mode="NSEC" then call check crypto~hashes=hh,"zero NSEC crypto operations"
  else call check crypto~hashes-before=40,"at most two NSEC3 hashes on nested unknown name"
  call check c2d(substr(negative,3,2))//16=3,"NXDOMAIN"
  view=.DnsActiveView~new(zone,.LabVerifier~new,.LabStore~new,.DnsSecGenerationCompiler~new(mode,signer~publicKey,crypto,.LabClock~new(lo,hi)))
  envelope=.directory~new
  envelope["zone"]=zone;envelope["epoch"]=1;envelope["holder"]="lab";envelope["revision"]=1;envelope["digest"]=copies("A",64);envelope["records"]=initial[1]
  call check view~install(envelope)=="INSTALLED","signed active view initial"
  call check view~safeUntil=exp-300,"signed expiry horizon"
  ticket1=view~expiryTicket
  call check ticket1[4]=exp-300,"ticket horizon"
  call check view~expireTicket(ticket1,.LabClock~new(lo,hi))=="NOT_DUE","premature timer harmless"
  call check view~answer(query)==old,"signed serving"
  envelope["revision"]=2;envelope["digest"]=copies("B",64);envelope["records"]=next[1]
  call check view~install(envelope)=="INSTALLED","signed generation switch"
  ticket2=view~expiryTicket
  call check view~expireTicket(ticket1,.LabClock~new(exp,exp+1))=="SUPERSEDED","stale timer cannot withdraw new generation"
  after=view~answer(query)
  call check after<>old,"signed wire flip"
  /* Tamper A bytes without re-signing; old generation survives. */
  bad=next[1]~copy
  do i=1 to bad~items
    if word(bad[i],1)=="www.example.test." & word(bad[i],2)="1" then bad[i]="www.example.test. 1 120 c0000266"
  end
  envelope["revision"]=3;envelope["digest"]=copies("C",64);envelope["records"]=bad
  call check view~install(envelope)=="INVALID_GENERATION","tamper rejected"
  call check view~answer(query)==after,"old valid generation retained"
  envelope["records"]=ordinary
  call check view~install(envelope)=="INVALID_GENERATION","unsigned downgrade rejected"
  call check view~expireTicket(ticket2,.LabClock~new(exp-301,exp-300))=="WITHDRAWN","matching timer reaches horizon"
  call check view~answer(query)==.nil,"withdraw expired view"
  envelope["records"]=next[1]
  envelope["revision"]=2;envelope["digest"]=copies("B",64)
  call check view~install(envelope)=="INSTALLED","matching committed view restored after withdrawal"
  call check view~expireTicket(view~expiryTicket,.LabClock~new(.nil,.nil))=="CLOCK_UNCERTAIN","uncertain clock withdraws matching view"
  off=.DnsSecGenerationCompiler~new(mode,signer~publicKey,crypto,.LabClock~new(exp,exp+1))
  call check off~compile(zone,envelope)==.nil,"expired/invalid generation"
  envelope["records"]=next[1]
  call check off~compile(zone,envelope)==.nil,"expired signed generation"
  call check .DnsSecGenerationCompiler~new(mode,signer~publicKey,crypto,.LabClock~new(.nil,.nil))~compile(zone,envelope)==.nil,"indeterminate clock"
  say "PASS" mode "initial" initial[2] "signatures; unchanged reused" repeated[3] "A/SOA flip regenerated" next[2] "ACME regenerated" added[2] "reused" added[3] "- active switch, tamper, downgrade, expiry/clock withdrawal"
  if mode="NSEC3" then do
    failing=.LabFailHash~new(crypto)
    checkSnap=.DnsSecSnapshot~new(zone,initial[1],mode,signer~publicKey,failing,lo,hi)
    failing~fail=.true
    failed=checkSnap~answer(absent)
    call check c2d(substr(failed,3,2))//16=2,"failed NSEC3 provider gives SERVFAIL"
    call check checkSnap~answer(query)==old,"known RRset independent of hash failure"
    say "PASS bounded NSEC3 provider-failure SERVFAIL; positive path unaffected"
  end
  signer~close
end
exit 0
check: procedure
  use strict arg ok,description
  if \ok then do;say "FAIL" description;exit 1;end
  return
::class LabFailHash
::attribute fail
::method init
  expose crypto fail
  use strict arg crypto
  fail=.false
::method verifyP256
  expose crypto
  use strict arg key,mat,sig
  return crypto~verifyP256(key,mat,sig)
::method sha1
  expose crypto fail
  use strict arg mat
  if fail then return .nil
  return crypto~sha1(mat)
::class LabVerifier
::method verifyCommitted
  use strict arg envelope
  return envelope
::class LabStore
::method persistVerified
  use strict arg envelope
  return .true
::class LabClock
::method init
  expose low high
  use strict arg low,high
::method bounds
  expose low high
  if low==.nil then return .nil
  return .array~of(low,high)
::requires "DnsSecSigner.cls"
::requires "DnsSecGenerationCompiler.cls"
::requires "DnsActiveView.cls"
::requires "DnsLabCrypto.cls"
::requires "DnsLabSigner.cls"

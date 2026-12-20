/* Generate public-only fixture using actual ooRexx signer. Lab key is ephemeral. */
numeric digits 20
parse arg mode stem profile
file=.stream~new("fixtures/lab.zone");file~open("READ");zone=strip(file~linein)
ordinary=.array~new
do i=1 to 13;ordinary~append(strip(file~linein));end
file~close
ordinary~append("mail.example.test. 28 300 20010db8000000000000000000000025")
ordinary~append("example.test. 15 300 0014097365636f6e64617279076578616d706c65047465737400")
signer=.DnsLabSigner~new
crypto=.DnsLabCrypto~new
if profile=="STAGED" then do
  source=.MutableBuffer~new(zone||"0a"x)
  do line over ordinary;source~append(line||"0a"x);end
  source=source~string
  clock=.LabClock~new
  lease=.LabLease~new
  spec=.directory~new
  spec["planId"]="fixture";spec["unitId"]="whole-zone";spec["zone"]=zone;spec["mode"]=mode
  spec["epoch"]=1;spec["revision"]=1;spec["baseDigest"]=copies("A",64)
  spec["sourceSHA256"]=crypto~sha256(source);spec["previousSHA256"]=.nil
  spec["inception"]=1767225600;spec["expiration"]=1893456000
  staged=.DnsSigningWork~new(zone,mode,signer~publicKey,signer,crypto,crypto,clock)~prepare(spec,source,.nil,lease)
  if staged["status"]\=="STAGED" then exit 1
  if .DnsSigningResultCheck~new(zone,mode,signer~publicKey,crypto,crypto,clock)~check(spec,source,staged,spec["baseDigest"],lease)\=="READY_TO_COMMIT" then exit 2
  file=.stream~new(stem||".zone");file~open("WRITE REPLACE")
  if file~charout(staged["bytes"])<>0 then exit 3
  file~close
  count=staged["regenerated"]
end
else do
  built=.DnsSecSigner~new(signer,crypto)~build(zone,ordinary,mode,1767225600,1893456000,1796666400,1796666401)
  file=.stream~new(stem||".zone");file~open("WRITE REPLACE");file~lineout(zone)
  do line over built[1];file~lineout(line);end
  file~close
  count=built[2]
end
file=.stream~new(stem||".key");file~open("WRITE REPLACE");file~lineout(c2x(signer~publicKey));file~close
signer~close
say mode profile count "signed RRsets; private key not saved"
::class LabClock
::method bounds
  return .array~of(1796666400,1796666401)
::class LabLease
::method stillLeased
  return .true
::requires "DnsSigningWork.cls"
::requires "DnsSigningResultCheck.cls"
::requires "DnsSecSigner.cls"
::requires "DnsLabCrypto.cls"
::requires "DnsLabSigner.cls"
